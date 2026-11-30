import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/color/ciede2000.dart';
import 'package:pigmento/core/color/oklab.dart';
import 'package:pigmento/core/extraction/extraction_constants.dart';
import 'package:pigmento/core/extraction/extractor.dart';
import 'package:pigmento/core/extraction/normalize.dart';

import 'test_images.dart';

Uint8List _fixture(String name) => File(fixturePath(name)).readAsBytesSync();

/// Every double of a result, for bit-for-bit comparison.
List<Object> _bits(ExtractionResult r) => [
  for (final c in r.colors) ...[
    c.original.l,
    c.original.a,
    c.original.b,
    c.shifted.l,
    c.shifted.a,
    c.shifted.b,
    c.prominence,
    c.x,
    c.y,
    c.locked,
  ],
];

bool _isGreenSpeck(OkLab c) {
  final lch = c.toOkLch();
  return lch.c > 0.15 && lch.h > 120 && lch.h < 160;
}

bool _isRedAccent(OkLab c) {
  final lch = c.toOkLch();
  return lch.c > 0.15 && (lch.h < 45 || lch.h > 345);
}

void main() {
  group('count', () {
    test('3 and 12 work', () {
      final bytes = _fixture('town');
      expect(extract(bytes, ExtractionRequest(count: 3)).colors, hasLength(3));
      expect(
        extract(bytes, ExtractionRequest(count: 12)).colors,
        hasLength(12),
      );
    });

    test('2 and 13 are rejected', () {
      expect(() => ExtractionRequest(count: 2), throwsArgumentError);
      expect(() => ExtractionRequest(count: 13), throwsArgumentError);
    });
  });

  test('determinism: twice and on an isolate, bit for bit', () async {
    final bytes = _fixture('cliff_side_sea');
    final request = ExtractionRequest(
      count: 7,
      mode: ExtractionMode.distinct,
      mood: Mood.pastel,
    );
    final a = extract(bytes, request);
    final b = extract(bytes, request);
    final c = await extractInIsolate(bytes, request);
    expect(_bits(b), _bits(a));
    expect(_bits(c), _bits(a));
  });

  test('Distinct keeps a small saturated accent that Dominant drops', () {
    // Four large muted areas, a 2 % red accent and a 0.04 % green speck
    // (below distinctMinProminence).
    const areas = [
      (224, 224, 224),
      (64, 64, 64),
      (200, 180, 150),
      (96, 128, 160),
    ];
    final bytes = pngOf(200, 200, (x, y) {
      if (x >= 10 && x < 38 && y >= 10 && y < 38) return (220, 20, 30, 255);
      if (x >= 150 && x < 154 && y >= 150 && y < 154) return (20, 200, 40, 255);
      final (r, g, b) = areas[(x ~/ 100) + 2 * (y ~/ 100)];
      return (r, g, b, 255);
    });
    final dominant = extract(bytes, ExtractionRequest(count: 3));
    final distinct = extract(
      bytes,
      ExtractionRequest(count: 3, mode: ExtractionMode.distinct),
    );
    expect(
      dominant.colors.map((c) => c.original),
      isNot(contains(predicate(_isRedAccent))),
    );
    expect(distinct.colors.map((c) => c.original).any(_isRedAccent), isTrue);
    expect(distinct.colors, hasLength(3));

    // The speck is a cluster of its own (Dominant at 12 returns it), but
    // Distinct skips it for being below the prominence floor even when it
    // has room to spare.
    final all = extract(bytes, ExtractionRequest(count: 12));
    final speck = all.colors.where((c) => _isGreenSpeck(c.original));
    expect(speck, hasLength(1));
    expect(speck.single.prominence, lessThan(distinctMinProminence));
    final roomy = extract(
      bytes,
      ExtractionRequest(count: 12, mode: ExtractionMode.distinct),
    );
    expect(roomy.colors.map((c) => c.original).any(_isRedAccent), isTrue);
    expect(roomy.colors.map((c) => c.original).any(_isGreenSpeck), isFalse);
  });

  test('white balance through extract() neutralises the grey patch', () {
    final bytes = pngOf(60, 60, (x, y) {
      final inPatch = x >= 20 && x < 40 && y >= 20 && y < 40;
      if (inPatch) return (196, 168, 128, 255); // warm-cast grey
      return x < 30 ? (180, 90, 40, 255) : (60, 110, 170, 255);
    });
    bool hasNeutral(ExtractionResult r) =>
        r.colors.any((c) => c.original.toOkLch().c < 0.01);
    expect(hasNeutral(extract(bytes, ExtractionRequest(count: 3))), isFalse);
    expect(
      hasNeutral(
        extract(bytes, ExtractionRequest(count: 3, whiteBalance: (0.5, 0.5))),
      ),
      isTrue,
    );
  });

  test('a uniform image gives one colour with prominence 1', () {
    final bytes = pngOf(50, 40, (x, y) => (40, 140, 90, 255));
    final r = extract(bytes, ExtractionRequest(count: 6));
    expect(r.colors, hasLength(1));
    expect(r.colors.single.prominence, 1.0);
    expect(r.colors.single.original.toHex(), '#288C5A');
  });

  group('locked', () {
    final bytes = _fixture('hote_view');
    final locked = [OkLab.fromHex('#FF00FF'), OkLab.fromHex('#3A6E2B')];

    for (final (count, others) in [(6, 4), (4, 2)]) {
      test('2 locked, count $count → locked plus $others others', () {
        final r = extract(
          bytes,
          ExtractionRequest(count: count, locked: locked, mood: Mood.vivid),
        );
        expect(r.colors, hasLength(count));
        final lockedOut = r.colors.where((c) => c.locked).toList();
        expect(lockedOut, hasLength(2));
        for (final want in locked) {
          final got = lockedOut.where(
            (c) =>
                c.original.l == want.l &&
                c.original.a == want.a &&
                c.original.b == want.b,
          );
          expect(got, hasLength(1));
          expect(got.single.shifted, same(got.single.original));
        }
        expect(r.colors.where((c) => !c.locked), hasLength(others));
      });
    }

    test('more locked than count throws ArgumentError', () {
      expect(
        () => ExtractionRequest(
          count: 3,
          locked: List.filled(4, OkLab.fromHex('#808080')),
        ),
        throwsArgumentError,
      );
    });
  });

  group('mood', () {
    final colors = [
      for (final hex in ['#C0392B', '#2E86C1', '#F4D03F', '#1E8449', '#7D3C98'])
        OkLab.fromHex(hex),
    ];

    test('Original is the identity', () {
      for (final c in colors) {
        expect(applyMood(c, Mood.original), same(c));
      }
    });

    test('shifts move as specified and stay in gamut', () {
      for (final c in colors) {
        final o = c.toOkLch();
        for (final mood in Mood.values) {
          final s = applyMood(c, mood).toOkLch();
          expect(s.isInGamut, isTrue, reason: '$mood of ${c.toHex()}');
          if (mood != Mood.original) {
            expect(s.h, closeTo(o.h, 1e-6), reason: '$mood keeps the hue');
          }
          switch (mood) {
            case Mood.original:
              break;
            case Mood.pastel:
              expect(s.l, closeTo(o.l + (0.92 - o.l) * 0.5, 1e-9));
              expect(s.c, lessThanOrEqualTo(o.c * 0.45 + 1e-9));
            case Mood.muted:
              expect(s.l, closeTo(o.l, 1e-9));
              expect(s.c, lessThanOrEqualTo(o.c * 0.55 + 1e-9));
            case Mood.vivid:
              expect(s.l, closeTo(o.l, 1e-9));
              expect(s.c, lessThanOrEqualTo(o.c * 1.35 + 1e-9));
              expect(s.c, greaterThanOrEqualTo(o.c - 1e-6));
            case Mood.dark:
              expect(s.l, closeTo(o.l * 0.7, 1e-9));
              expect(s.c, lessThanOrEqualTo(o.c * 0.9 + 1e-9));
          }
        }
      }
    });

    test('in-gamut shifts are exact (Muted of a mid colour)', () {
      final c = OkLab.fromHex('#808060');
      expect(
        applyMood(c, Mood.muted).toOkLch().c,
        closeTo(c.toOkLch().c * mutedChroma, 1e-12),
      );
    });

    test('an out-of-gamut shift has its chroma reduced', () {
      final c = OkLab.fromHex('#FF0000');
      final s = applyMood(c, Mood.vivid).toOkLch();
      expect(s.c, lessThan(c.toOkLch().c * vividChroma));
      expect(s.isInGamut, isTrue);
    });

    test('extraction keeps original and shifted', () {
      final bytes = _fixture('town');
      final plain = extract(bytes, ExtractionRequest(count: 5));
      final dark = extract(bytes, ExtractionRequest(count: 5, mood: Mood.dark));
      for (var i = 0; i < 5; i++) {
        expect(dark.colors[i].original.l, plain.colors[i].original.l);
        expect(
          dark.colors[i].shifted.l,
          closeTo(plain.colors[i].original.l * 0.7, 1e-9),
        );
        expect(plain.colors[i].shifted, same(plain.colors[i].original));
      }
    });
  });

  group('transparency', () {
    test('transparent pixels are ignored', () {
      final bytes = pngOf(40, 20, (x, y) {
        return x < 20 ? (255, 0, 0, 0) : (20, 60, 200, 255);
      });
      final r = extract(bytes, ExtractionRequest(count: 3));
      expect(r.colors, hasLength(1));
      expect(r.colors.single.original.toHex(), '#143CC8');
      expect(r.colors.single.prominence, 1.0);
    });

    test('an all-transparent image gives no colours', () {
      final bytes = pngOf(20, 20, (x, y) => (255, 0, 0, 10));
      expect(extract(bytes, ExtractionRequest(count: 3)).colors, isEmpty);
    });
  });

  test('bad bytes throw FormatException', () {
    expect(
      () => extract(
        Uint8List.fromList(utf8.encode('definitely not a photo')),
        ExtractionRequest(count: 3),
      ),
      throwsFormatException,
    );
  });

  test('markers point at each colour\'s representative pixel', () {
    final bytes = pngOf(60, 30, (x, y) {
      return x < 30 ? (200, 40, 40, 255) : (40, 40, 200, 255);
    });
    void expectMarkersOnTheirColour(Uint8List bytes, int count) {
      final n = normalizeImage(bytes);
      final r = extract(bytes, ExtractionRequest(count: count));
      for (final c in r.colors) {
        final px = n.labAt(n.indexAt(c.x, c.y));
        expect(
          ciede2000(px.toLab(), c.original.toLab()),
          lessThan(dedupeDeltaE),
          reason: 'marker of ${c.original.toHex()} at (${c.x}, ${c.y})',
        );
      }
    }

    final r = extract(bytes, ExtractionRequest(count: 3));
    expect(r.colors, hasLength(2));
    expectMarkersOnTheirColour(bytes, 3);
    expectMarkersOnTheirColour(_fixture('cliff_side_sea'), 6);
  });
}
