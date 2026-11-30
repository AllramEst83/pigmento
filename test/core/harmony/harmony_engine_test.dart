import 'package:flutter_test/flutter_test.dart' hide Matcher;
import 'package:pigmento/core/color/ciede2000.dart';
import 'package:pigmento/core/color/color_item_color.dart';
import 'package:pigmento/core/color/oklab.dart';
import 'package:pigmento/core/color/ryb.dart';
import 'package:pigmento/core/harmony/harmony_engine.dart';
import 'package:pigmento/core/matching/match_thresholds.dart';
import 'package:pigmento/core/matching/matcher.dart';
import 'package:pigmento/core/model/color_system.dart';

import '../../helpers/palettes.dart';

/// Smallest signed difference between two hues, in degrees.
double hueDiff(double a, double b) {
  final d = normalizeHue(a - b);
  return d > 180 ? d - 360 : d;
}

const expectedSlots = {
  HarmonyType.complementary: 1,
  HarmonyType.analogous: 2,
  HarmonyType.splitComplementary: 2,
  HarmonyType.triadic: 2,
  HarmonyType.tetradic: 3,
  HarmonyType.square: 3,
  HarmonyType.monochromatic: 3,
};

// Independent OKLCH hue bands (as in ryb_test).
const greenBand = (125.0, 165.0);

ColorItem byCode(List<ColorItem> palette, String code) =>
    palette.firstWhere((p) => p.code == code);

List<String?> codes(HarmonyResult r) => [
  r.baseSlot.candidate?.item.code,
  for (final s in r.slots) s.candidate?.item.code,
];

void main() {
  final supra = supracolor80();
  final supraMatcher = Matcher(supra);

  group('complement of a Supracolor red', () {
    for (final code in ['070', '075']) {
      final red = byCode(supra, code);
      final base = red.okLab.toOkLch();

      test('$code: RYB complement is a green pencil', () {
        final r = harmony(base, HarmonyType.complementary, supraMatcher);
        expect(r.model, WheelModel.ryb);
        expect(r.baseSlot.candidate!.item.code, code);
        expect(r.baseSlot.candidate!.deltaE, closeTo(0, 1e-9));
        final slot = r.slots.single;
        expect(slot.noClosePencil, isFalse);
        final h = slot.candidate!.item.okLab.toOkLch().h;
        expect(h, inInclusiveRange(greenBand.$1, greenBand.$2));
      });

      test('$code: OKLCH complement differs, cyan/teal-ward', () {
        final ryb = harmony(base, HarmonyType.complementary, supraMatcher);
        final ok = harmony(
          base,
          HarmonyType.complementary,
          supraMatcher,
          model: WheelModel.oklch,
        );
        final rybPencil = ryb.slots.single.candidate!.item;
        final okPencil = ok.slots.single.candidate!.item;
        expect(okPencil.code, isNot(rybPencil.code));
        final h = okPencil.okLab.toOkLch().h;
        expect(h, inInclusiveRange(170.0, 240.0));
        expect(h, greaterThan(rybPencil.okLab.toOkLch().h));
      });
    }
  });

  group('slot counts', () {
    final systems = {
      'Supracolor 80': supra,
      'synthetic fixture': synthetic15(),
    };
    for (final MapEntry(key: name, value: palette) in systems.entries) {
      final matcher = Matcher(palette);
      for (final model in WheelModel.values) {
        for (final type in HarmonyType.values) {
          test('$name, $model, $type', () {
            for (final hex in ['#D91433', '#2E7D32', '#F0D000', '#3949AB']) {
              final r = harmony(
                OkLch.fromHex(hex),
                type,
                matcher,
                model: model,
              );
              expect(r.type, type);
              expect(r.slots, hasLength(expectedSlots[type]));
              for (final s in [r.baseSlot, ...r.slots]) {
                expect(
                  palette.any((p) => identical(p, s.candidate!.item)),
                  isTrue,
                );
              }
            }
          });
        }
      }
    }

    test('monochromatic 3 to 5 steps', () {
      for (final n in [3, 4, 5]) {
        final r = harmony(
          OkLch.fromHex('#3949AB'),
          HarmonyType.monochromatic,
          supraMatcher,
          monoSteps: n,
        );
        expect(r.slots, hasLength(n));
      }
      for (final n in [2, 6]) {
        expect(
          () => harmony(
            OkLch.fromHex('#3949AB'),
            HarmonyType.monochromatic,
            supraMatcher,
            monoSteps: n,
          ),
          throwsArgumentError,
        );
      }
    });
  });

  group('targets', () {
    final base = OkLch.fromHex('#D91433');

    test('OKLCH mode: hue offsets applied directly, L and C kept', () {
      final r = harmony(
        base,
        HarmonyType.tetradic,
        supraMatcher,
        model: WheelModel.oklch,
      );
      expect([for (final s in r.slots) s.offset], [60, 180, 240]);
      for (final s in r.slots) {
        expect(s.targetOkLch.l, base.l);
        expect(s.targetOkLch.c, base.c);
        expect(
          hueDiff(s.targetOkLch.h, base.h + s.offset).abs(),
          lessThan(1e-9),
        );
      }
    });

    test('RYB mode: offsets applied in RYB hue, L and C kept', () {
      final r = harmony(base, HarmonyType.square, supraMatcher);
      expect([for (final s in r.slots) s.offset], [90, 180, 270]);
      final baseRyb = okHueToRyb(base.h);
      for (final s in r.slots) {
        expect(s.targetOkLch.l, base.l);
        expect(s.targetOkLch.c, base.c);
        expect(
          hueDiff(okHueToRyb(s.targetOkLch.h), baseRyb + s.offset).abs(),
          lessThan(1e-6),
        );
      }
    });

    test('table offsets for every hue harmony', () {
      List<double> offsets(HarmonyType t) => [
        for (final s in harmony(base, t, supraMatcher).slots) s.offset,
      ];
      expect(offsets(HarmonyType.complementary), [180]);
      expect(offsets(HarmonyType.analogous), [-30, 30]);
      expect(offsets(HarmonyType.splitComplementary), [150, 210]);
      expect(offsets(HarmonyType.triadic), [120, 240]);
    });

    test('monochromatic keeps hue and chroma, steps L across 0.25–0.90', () {
      final r = harmony(
        base,
        HarmonyType.monochromatic,
        supraMatcher,
        monoSteps: 3,
      );
      expect(
        [for (final s in r.slots) s.targetOkLch.l],
        [closeTo(0.25, 1e-12), closeTo(0.575, 1e-12), closeTo(0.90, 1e-12)],
      );
      for (final s in r.slots) {
        expect(s.targetOkLch.c, base.c);
        expect(s.targetOkLch.h, base.h);
        expect(s.offset, 0);
      }
    });
  });

  group('analogous spread', () {
    final base = OkLch.fromHex('#D91433');
    for (final spread in [15.0, 45.0]) {
      test('$spread accepted', () {
        final r = harmony(
          base,
          HarmonyType.analogous,
          supraMatcher,
          analogousSpread: spread,
        );
        expect([for (final s in r.slots) s.offset], [-spread, spread]);
      });
    }
    for (final spread in [10.0, 50.0, double.nan]) {
      test('$spread rejected', () {
        expect(
          () => harmony(
            base,
            HarmonyType.analogous,
            supraMatcher,
            analogousSpread: spread,
          ),
          throwsArgumentError,
        );
      });
    }
  });

  test('no close pencil: slot marked, nearest still reported', () {
    final white = item('W', '#FFFFFF');
    final red = item('R', '#FF0000');
    final r = harmony(
      OkLch.fromHex('#FF0000'),
      HarmonyType.complementary,
      Matcher([red, white]),
    );
    expect(r.baseSlot.noClosePencil, isFalse);
    final slot = r.slots.single;
    expect(slot.noClosePencil, isTrue);
    expect(slot.candidate, isNotNull);
    expect(slot.candidate!.deltaE, greaterThan(noClosePencilAbove));
    final nearest = Matcher([red, white])
        .rank(slot.targetOkLch.toOkLab().toLab())
        .first;
    expect(slot.candidate!.item, same(nearest.item));
  });

  test('empty palette: every slot is no close pencil with no candidate', () {
    final r = harmony(
      OkLch.fromHex('#FF0000'),
      HarmonyType.triadic,
      Matcher(const []),
    );
    for (final s in [r.baseSlot, ...r.slots]) {
      expect(s.candidate, isNull);
      expect(s.noClosePencil, isTrue);
    }
  });

  group('low chroma', () {
    test('a near-grey base carries the warning', () {
      final grey = OkLch.fromHex('#808080');
      expect(grey.c, lessThan(lowChromaLimit));
      final r = harmony(grey, HarmonyType.complementary, supraMatcher);
      expect(r.lowChromaWarning, isTrue);
    });

    test('a saturated base does not', () {
      final r = harmony(
        OkLch.fromHex('#D91433'),
        HarmonyType.complementary,
        supraMatcher,
      );
      expect(r.lowChromaWarning, isFalse);
    });

    test('limit is exclusive', () {
      final atLimit = OkLch(0.6, lowChromaLimit, 30);
      expect(
        harmony(
          atLimit,
          HarmonyType.complementary,
          supraMatcher,
        ).lowChromaWarning,
        isFalse,
      );
    });
  });

  group('duplicate avoidance', () {
    String grey(double l) => OkLch(l, 0, 0).toHex();
    final dark = item('D', grey(0.25));
    final mid = item('M', grey(0.575));
    final midNear = item('N', grey(0.62));
    final light = item('L', grey(0.90));

    test('later slot takes the next-best unused pencil within ΔE 15', () {
      final r = harmony(
        OkLch.fromHex(mid.hex),
        HarmonyType.monochromatic,
        Matcher([dark, mid, midNear, light]),
      );
      expect(codes(r), ['M', 'D', 'N', 'L']);
      expect(
        r.slots[1].candidate!.deltaE,
        lessThanOrEqualTo(noClosePencilAbove),
      );
      expect(r.slots[1].noClosePencil, isFalse);
    });

    test('a no-close-pencil slot does not claim its nearest pencil', () {
      // Base slot (L 0.10) and the L 0.25 step are far from every grey, so
      // they only show M for reference; the L 0.575 step matches M closely
      // and must keep it rather than move to N.
      final r = harmony(
        OkLch(0.10, 0, 0),
        HarmonyType.monochromatic,
        Matcher([mid, midNear]),
      );
      expect(r.baseSlot.noClosePencil, isTrue);
      expect(r.baseSlot.candidate!.item.code, 'M');
      expect(r.slots[0].noClosePencil, isTrue);
      expect(r.slots[0].candidate!.item.code, 'M');
      expect(r.slots[1].noClosePencil, isFalse);
      expect(r.slots[1].candidate!.item.code, 'M');
      expect(r.slots[1].candidate!.deltaE, lessThan(1));
    });

    test('falls back to repeating the pencil when no unused one is close', () {
      final r = harmony(
        OkLch.fromHex(mid.hex),
        HarmonyType.monochromatic,
        Matcher([dark, mid, light]),
      );
      expect(codes(r), ['M', 'D', 'M', 'L']);
      expect(r.slots[1].noClosePencil, isFalse);
    });
  });

  test('slot ΔE is measured against the unclipped target Lab', () {
    // A vivid base: square targets fall outside the sRGB gamut.
    final r = harmony(
      OkLch(0.7, 0.3, 140),
      HarmonyType.square,
      supraMatcher,
      model: WheelModel.oklch,
    );
    expect(r.slots.any((s) => !s.targetOkLch.isInGamut), isTrue);
    for (final s in [r.baseSlot, ...r.slots]) {
      final lab = s.targetOkLch.toOkLab().toLab();
      expect(s.candidate!.deltaE, ciede2000(lab, s.candidate!.item.lab));
    }
  });

  test('deterministic', () {
    for (final type in HarmonyType.values) {
      for (final model in WheelModel.values) {
        List<String?> run() => codes(
          harmony(OkLch.fromHex('#4DC3BB'), type, Matcher(supra), model: model),
        );
        expect(run(), run());
      }
    }
  });
}
