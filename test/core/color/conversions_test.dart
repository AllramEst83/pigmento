import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/color/cielab.dart';
import 'package:pigmento/core/color/color_item_color.dart';
import 'package:pigmento/core/color/oklab.dart';
import 'package:pigmento/core/color/srgb.dart';
import 'package:pigmento/core/model/color_system.dart';

void expectLab(Lab lab, double l, double a, double b, double tol) {
  expect(lab.l, closeTo(l, tol), reason: 'L of $lab');
  expect(lab.a, closeTo(a, tol), reason: 'a of $lab');
  expect(lab.b, closeTo(b, tol), reason: 'b of $lab');
}

void expectOkLab(OkLab lab, double l, double a, double b, double tol) {
  expect(lab.l, closeTo(l, tol), reason: 'L of $lab');
  expect(lab.a, closeTo(a, tol), reason: 'a of $lab');
  expect(lab.b, closeTo(b, tol), reason: 'b of $lab');
}

void main() {
  group('CIELAB reference', () {
    test('white', () => expectLab(Lab.fromHex('#FFFFFF'), 100, 0, 0, 0.01));
    test('black', () => expectLab(Lab.fromHex('#000000'), 0, 0, 0, 0.01));
    test(
      'red',
      () => expectLab(Lab.fromHex('#FF0000'), 53.24, 80.09, 67.20, 0.01),
    );
    test('lightness is L*', () {
      final lab = Lab.fromHex('#808080');
      expect(lab.lightness, lab.l);
    });
  });

  group('OKLab reference (Ottosson)', () {
    // XYZ → OKLab rows from Ottosson's "A perceptual color space for image
    // processing" (2020).
    const rows = [
      [0.950, 1.000, 1.089, 1.000, 0.000, 0.000],
      [1.000, 0.000, 0.000, 0.450, 1.236, -0.019],
      [0.000, 1.000, 0.000, 0.922, -0.671, 0.263],
      [0.000, 0.000, 1.000, 0.153, -1.415, -0.449],
    ];
    for (final r in rows) {
      test('XYZ(${r[0]}, ${r[1]}, ${r[2]})', () {
        expectOkLab(
          OkLab.fromXyz(Xyz(r[0], r[1], r[2])),
          r[3],
          r[4],
          r[5],
          1e-3,
        );
      });
    }

    test('sRGB white is (1, 0, 0)', () {
      expectOkLab(OkLab.fromHex('#FFFFFF'), 1, 0, 0, 1e-3);
    });

    test('Lab bridge agrees with direct CIELAB', () {
      for (final hex in ['#FF0000', '#00A000', '#123456', '#FFFFFF']) {
        final viaOk = OkLab.fromHex(hex).toLab();
        final direct = Lab.fromHex(hex);
        expectLab(viaOk, direct.l, direct.a, direct.b, 1e-3);
      }
    });
  });

  group('hex parsing', () {
    test('accepts #a1b2c3 and A1B2C3', () {
      expect(Srgb.fromHex('#a1b2c3').toHex(), '#A1B2C3');
      expect(Srgb.fromHex('A1B2C3').toHex(), '#A1B2C3');
    });

    for (final bad in ['#ABC', '#GG0000', '']) {
      test('rejects "$bad"', () {
        expect(() => Srgb.fromHex(bad), throwsFormatException);
      });
    }
  });

  group('OKLCH', () {
    test('grey has hue 0 and no NaN', () {
      for (final hex in ['#000000', '#808080', '#FFFFFF', '#3C3C3C']) {
        final lch = OkLch.fromHex(hex);
        expect(lch.c, lessThan(greyChromaThreshold), reason: hex);
        expect(lch.h, 0, reason: hex);
        expect(lch.h.isNaN, isFalse);
      }
    });

    test('hue is normalised to [0, 360)', () {
      expect(OkLch(0.5, 0.1, -30).h, closeTo(330, 1e-9));
      expect(OkLch(0.5, 0.1, 720).h, 0);
      expect(OkLch(0.5, 0.1, 360).h, 0);
      expect(normalizeHue(-1e-20), lessThan(360));
    });
  });

  group('gamut', () {
    test('OKLCH(0.7, 0.4, 150) is out of gamut and clamps to a valid hex', () {
      final lch = OkLch(0.7, 0.4, 150);
      expect(lch.isInGamut, isFalse);
      expect(lch.toSrgb().isInGamut(), isFalse);
      // Unclipped sRGB ≈ (-0.604, 0.8387, -0.327): R and B clamp to 0,
      // G rounds to 214 (0xD6).
      expect(lch.toHex(), '#00D600');
    });

    test('in-gamut hex is unchanged by toHex', () {
      for (final hex in ['#FF0000', '#123456', '#00A000', '#FFFFFF']) {
        expect(OkLch.fromHex(hex).toHex(), hex);
        expect(Srgb.fromHex(hex).isInGamut(), isTrue);
      }
    });

    test('Lab keeps out-of-gamut values unclipped', () {
      final lab = OkLch(0.7, 0.4, 150).toOkLab().toLab();
      final back = OkLab.fromSrgb(lab.toSrgb());
      final orig = OkLch(0.7, 0.4, 150).toOkLab();
      expectOkLab(back, orig.l, orig.a, orig.b, 1e-6);
    });

    test('in-gamut colours report in gamut', () {
      expect(Srgb.fromHex('#FF0000').isInGamut(), isTrue);
      expect(OkLab.fromHex('#0000FF').isInGamut, isTrue);
    });
  });

  group('round trip over bundled Supracolor asset', () {
    late List<ColorItem> items;

    setUpAll(() {
      final json = File('assets/systems/cda_supracolor_soft.json')
          .readAsStringSync();
      items = ColorSystem.fromJson(jsonDecode(json) as Map<String, dynamic>)
          .items;
    });

    test('asset has items', () => expect(items, isNotEmpty));

    test('hex → OKLab → hex is identical', () {
      for (final item in items) {
        expect(OkLab.fromHex(item.hex).toHex(), item.hex, reason: item.code);
      }
    });

    test('hex → Lab → hex is identical', () {
      // The extra darks exercise the linear (L* <= 8) branch of Lab → XYZ.
      final hexes = [
        ...items.map((i) => i.hex),
        '#000000',
        '#050505',
        '#0A0A0A',
        '#1A0000',
      ];
      for (final hex in hexes) {
        expect(Lab.fromHex(hex).toHex(), hex);
      }
    });

    void expectSrgb(Srgb got, Srgb want, String reason) {
      expect(got.r, closeTo(want.r, 1e-6), reason: reason);
      expect(got.g, closeTo(want.g, 1e-6), reason: reason);
      expect(got.b, closeTo(want.b, 1e-6), reason: reason);
    }

    test('sRGB → Lab → sRGB round trips in float', () {
      for (final item in items) {
        final c = Srgb.fromHex(item.hex);
        expectSrgb(Lab.fromSrgb(c).toSrgb(), c, item.code);
      }
    });

    test('sRGB → OKLab → sRGB round trips in float', () {
      for (final item in items) {
        final c = Srgb.fromHex(item.hex);
        expectSrgb(OkLab.fromSrgb(c).toSrgb(), c, item.code);
      }
    });

    test('XYZ → OKLab → XYZ round trips in float', () {
      for (final item in items) {
        final x = Xyz.fromLinearRgb(Srgb.fromHex(item.hex).toLinear());
        final back = OkLab.fromXyz(x).toXyz();
        expect(back.x, closeTo(x.x, 1e-6), reason: item.code);
        expect(back.y, closeTo(x.y, 1e-6), reason: item.code);
        expect(back.z, closeTo(x.z, 1e-6), reason: item.code);
      }
    });

    test('ColorItem extension memoises per instance', () {
      final item = items.first;
      expect(identical(item.lab, item.lab), isTrue);
      expect(identical(item.okLab, item.okLab), isTrue);
      expectLab(
        item.lab,
        Lab.fromHex(item.hex).l,
        Lab.fromHex(item.hex).a,
        Lab.fromHex(item.hex).b,
        1e-12,
      );
    });
  });
}
