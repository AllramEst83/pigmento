import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/color/oklab.dart';
import 'package:pigmento/core/color/ryb.dart';

/// Smallest signed difference between two hues, in degrees.
double hueDiff(double a, double b) {
  final d = normalizeHue(a - b);
  return d > 180 ? d - 360 : d;
}

double complementOkHue(String hex) =>
    rybToOkHue(okHueToRyb(OkLch.fromHex(hex).h) + 180);

void main() {
  test('anchors map to 0/60/…/300', () {
    for (var i = 0; i < rybAnchorHexes.length; i++) {
      final ok = OkLch.fromHex(rybAnchorHexes[i]).h;
      expect(
        hueDiff(okHueToRyb(ok), i * 60.0).abs(),
        lessThan(1e-9),
        reason: rybAnchorHexes[i],
      );
      expect(hueDiff(rybToOkHue(i * 60.0), ok).abs(), lessThan(1e-9));
    }
  });

  group('complements', () {
    final green = OkLch.fromHex(rybGreenHex).h;
    final violet = OkLch.fromHex(rybVioletHex).h;
    final orange = OkLch.fromHex(rybOrangeHex).h;

    test('red → green', () {
      expect(
        hueDiff(complementOkHue('#FF0000'), green).abs(),
        lessThanOrEqualTo(10),
      );
    });
    test('yellow → violet', () {
      expect(
        hueDiff(complementOkHue('#FFFF00'), violet).abs(),
        lessThanOrEqualTo(10),
      );
    });
    test('blue → orange', () {
      expect(
        hueDiff(complementOkHue('#0000FF'), orange).abs(),
        lessThanOrEqualTo(10),
      );
    });

    // Independent OKLCH hue bands, not derived from the anchors.
    const greenBand = (125.0, 165.0);
    const violetBand = (280.0, 330.0);
    const orangeBand = (40.0, 75.0);
    const rows = [
      ('#FF0000', greenBand),
      ('#E03030', greenBand),
      ('#FFFF00', violetBand),
      ('#F0D000', violetBand),
      ('#0000FF', orangeBand),
      ('#2040E0', orangeBand),
    ];
    for (final (hex, band) in rows) {
      test('$hex complement lands in OKLCH band $band', () {
        final h = complementOkHue(hex);
        expect(h, inInclusiveRange(band.$1, band.$2));
      });
    }
  });

  test('invertible over 0..359', () {
    for (var h = 0; h < 360; h++) {
      final back = rybToOkHue(okHueToRyb(h.toDouble()));
      expect(hueDiff(back, h.toDouble()).abs(), lessThan(1e-6), reason: '$h');
      final fwd = okHueToRyb(rybToOkHue(h.toDouble()));
      expect(hueDiff(fwd, h.toDouble()).abs(), lessThan(1e-6), reason: '$h');
    }
  });

  test('strictly monotonic with exactly one wrap', () {
    var wraps = 0;
    var prev = okHueToRyb(0);
    for (var h = 1; h <= 360; h++) {
      final r = okHueToRyb(h.toDouble());
      final step = normalizeHue(r - prev);
      expect(step, greaterThan(0), reason: 'at $h');
      expect(step, lessThan(180), reason: 'at $h');
      if (r < prev) wraps++;
      prev = r;
    }
    expect(wraps, 1);
  });

  test('outputs are normalised to [0, 360)', () {
    for (final h in [-720.0, -1.0, 0.0, 359.999, 360.0, 1000.0]) {
      expect(okHueToRyb(h), inInclusiveRange(0, 359.999999999));
      expect(rybToOkHue(h), inInclusiveRange(0, 359.999999999));
    }
  });
}
