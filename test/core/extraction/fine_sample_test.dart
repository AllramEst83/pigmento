import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/color/oklab.dart';
import 'package:pigmento/core/color/srgb.dart';
import 'package:pigmento/core/extraction/normalize.dart';

/// A [w] × [h] RGBA image filled by [at] (x, y) → (r, g, b, a).
RgbaPixels _pixels(
  int w,
  int h,
  (int, int, int, int) Function(int x, int y) at,
) {
  final rgba = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final (r, g, b, a) = at(x, y);
      rgba.setAll((y * w + x) * 4, [r, g, b, a]);
    }
  }
  return RgbaPixels(width: w, height: h, rgba: rgba);
}

OkLab _lab(int r, int g, int b) => OkLab.fromLinearRgb(
  LinearRgb(
    srgbToLinear(r / 255),
    srgbToLinear(g / 255),
    srgbToLinear(b / 255),
  ),
);

void _expectLab(OkLab? actual, OkLab expected) {
  expect(actual, isNotNull);
  expect(actual!.l, closeTo(expected.l, 1e-9));
  expect(actual.a, closeTo(expected.a, 1e-9));
  expect(actual.b, closeTo(expected.b, 1e-9));
}

void main() {
  test('samples the 3×3 window under the spot, not a coarse grid', () {
    // A 1-pixel-wide red column at x = 50 in a 100 px white image, thick
    // enough at 3 px to fill the window.
    final p = _pixels(
      100,
      10,
      (x, y) => x >= 49 && x <= 51 ? (255, 0, 0, 255) : (255, 255, 255, 255),
    );
    _expectLab(p.sample(50.5 / 100, 0.5), _lab(255, 0, 0));
    _expectLab(p.sample(10.5 / 100, 0.5), _lab(255, 255, 255));
  });

  test('averages in linear light and skips transparent pixels', () {
    final p = _pixels(
      3,
      3,
      (x, y) => x == 0
          ? (0, 0, 0, 0) // transparent
          : x == 1
          ? (255, 255, 255, 255)
          : (0, 0, 0, 255),
    );
    final mid = srgbToLinear(1) / 2;
    _expectLab(
      p.sample(0.5, 0.5),
      OkLab.fromLinearRgb(LinearRgb(mid, mid, mid)),
    );
  });

  test('a fully transparent window samples null', () {
    final p = _pixels(3, 3, (_, _) => (10, 20, 30, 0));
    expect(p.sample(0.5, 0.5), isNull);
  });

  test('edges clamp the window inside the image', () {
    final p = _pixels(4, 4, (_, _) => (40, 80, 120, 255));
    _expectLab(p.sample(0, 0), _lab(40, 80, 120));
    _expectLab(p.sample(1, 1), _lab(40, 80, 120));
    expect(() => p.sample(1.1, 0), throwsRangeError);
  });

  test('white-balance gains apply like whiteBalance does', () {
    // A normalised image whose window is a warm grey.
    const w = 3, h = 3;
    final linear = Float64List(w * h * 3);
    final lab = Float64List(w * h * 3);
    for (var i = 0; i < w * h; i++) {
      linear.setAll(i * 3, [0.6, 0.5, 0.4]);
      final c = OkLab.fromLinearRgb(const LinearRgb(0.6, 0.5, 0.4));
      lab.setAll(i * 3, [c.l, c.a, c.b]);
    }
    final image = NormalizedImage(
      width: w,
      height: h,
      linear: linear,
      lab: lab,
      opaque: Uint8List(w * h)..fillRange(0, w * h, 1),
    );
    final gains = whiteBalanceGains(image, 0.5, 0.5)!;
    final balanced = whiteBalance(image, 0.5, 0.5);
    expect(balanced.linear[0], closeTo(0.6 * gains.$1, 1e-12));
    expect(balanced.linear[1], closeTo(0.5 * gains.$2, 1e-12));
    expect(balanced.linear[2], closeTo(0.4 * gains.$3, 1e-12));
    // The balanced reference is neutral.
    expect(balanced.labAt(4).a, closeTo(0, 1e-6));
    expect(balanced.labAt(4).b, closeTo(0, 1e-6));

    final p = _pixels(3, 3, (_, _) => (200, 180, 160, 255));
    final r = srgbToLinear(200 / 255) * gains.$1;
    final g = srgbToLinear(180 / 255) * gains.$2;
    final b = srgbToLinear(160 / 255) * gains.$3;
    _expectLab(
      p.sample(0.5, 0.5, gains: gains),
      OkLab.fromLinearRgb(LinearRgb(r, g, b)),
    );
  });
}
