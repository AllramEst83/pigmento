// Value study: a photo posterised into a few CIELAB L* bands, each mapped
// to an owned pencil. Pure Dart; every limit is a named constant here.

import 'dart:math' as math;
import 'dart:typed_data';

import '../color/cielab.dart';
import '../color/color_item_color.dart';
import '../color/srgb.dart';
import '../extraction/normalize.dart';
import '../harmony/harmony_engine.dart' show WheelModel;
import '../model/color_system.dart';
import '../wheel/hue_family.dart';

/// Fewest value bands a study can have.
const int minValueBands = 3;

/// Most value bands a study can have.
const int maxValueBands = 5;

/// Band count of a fresh study.
const int defaultValueBands = 3;

/// A band takes the closest owned neutral (grey) only when it is within this
/// many L* of the band mean; otherwise the closest pencil of any family.
const double neutralPencilMaxLDistance = 10;

/// Iteration cap of the 1-D k-means (it usually converges in a few).
const int valueKMeansMaxIterations = 100;

// CIELAB constants (CIE 15).
const double _epsilon = 216 / 24389;
const double _kappa = 24389 / 27;

/// CIELAB L* of a relative luminance [y] (white = 1).
double lightnessOfLuminance(double y) {
  final f = y > _epsilon
      ? math.pow(y, 1 / 3).toDouble()
      : (_kappa * y + 16) / 116;
  return 116 * f - 16;
}

/// Relative luminance (white = 1) of a CIELAB L*; inverse of
/// [lightnessOfLuminance].
double luminanceOfLightness(double l) {
  if (l > _kappa * _epsilon) {
    final f = (l + 16) / 116;
    return f * f * f;
  }
  return l / _kappa;
}

// sRGB → XYZ Y weights (the second row of the sRGB matrix in cielab.dart).
const double _yr = 0.2126729;
const double _yg = 0.7151522;
const double _yb = 0.0721750;

/// One value band of a study.
class ValueBand {
  const ValueBand({
    required this.index,
    required this.minL,
    required this.maxL,
    required this.meanL,
    required this.pixelCount,
    required this.share,
  });

  /// 0 for the darkest band.
  final int index;

  /// Darkest and lightest L* of the band's pixels.
  final double minL;
  final double maxL;

  /// The band's representative L*: the mean of its pixels.
  final double meanL;

  /// Pixels of the study image in the band (always at least 1).
  final int pixelCount;

  /// Fraction of the opaque pixels in the band (0..1].
  final double share;

  /// The band's grey: L* = [meanL], a* = b* = 0.
  Lab get grey => Lab(meanL, 0, 0);

  @override
  String toString() =>
      'ValueBand($index, L* $minL..$maxL, mean $meanL, $pixelCount px)';
}

/// CIELAB L* of every opaque pixel of [image], in pixel order. Transparent
/// pixels are skipped.
Float64List opaqueLightness(NormalizedImage image) {
  final n = image.pixelCount;
  var count = 0;
  for (var i = 0; i < n; i++) {
    if (image.opaque[i] == 1) count++;
  }
  final out = Float64List(count);
  final lin = image.linear;
  var o = 0;
  for (var i = 0; i < n; i++) {
    if (image.opaque[i] == 0) continue;
    final y = _yr * lin[i * 3] + _yg * lin[i * 3 + 1] + _yb * lin[i * 3 + 2];
    out[o++] = lightnessOfLuminance(y);
  }
  return out;
}

/// Value bands of [image]; see [computeValueBands].
List<ValueBand> computeImageValueBands(NormalizedImage image, int count) =>
    computeValueBands(opaqueLightness(image), count);

/// Splits the L* [values] (one per opaque pixel, in pixel order) into
/// exactly [count] non-empty bands, dark to light, by 1-D k-means with
/// centres initialised at evenly spaced quantiles.
///
/// Bands are contiguous runs of the values sorted by L*, so a photo with
/// fewer distinct values than bands still gets [count] bands: a run of equal
/// values is split by sorted position between neighbouring bands instead of
/// leaving one empty (equal values are interchangeable, so which ones go
/// where does not change any band). Deterministic for the same input.
///
/// Returns an empty list when there are fewer values than [count] (e.g. a
/// fully transparent image). Throws [ArgumentError] when [count] is less
/// than 1.
List<ValueBand> computeValueBands(List<double> values, int count) {
  if (count < 1) throw ArgumentError.value(count, 'count', 'must be ≥ 1');
  final n = values.length;
  if (n < count) return const [];
  // A stable order is not needed for the statistics: equal values are
  // interchangeable, so a plain sort gives the same bands.
  final sorted = Float64List.fromList(values)..sort();
  final prefix = Float64List(n + 1);
  for (var i = 0; i < n; i++) {
    prefix[i + 1] = prefix[i] + sorted[i];
  }

  // bounds[i]..bounds[i + 1] (exclusive) is band i in sorted order.
  var bounds = List<int>.filled(count + 1, 0)..[count] = n;
  final centres = [
    for (var i = 0; i < count; i++) sorted[((2 * i + 1) * n) ~/ (2 * count)],
  ];
  List<int>? previous;
  for (var iter = 0; iter < valueKMeansMaxIterations; iter++) {
    final next = List<int>.filled(count + 1, 0)..[count] = n;
    for (var i = 1; i < count; i++) {
      // Values at the exact midpoint go to the darker band.
      next[i] = _upperBound(sorted, (centres[i - 1] + centres[i]) / 2);
    }
    // Every band keeps at least one value; ties are split by position.
    for (var i = 1; i < count; i++) {
      next[i] = math.max(next[i], next[i - 1] + 1);
    }
    for (var i = count - 1; i >= 1; i--) {
      next[i] = math.min(next[i], next[i + 1] - 1);
    }
    bounds = next;
    for (var i = 0; i < count; i++) {
      centres[i] =
          (prefix[bounds[i + 1]] - prefix[bounds[i]]) /
          (bounds[i + 1] - bounds[i]);
    }
    if (previous != null && _sameBounds(previous, next)) break;
    previous = next;
  }

  return [
    for (var i = 0; i < count; i++)
      ValueBand(
        index: i,
        minL: sorted[bounds[i]],
        maxL: sorted[bounds[i + 1] - 1],
        // Clamped so float noise never puts the mean outside the band.
        meanL: centres[i].clamp(sorted[bounds[i]], sorted[bounds[i + 1] - 1]),
        pixelCount: bounds[i + 1] - bounds[i],
        share: (bounds[i + 1] - bounds[i]) / n,
      ),
  ];
}

/// First index of [sorted] whose value is greater than [v].
int _upperBound(Float64List sorted, double v) {
  var lo = 0, hi = sorted.length;
  while (lo < hi) {
    final mid = (lo + hi) >> 1;
    if (sorted[mid] <= v) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  return lo;
}

bool _sameBounds(List<int> a, List<int> b) {
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// L* limits between neighbouring [bands]: the midpoint of one band's
/// lightest and the next band's darkest value. A pixel lighter than limit i
/// belongs to a band after i.
List<double> bandLimits(List<ValueBand> bands) => [
  for (var i = 0; i + 1 < bands.length; i++)
    (bands[i].maxL + bands[i + 1].minL) / 2,
];

/// Index of the band a pixel of lightness [l] falls in (a value exactly on
/// a limit goes to the darker band). [bands] must not be empty.
int bandIndexOf(double l, List<ValueBand> bands) {
  final limits = bandLimits(bands);
  for (var i = 0; i < limits.length; i++) {
    if (l <= limits[i]) return i;
  }
  return bands.length - 1;
}

final Float64List _srgbByteToLinear = Float64List.fromList([
  for (var i = 0; i < 256; i++) srgbToLinear(i / 255),
]);

/// Posterises straight-alpha RGBA pixels ([width] × [height], row-major):
/// each pixel becomes the grey of its band ([ValueBand.grey]) with its alpha
/// kept; fully transparent pixels stay all zero. Banding compares luminance
/// against the band limits converted to luminance, through a byte → linear
/// lookup table, so there is no per-pixel `pow`.
///
/// Throws [ArgumentError] when [bands] is empty or the size does not match
/// [rgba]'s length.
Uint8List posterizeRgba(
  Uint8List rgba,
  int width,
  int height,
  List<ValueBand> bands,
) {
  if (bands.isEmpty) throw ArgumentError.value(bands, 'bands', 'is empty');
  if (width < 0 || height < 0 || rgba.length != width * height * 4) {
    throw ArgumentError.value(
      rgba.length,
      'rgba.length',
      'must be width × height × 4 (${width * height * 4})',
    );
  }
  final yLimits = Float64List.fromList([
    for (final l in bandLimits(bands)) luminanceOfLightness(l),
  ]);
  final greys = Uint8List.fromList([for (final b in bands) _greyByte(b.meanL)]);
  final out = Uint8List(rgba.length);
  final lut = _srgbByteToLinear;
  final last = bands.length - 1;
  for (var p = 0; p < rgba.length; p += 4) {
    final a = rgba[p + 3];
    if (a == 0) continue;
    final y =
        _yr * lut[rgba[p]] + _yg * lut[rgba[p + 1]] + _yb * lut[rgba[p + 2]];
    var band = last;
    for (var i = 0; i < yLimits.length; i++) {
      if (y <= yLimits[i]) {
        band = i;
        break;
      }
    }
    final g = greys[band];
    out[p] = g;
    out[p + 1] = g;
    out[p + 2] = g;
    out[p + 3] = a;
  }
  return out;
}

/// The sRGB byte of the neutral grey of lightness [l].
int _greyByte(double l) {
  final y = luminanceOfLightness(l.clamp(0.0, 100.0));
  return (linearToSrgb(y).clamp(0.0, 1.0) * 255).round();
}

/// A band and the owned pencil that draws it.
class ValueStudyBand {
  const ValueStudyBand({
    required this.band,
    required this.pencil,
    required this.samePencil,
  });

  final ValueBand band;

  /// Null only for an empty palette.
  final ColorItem? pencil;

  /// Whether another band of the study maps to the same pencil.
  final bool samePencil;
}

/// Maps each of [bands] to an owned pencil of [palette]: the owned neutral
/// ([HueFamily.grey]) closest in L* to the band mean when one is within
/// [neutralPencilMaxLDistance], else the owned pencil closest in L* of any
/// family. Ties go to palette order. Every pencil is null for an empty
/// palette.
List<ValueStudyBand> mapBandPencils(
  List<ValueBand> bands,
  List<ColorItem> palette,
) {
  final greys = [
    for (final p in palette)
      if (classify(p, WheelModel.ryb) == HueFamily.grey) p,
  ];

  ColorItem? closest(List<ColorItem> items, double l) {
    ColorItem? best;
    var bestD = double.infinity;
    for (final p in items) {
      final d = (p.lab.l - l).abs();
      if (d < bestD) {
        best = p;
        bestD = d;
      }
    }
    return best;
  }

  final pencils = [
    for (final b in bands)
      () {
        final grey = closest(greys, b.meanL);
        if (grey != null &&
            (grey.lab.l - b.meanL).abs() <= neutralPencilMaxLDistance) {
          return grey;
        }
        return closest(palette, b.meanL);
      }(),
  ];
  final uses = <String, int>{};
  for (final p in pencils) {
    if (p != null) uses[p.code] = (uses[p.code] ?? 0) + 1;
  }
  return [
    for (final (i, b) in bands.indexed)
      ValueStudyBand(
        band: b,
        pencil: pencils[i],
        samePencil: pencils[i] != null && uses[pencils[i]!.code]! > 1,
      ),
  ];
}
