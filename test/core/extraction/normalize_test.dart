import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pigmento/core/color/oklab.dart';
import 'package:pigmento/core/color/srgb.dart';
import 'package:pigmento/core/extraction/normalize.dart';

import 'test_images.dart';

void main() {
  test('downscales to the long side and keeps the aspect ratio', () {
    final n = normalizeImage(File(fixturePath('town')).readAsBytesSync());
    expect(n.width, 256);
    expect(n.height, 144);
  });

  test('bad bytes throw FormatException', () {
    expect(
      () => normalizeImage(Uint8List.fromList(utf8.encode('not an image'))),
      throwsFormatException,
    );
    expect(() => normalizeImage(Uint8List(0)), throwsFormatException);
  });

  test('EXIF orientation 6 is baked in', () {
    final stored = img.decodeJpg(
      File(fixturePath('hote_view')).readAsBytesSync(),
    )!;
    stored.exif = img.ExifData()..imageIfd.orientation = 1;
    final uprightBytes = img.encodeJpg(stored, quality: 95);
    stored.exif = img.ExifData()..imageIfd.orientation = 6;
    final rotatedBytes = img.encodeJpg(stored, quality: 95);

    // No downscale, so the comparison is pixel-exact.
    final upright = normalizeImage(uprightBytes, longSide: 1024);
    final rotated = normalizeImage(rotatedBytes, longSide: 1024);
    expect(rotated.width, upright.height);
    expect(rotated.height, upright.width);
    // Orientation 6: display = stored rotated 90° clockwise, so
    // rotated(x, y) = upright(y, H − 1 − x).
    for (var y = 0; y < rotated.height; y++) {
      for (var x = 0; x < rotated.width; x++) {
        final r = y * rotated.width + x;
        final u = (upright.height - 1 - x) * upright.width + y;
        for (var c = 0; c < 3; c++) {
          expect(rotated.lab[r * 3 + c], upright.lab[u * 3 + c]);
        }
      }
    }
  });

  test('white balance on a grey patch with a warm cast makes it neutral', () {
    final bytes = pngOf(60, 60, (x, y) {
      final inPatch = x >= 20 && x < 40 && y >= 20 && y < 40;
      if (inPatch) return (196, 168, 128, 255); // warm-cast grey
      return x < 30 ? (180, 90, 40, 255) : (60, 110, 170, 255);
    });
    final n = normalizeImage(bytes);
    expect(sampleAt(n, 0.5, 0.5)!.toOkLch().c, greaterThan(0.03));
    final balanced = whiteBalance(n, 0.5, 0.5);
    expect(sampleAt(balanced, 0.5, 0.5)!.toOkLch().c, lessThan(0.01));
    expect(balanced.width, n.width);
    // The rest of the image is shifted too, not left as is.
    expect(
      sampleAt(balanced, 0.05, 0.05)!.a,
      isNot(sampleAt(n, 0.05, 0.05)!.a),
    );
  });

  group('tap-to-pick', () {
    final bytes = pngOf(40, 20, (x, y) {
      return x < 20 ? (220, 30, 30, 255) : (30, 60, 220, 255);
    });
    final n = normalizeImage(bytes);
    final red = OkLab.fromSrgb(Srgb(220 / 255, 30 / 255, 30 / 255));

    test('samples the 3×3 OKLab mean at the spot', () {
      final s = sampleAt(n, 0.25, 0.5)!;
      expect(s.l, closeTo(red.l, 1e-9));
      expect(s.a, closeTo(red.a, 1e-9));
      expect(s.b, closeTo(red.b, 1e-9));
    });

    test('averages across an edge in OKLab', () {
      // Pixel x = 20 is the first blue column; its window spans 19..21.
      final s = sampleAt(n, 20.5 / 40, 0.5)!;
      final expected = <double>[];
      for (var c = 0; c < 3; c++) {
        var sum = 0.0;
        for (final px in [19, 20, 21]) {
          for (final py in [9, 10, 11]) {
            sum += n.lab[(py * 40 + px) * 3 + c];
          }
        }
        expected.add(sum / 9);
      }
      expect(s.l, closeTo(expected[0], 1e-12));
      expect(s.a, closeTo(expected[1], 1e-12));
      expect(s.b, closeTo(expected[2], 1e-12));
    });

    test('corners use the in-image part of the window', () {
      expect(sampleAt(n, 0, 0), isNotNull);
      expect(sampleAt(n, 1, 1), isNotNull);
    });

    test('outside [0, 1] throws RangeError', () {
      expect(() => sampleAt(n, -0.01, 0.5), throwsRangeError);
      expect(() => sampleAt(n, 0.5, 1.01), throwsRangeError);
      expect(() => sampleAt(n, double.nan, 0.5), throwsRangeError);
      expect(() => whiteBalance(n, 2, 0), throwsRangeError);
    });
  });

  test('downscaling ignores transparent source pixels', () {
    final bytes = pngOf(512, 256, (x, y) {
      return x < 256 ? (255, 0, 0, 0) : (0, 0, 255, 255);
    });
    final n = normalizeImage(bytes);
    expect(n.width, 256);
    expect(n.height, 128);
    final blue = OkLab.fromHex('#0000FF');
    for (var y = 0; y < n.height; y++) {
      for (var x = 0; x < n.width; x++) {
        final i = y * n.width + x;
        if (x < 128) {
          expect(n.opaque[i], 0, reason: '($x, $y)');
        } else {
          expect(n.opaque[i], 1, reason: '($x, $y)');
          final c = n.labAt(i);
          expect(c.l, closeTo(blue.l, 1e-9), reason: '($x, $y)');
          expect(c.a, closeTo(blue.a, 1e-9), reason: '($x, $y)');
          expect(c.b, closeTo(blue.b, 1e-9), reason: '($x, $y)');
        }
      }
    }
  });

  test(
    'a block at least half opaque is opaque, its colour from opaque pixels',
    () {
      // 2:1 downscale; source column 1 of each block is opaque blue, column 0
      // is red with alpha 127.
      final bytes = pngOf(512, 2, (x, y) {
        return x.isOdd ? (0, 0, 255, 255) : (255, 0, 0, 127);
      });
      final n = normalizeImage(bytes);
      expect(n.width, 256);
      final blue = OkLab.fromHex('#0000FF');
      for (var i = 0; i < n.pixelCount; i++) {
        expect(n.opaque[i], 1);
        expect(n.labAt(i).a, closeTo(blue.a, 1e-9));
      }
    },
  );

  test('pixels with alpha < 128 are transparent', () {
    final bytes = pngOf(20, 10, (x, y) {
      return x < 10 ? (255, 0, 0, 100) : (0, 0, 255, 200);
    });
    final n = normalizeImage(bytes);
    expect(n.opaque.sublist(0, 10), everyElement(0));
    expect(n.opaque.sublist(10, 20), everyElement(1));
    expect(sampleAt(n, 0.1, 0.5), isNull);
  });

  group('normalizeRgba', () {
    test('matches normalizeImage on the same pixels', () {
      final bytes = File(fixturePath('town')).readAsBytesSync();
      final decoded = img.decodeJpg(bytes)!;
      final rgba = decoded
          .convert(format: img.Format.uint8, numChannels: 4)
          .getBytes(order: img.ChannelOrder.rgba);
      final a = normalizeRgba(decoded.width, decoded.height, rgba);
      final b = normalizeImage(bytes);
      expect(a.width, b.width);
      expect(a.height, b.height);
      expect(a.lab, b.lab);
      expect(a.linear, b.linear);
      expect(a.opaque, b.opaque);
    });

    test('downscales to the long side and keeps small images as they are', () {
      final rgba = Uint8List(600 * 300 * 4)..fillRange(0, 600 * 300 * 4, 255);
      final big = normalizeRgba(600, 300, rgba);
      expect((big.width, big.height), (256, 128));
      final small = normalizeRgba(4, 2, Uint8List(4 * 2 * 4));
      expect((small.width, small.height), (4, 2));
    });

    test('transparent pixels are not opaque', () {
      final rgba = Uint8List.fromList([
        255, 0, 0, 255, //
        0, 0, 255, 0,
      ]);
      final n = normalizeRgba(2, 1, rgba);
      expect(n.opaque, [1, 0]);
      final red = OkLab.fromSrgb(Srgb(1, 0, 0));
      expect(n.lab[0], closeTo(red.l, 1e-9));
    });

    test('a size that does not match the bytes throws', () {
      expect(() => normalizeRgba(2, 2, Uint8List(12)), throwsArgumentError);
      expect(() => normalizeRgba(0, 1, Uint8List(0)), throwsArgumentError);
    });
  });
}
