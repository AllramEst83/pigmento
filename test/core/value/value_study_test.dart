import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/color/cielab.dart';
import 'package:pigmento/core/color/color_item_color.dart';
import 'package:pigmento/core/color/srgb.dart';
import 'package:pigmento/core/extraction/normalize.dart';
import 'package:pigmento/core/value/value_study.dart';

import '../../helpers/palettes.dart';
import '../extraction/test_images.dart';

/// RGBA bytes of [width]×[height] painted by [paint].
Uint8List _rgba(
  int width,
  int height,
  (int, int, int, int) Function(int x, int y) paint,
) {
  final out = Uint8List(width * height * 4);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final (r, g, b, a) = paint(x, y);
      final p = (y * width + x) * 4;
      out[p] = r;
      out[p + 1] = g;
      out[p + 2] = b;
      out[p + 3] = a;
    }
  }
  return out;
}

void _expectWellFormed(List<ValueBand> bands, int count, int pixels) {
  expect(bands, hasLength(count));
  var total = 0;
  var share = 0.0;
  for (final (i, b) in bands.indexed) {
    expect(b.index, i);
    expect(b.pixelCount, greaterThan(0));
    expect(b.minL, lessThanOrEqualTo(b.meanL + 1e-9));
    expect(b.meanL, lessThanOrEqualTo(b.maxL + 1e-9));
    if (i > 0) {
      expect(b.minL, greaterThanOrEqualTo(bands[i - 1].maxL));
      expect(b.meanL, greaterThanOrEqualTo(bands[i - 1].meanL));
    }
    total += b.pixelCount;
    share += b.share;
  }
  expect(total, pixels);
  expect(share, closeTo(1, 1e-9));
}

void main() {
  final town = normalizeImage(File(fixturePath('town')).readAsBytesSync());
  final box80 = supracolor80();

  test('L* from luminance matches CIELAB and inverts', () {
    for (final v in [0, 3, 10, 60, 128, 200, 255]) {
      final lin = srgbToLinear(v / 255);
      expect(
        lightnessOfLuminance(lin),
        closeTo(Lab.fromSrgb(Srgb(v / 255, v / 255, v / 255)).l, 1e-6),
      );
      expect(
        luminanceOfLightness(lightnessOfLuminance(lin)),
        closeTo(lin, 1e-12),
      );
    }
  });

  test('fixture photo, 4 bands: dark to light, shares sum to 100 %', () {
    final bands = computeImageValueBands(town, 4);
    _expectWellFormed(bands, 4, opaqueLightness(town).length);
    final study = mapBandPencils(bands, box80);
    final owned = {for (final p in box80) p.code};
    for (final b in study) {
      expect(owned, contains(b.pencil!.code));
    }
  });

  test('every band count gives exactly that many non-empty bands', () {
    for (var k = minValueBands; k <= maxValueBands; k++) {
      for (final name in fixtureNames) {
        final image = normalizeImage(File(fixturePath(name)).readAsBytesSync());
        _expectWellFormed(
          computeImageValueBands(image, k),
          k,
          opaqueLightness(image).length,
        );
      }
    }
  });

  test('1-D k-means finds clear clusters', () {
    final values = [
      for (var i = 0; i < 100; i++) 10.0 + (i % 3),
      for (var i = 0; i < 50; i++) 50.0 + (i % 3),
      for (var i = 0; i < 80; i++) 90.0 - (i % 3),
    ];
    final bands = computeValueBands(values, 3);
    expect(bands.map((b) => b.meanL.round()), [11, 51, 89]);
    expect(bands.map((b) => b.pixelCount), [100, 50, 80]);
  });

  test('flat image, 5 bands: 5 non-empty bands with equal L*', () {
    final image = normalizeRgba(
      20,
      10,
      _rgba(20, 10, (_, _) => (90, 90, 90, 255)),
    );
    final bands = computeImageValueBands(image, 5);
    _expectWellFormed(bands, 5, 200);
    final l = bands.first.meanL;
    for (final b in bands) {
      expect(b.meanL, closeTo(l, 1e-9));
      expect(b.minL, closeTo(l, 1e-9));
      expect(b.maxL, closeTo(l, 1e-9));
    }
    // Posterised: the same grey for every pixel.
    final out = posterizeRgba(
      _rgba(4, 4, (_, _) => (90, 90, 90, 255)),
      4,
      4,
      bands,
    );
    expect({for (var p = 0; p < out.length; p += 4) out[p]}, hasLength(1));
  });

  test('two tones, 3 bands: 3 non-empty bands, no crash', () {
    final rgba = _rgba(
      20,
      10,
      (x, _) => x < 10 ? (0, 0, 0, 255) : (255, 255, 255, 255),
    );
    final bands = computeImageValueBands(normalizeRgba(20, 10, rgba), 3);
    _expectWellFormed(bands, 3, 200);
    expect(bands.first.meanL, closeTo(0, 1e-4));
    expect(bands.last.meanL, closeTo(100, 1e-4));
    final out = posterizeRgba(rgba, 20, 10, bands);
    expect(out[0], 0);
    expect(out[(20 - 1) * 4], 255);
  });

  test('transparent pixels are ignored for limits and stay transparent', () {
    // Left half transparent white, right half opaque dark grey.
    final rgba = _rgba(
      20,
      10,
      (x, _) => x < 10 ? (255, 255, 255, 0) : (40, 40, 40, 255),
    );
    final image = normalizeRgba(20, 10, rgba);
    expect(opaqueLightness(image), hasLength(100));
    final bands = computeImageValueBands(image, 3);
    _expectWellFormed(bands, 3, 100);
    for (final b in bands) {
      expect(b.maxL, lessThan(30));
    }
    final out = posterizeRgba(rgba, 20, 10, bands);
    for (var y = 0; y < 10; y++) {
      for (var x = 0; x < 20; x++) {
        final p = (y * 20 + x) * 4;
        if (x < 10) {
          expect(out.sublist(p, p + 4), [0, 0, 0, 0]);
        } else {
          expect(out[p + 3], 255);
        }
      }
    }
  });

  test('fewer opaque pixels than bands: no bands', () {
    expect(computeValueBands([10, 20], 3), isEmpty);
    expect(computeValueBands(const [], 3), isEmpty);
    expect(() => computeValueBands([1], 0), throwsArgumentError);
    expect(
      () => posterizeRgba(Uint8List(4), 1, 1, const []),
      throwsArgumentError,
    );
  });

  test('posterised pixels take their band grey, banded by L*', () {
    final bands = computeImageValueBands(town, 4);
    final greys = {
      for (final b in bands) b.index: Srgb.fromHex(b.grey.toHex()),
    };
    // Every sRGB grey level and some colours.
    final pixels = [
      for (var v = 0; v < 256; v++) (v, v, v),
      for (var v = 0; v < 256; v += 5) (v, 255 - v, (v * 7) % 256),
    ];
    final rgba = Uint8List.fromList([
      for (final (r, g, b) in pixels) ...[r, g, b, 255],
    ]);
    final out = posterizeRgba(rgba, pixels.length, 1, bands);
    for (final (i, (r, g, b)) in pixels.indexed) {
      final l = Lab.fromSrgb(Srgb(r / 255, g / 255, b / 255)).l;
      final expected = greys[bandIndexOf(l, bands)]!;
      expect(out[i * 4], (expected.r * 255).round(), reason: '($r,$g,$b)');
      expect(out[i * 4 + 1], out[i * 4]);
      expect(out[i * 4 + 2], out[i * 4]);
      expect(out[i * 4 + 3], 255);
    }
  });

  test('determinism: the same photo gives the same limits and pencils', () {
    final again = normalizeImage(File(fixturePath('town')).readAsBytesSync());
    for (var k = minValueBands; k <= maxValueBands; k++) {
      final a = computeImageValueBands(town, k);
      final b = computeImageValueBands(again, k);
      expect(bandLimits(a), bandLimits(b));
      expect([for (final x in a) x.meanL], [for (final x in b) x.meanL]);
      expect(
        [for (final x in mapBandPencils(a, box80)) x.pencil!.code],
        [for (final x in mapBandPencils(b, box80)) x.pencil!.code],
      );
    }
  });

  group('band pencil', () {
    List<ValueBand> bandsAt(List<double> means) =>
        computeValueBands(means, means.length);

    test('the closest owned grey within the limit wins', () {
      final blue = item('blue', '#3A5BA0');
      final palette = [blue, item('grey', Lab(blue.lab.l + 8, 0, 0).toHex())];
      // The blue sits exactly on the band; the grey is just within the
      // limit, and still wins.
      final target = palette[0].lab.l;
      expect(
        (palette[1].lab.l - target).abs(),
        lessThan(neutralPencilMaxLDistance),
      );
      final study = mapBandPencils(bandsAt([target]), palette);
      expect(study.single.pencil!.code, 'grey');
    });

    test('no grey within the limit: the closest pencil of any family', () {
      final palette = [item('grey', '#222222'), item('yellow', '#F5D000')];
      final l = palette[1].lab.l;
      final study = mapBandPencils(bandsAt([l]), palette);
      expect(study.single.pencil!.code, 'yellow');
    });

    test('ties go to palette order', () {
      final palette = [item('a', '#808080'), item('b', '#808080')];
      final study = mapBandPencils(bandsAt([20, 50, 80]), palette);
      for (final b in study) {
        expect(b.pencil!.code, 'a');
      }
    });

    test('two bands on one pencil are flagged "same pencil"', () {
      final palette = [item('black', '#000000'), item('mid', '#777777')];
      final study = mapBandPencils(bandsAt([1, 3, 50]), palette);
      expect(
        [for (final b in study) b.pencil!.code],
        ['black', 'black', 'mid'],
      );
      expect([for (final b in study) b.samePencil], [true, true, false]);
    });

    test('empty palette: bands without pencils', () {
      final study = mapBandPencils(computeImageValueBands(town, 4), const []);
      expect(study, hasLength(4));
      for (final b in study) {
        expect(b.pencil, isNull);
        expect(b.samePencil, isFalse);
      }
    });

    test('80-box: every band maps to an owned pencil', () {
      for (var k = minValueBands; k <= maxValueBands; k++) {
        final study = mapBandPencils(computeImageValueBands(town, k), box80);
        expect(study, hasLength(k));
        for (final b in study) {
          expect(box80, contains(b.pencil));
        }
      }
    });
  });
}
