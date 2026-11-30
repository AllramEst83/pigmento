import 'dart:isolate';
import 'dart:typed_data';

import '../color/ciede2000.dart';
import '../color/cielab.dart';
import '../color/oklab.dart';
import 'extraction_constants.dart';
import 'kmeans.dart';
import 'normalize.dart';

/// How clusters are chosen once the photo has been over-clustered.
enum ExtractionMode {
  /// Largest areas first.
  dominant,

  /// Spread across colour space so small accents survive.
  distinct,
}

/// A shift applied to every extracted (non-locked) colour in OKLCH.
enum Mood { original, pastel, muted, vivid, dark }

/// What to extract from a photo.
class ExtractionRequest {
  /// Throws [ArgumentError] when [count] is outside
  /// [minColorCount]..[maxColorCount] or there are more [locked] colours than
  /// [count].
  ExtractionRequest({
    required this.count,
    this.mode = ExtractionMode.dominant,
    this.mood = Mood.original,
    List<OkLab> locked = const [],
    this.whiteBalance,
  }) : locked = List.unmodifiable(locked) {
    if (count < minColorCount || count > maxColorCount) {
      throw ArgumentError.value(
        count,
        'count',
        'must be $minColorCount..$maxColorCount',
      );
    }
    if (this.locked.length > count) {
      throw ArgumentError.value(
        this.locked.length,
        'locked',
        'more locked colours than count ($count)',
      );
    }
  }

  final int count;
  final ExtractionMode mode;
  final Mood mood;

  /// Colours that are kept as fixed centroids. They come back unchanged and
  /// count toward [count].
  final List<OkLab> locked;

  /// Optional normalised (x, y) of a neutral spot to white balance on.
  final (double, double)? whiteBalance;
}

/// One colour of an [ExtractionResult].
class ExtractedColor {
  const ExtractedColor({
    required this.original,
    required this.shifted,
    required this.prominence,
    required this.x,
    required this.y,
    required this.locked,
  });

  /// The photo colour (in sRGB gamut), or the locked colour as given.
  final OkLab original;

  /// [original] after the mood shift; equal to it for [Mood.original] and
  /// for locked colours.
  final OkLab shifted;

  /// Share of the opaque pixels this colour stands for, in 0..1.
  final double prominence;

  /// Normalised position of the colour's most representative pixel.
  final double x;
  final double y;

  final bool locked;
}

class ExtractionResult {
  const ExtractionResult(this.colors);

  /// Ordered by prominence (descending), ties by cluster index.
  final List<ExtractedColor> colors;
}

/// Decodes and normalises [bytes], then extracts colours synchronously.
/// Throws [FormatException] when [bytes] is not an image.
ExtractionResult extract(Uint8List bytes, ExtractionRequest request) =>
    extractFromImage(normalizeImage(bytes), request);

/// [extract] on a background isolate.
Future<ExtractionResult> extractInIsolate(
  Uint8List bytes,
  ExtractionRequest request,
) => Isolate.run(() => extract(bytes, request));

class _Cluster {
  _Cluster(this.index, this.centroid, this.count, this.repr, this.locked)
    : lab = centroid.toLab();

  final int index;
  final OkLab centroid;
  final Lab lab;
  int count;
  final int repr;
  final bool locked;
}

int _byProminence(_Cluster a, _Cluster b) {
  final c = b.count.compareTo(a.count);
  return c != 0 ? c : a.index.compareTo(b.index);
}

/// Extracts colours from an already normalised [image].
ExtractionResult extractFromImage(
  NormalizedImage image,
  ExtractionRequest request,
) {
  final wb = request.whiteBalance;
  if (wb != null) image = whiteBalance(image, wb.$1, wb.$2);

  var opaqueCount = 0;
  for (final o in image.opaque) {
    opaqueCount += o;
  }
  final points = Float64List(opaqueCount * 3);
  final pixelOf = Int32List(opaqueCount);
  for (var i = 0, j = 0; i < image.pixelCount; i++) {
    if (image.opaque[i] == 0) continue;
    points.setRange(j * 3, j * 3 + 3, image.lab, i * 3);
    pixelOf[j++] = i;
  }

  final k = (overClusterFactor * request.count).clamp(1, maxClusters);
  final km = kmeans(
    points,
    k: k < request.locked.length ? request.locked.length : k,
    fixed: [
      for (final c in request.locked) [c.l, c.a, c.b],
    ],
  );

  if (opaqueCount == 0) {
    // Nothing to measure: only locked colours come back.
    return ExtractionResult([
      for (final c in request.locked)
        ExtractedColor(
          original: c,
          shifted: c,
          prominence: 0,
          x: 0.5,
          y: 0.5,
          locked: true,
        ),
    ]);
  }

  final nLocked = request.locked.length;
  final clusters = <_Cluster>[
    for (var c = 0; c < km.centroids.length; c++)
      if (c < nLocked || km.counts[c] > 0)
        _Cluster(
          c,
          c < nLocked
              ? request.locked[c]
              : _toGamut(
                  OkLab(
                    km.centroids[c][0],
                    km.centroids[c][1],
                    km.centroids[c][2],
                  ),
                ),
          km.counts[c],
          km.representatives[c],
          c < nLocked,
        ),
  ];

  // Dedupe: locked first, then by prominence; a cluster within dedupeDeltaE
  // of a kept one is merged into the nearest such (ties by cluster index),
  // its count added.
  final ordered = [
    ...clusters.where((c) => c.locked),
    ...clusters.where((c) => !c.locked).toList()..sort(_byProminence),
  ];
  final kept = <_Cluster>[];
  for (final c in ordered) {
    _Cluster? into;
    if (!c.locked) {
      var nearest = dedupeDeltaE;
      for (final q in kept) {
        final d = ciede2000(c.lab, q.lab);
        if (d < nearest ||
            (d == nearest && into != null && q.index < into.index)) {
          nearest = d;
          into = q;
        }
      }
    }
    if (into == null) {
      kept.add(c);
    } else {
      into.count += c.count;
    }
  }

  // Selection.
  final picked = kept.where((c) => c.locked).toList();
  final free = kept.where((c) => !c.locked).toList()..sort(_byProminence);
  final want = request.count - picked.length;
  switch (request.mode) {
    case ExtractionMode.dominant:
      picked.addAll(free.take(want));
    case ExtractionMode.distinct:
      final candidates = free
          .where((c) => c.count / opaqueCount >= distinctMinProminence)
          .toList();
      var added = 0;
      if (picked.isEmpty && candidates.isNotEmpty && want > 0) {
        picked.add(candidates.removeAt(0));
        added++;
      }
      while (added < want && candidates.isNotEmpty) {
        var best = 0;
        var bestD = -1.0;
        for (var i = 0; i < candidates.length; i++) {
          var minD = double.infinity;
          for (final p in picked) {
            final d = ciede2000(candidates[i].lab, p.lab);
            if (d < minD) minD = d;
          }
          // Candidates are in prominence order; strict > keeps the earlier
          // (more prominent, then lower-index) one on ties.
          if (minD > bestD) {
            bestD = minD;
            best = i;
          }
        }
        picked.add(candidates.removeAt(best));
        added++;
      }
  }
  picked.sort(_byProminence);

  return ExtractionResult([
    for (final c in picked)
      () {
        final (x, y) = c.repr >= 0
            ? image.centerOf(pixelOf[c.repr])
            : (0.5, 0.5);
        return ExtractedColor(
          original: c.centroid,
          shifted: c.locked ? c.centroid : applyMood(c.centroid, request.mood),
          prominence: c.count / opaqueCount,
          x: x,
          y: y,
          locked: c.locked,
        );
      }(),
  ]);
}

/// Shifts [color] by [mood] in OKLCH (see the extraction constants) and then
/// reduces chroma until it is in sRGB gamut. [Mood.original] returns [color]
/// itself.
OkLab applyMood(OkLab color, Mood mood) {
  if (mood == Mood.original) return color;
  final lch = color.toOkLch();
  var l = lch.l;
  var c = lch.c;
  switch (mood) {
    case Mood.original:
      break;
    case Mood.pastel:
      l = l + (pastelTargetL - l) * pastelLightMix;
      c *= pastelChroma;
    case Mood.muted:
      c *= mutedChroma;
    case Mood.vivid:
      c *= vividChroma;
    case Mood.dark:
      l *= darkLightness;
      c *= darkChroma;
  }
  return _toGamut(OkLch(l.clamp(0.0, 1.0), c, lch.h).toOkLab());
}

/// [color] if in sRGB gamut, else the same L and hue with the largest
/// chroma (found by bisection) that is in gamut.
OkLab _toGamut(OkLab color) {
  if (color.isInGamut) return color;
  final lch = color.toOkLch();
  final l = lch.l.clamp(0.0, 1.0);
  var lo = 0.0;
  var hi = lch.c;
  for (var i = 0; i < gamutSearchSteps; i++) {
    final mid = (lo + hi) / 2;
    if (OkLch(l, mid, lch.h).isInGamut) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  return OkLch(l, lo, lch.h).toOkLab();
}
