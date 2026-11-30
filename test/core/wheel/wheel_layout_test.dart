import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/color/color_item_color.dart';
import 'package:pigmento/core/harmony/harmony_engine.dart';
import 'package:pigmento/core/wheel/hue_family.dart';
import 'package:pigmento/core/wheel/wheel_layout.dart';

import '../../helpers/palettes.dart';

List<String> _codes(Iterable<WheelSlot> slots) => [
  for (final s in slots) s.item.code,
];

void main() {
  final box80 = supracolor80();

  group('hue family', () {
    test('greys are below the chroma limit', () {
      for (final hex in ['#FFFFFF', '#808080', '#000000', '#AAB6BB']) {
        expect(classify(item('g', hex), WheelModel.ryb), HueFamily.grey);
      }
    });

    test('dark, low-chroma oranges and yellows are brown', () {
      expect(classify(item('b', '#664A3F'), WheelModel.ryb), HueFamily.brown);
      expect(classify(item('b', '#8A6948'), WheelModel.ryb), HueFamily.brown);
      // Same hue, but too light or too saturated.
      expect(classify(item('o', '#F47216'), WheelModel.ryb), HueFamily.orange);
    });

    test('primaries land in their bands, whichever model is used', () {
      final cases = {
        '#FF0000': HueFamily.red,
        '#FF8000': HueFamily.orange,
        '#FFFF00': HueFamily.yellow,
        '#00A000': HueFamily.green,
        '#0000FF': HueFamily.blue,
        '#8000C0': HueFamily.violet,
      };
      for (final MapEntry(key: hex, value: family) in cases.entries) {
        for (final model in WheelModel.values) {
          expect(classify(item(hex, hex), model), family, reason: hex);
        }
      }
    });

    test('warm and cool halves', () {
      expect(HueFamily.brown.temperature, Temperature.warm);
      expect(HueFamily.red.temperature, Temperature.warm);
      expect(HueFamily.violet.temperature, Temperature.cool);
      expect(HueFamily.grey.temperature, isNull);
    });
  });

  group('hue layout of the 80 box', () {
    final layout = WheelLayout.build(palette: box80);

    test('chromatic pencils in hue order, evenly spaced from 0', () {
      final n = layout.outer.length;
      expect(n + layout.neutrals.length, 80);
      final hues = [
        for (final s in layout.outer) wheelHue(s.item, WheelModel.ryb),
      ];
      expect(hues, orderedEquals([...hues]..sort()));
      for (final (i, s) in layout.outer.indexed) {
        expect(s.angle, closeTo(i * 360 / n, 1e-9));
        expect(s.family.isNeutral, isFalse);
        expect(s.dimmed, isFalse);
        expect(s.missing, isFalse);
      }
    });

    test('neutrals sit in the inner disc in lightness order', () {
      expect(layout.neutrals, isNotEmpty);
      final ls = [for (final s in layout.neutrals) s.item.okLab.l];
      expect(ls, orderedEquals([...ls]..sort()));
      for (final s in layout.neutrals) {
        expect(s.family.isNeutral, isTrue);
        expect(s.radius, lessThan(outerRingMin));
      }
      expect(
        _codes(layout.outer)
            .toSet()
            .intersection(_codes(layout.neutrals).toSet()),
        isEmpty,
      );
      expect(_codes(layout.neutrals), containsAll(['001', '009', '059']));
    });

    test('hue-family sectors tile the ring', () {
      final total = layout.sectors.fold(0.0, (t, s) => t + s.sweep);
      expect(total, closeTo(360, 1e-9));
      expect(layout.sectors.every((s) => s.family != null), isTrue);
    });

    test('OKLCH model orders by OKLCH hue', () {
      final ok = WheelLayout.build(palette: box80, model: WheelModel.oklch);
      final hues = [for (final s in ok.outer) s.item.okLab.toOkLch().h];
      expect(hues, orderedEquals([...hues]..sort()));
      expect(_codes(ok.outer).toSet(), _codes(layout.outer).toSet());
    });
  });

  group('selection', () {
    final layout = WheelLayout.build(palette: box80);

    test('rotation 0 selects slot 0', () {
      expect(layout.selectedIndex(0), 0);
    });

    test('rotationFor(i) brings slot i under the pointer', () {
      for (var i = 0; i < layout.outer.length; i++) {
        expect(layout.rotationFor(i), -layout.outer[i].angle);
        expect(layout.selectedIndex(layout.rotationFor(i)), i);
        // Also after whole turns.
        expect(layout.selectedIndex(layout.rotationFor(i) + 720), i);
      }
    });

    test('nearest slot wins; ties go to the lower index', () {
      final four = WheelLayout.build(
        palette: [
          item('r', '#FF0000'),
          item('y', '#FFFF00'),
          item('g', '#00A000'),
          item('b', '#0000FF'),
        ],
      );
      expect(four.step, 90);
      expect(four.selectedIndex(-30), 0);
      expect(four.selectedIndex(-60), 1);
      expect(four.selectedIndex(-45), 0);
      expect(four.selectedIndex(-135), 1);
      expect(four.selectedIndex(45), 0);
      expect(four.selectedIndex(-315), 0);
      expect(four.selectedSlot(-180)!.item.code, 'g');
    });

    test('indexOfCode finds outer slots only', () {
      expect(layout.indexOfCode(layout.outer[7].item.code), 7);
      expect(layout.indexOfCode('001'), isNull);
      expect(layout.indexOfCode('nope'), isNull);
    });
  });

  group('ring mode', () {
    test('hue rings follow chroma normalised to the palette max', () {
      final layout = WheelLayout.build(palette: box80);
      final maxC = layout.outer
          .map((s) => s.item.okLab.toOkLch().c)
          .reduce((a, b) => a > b ? a : b);
      for (final s in layout.outer) {
        final c = s.item.okLab.toOkLch().c;
        expect(
          s.radius,
          closeTo(
            outerRingMin + (outerRingMax - outerRingMin) * c / maxC,
            1e-9,
          ),
        );
      }
      expect(layout.outer.map((s) => s.radius), contains(closeTo(1, 1e-9)));
    });

    test('value rings follow OKLCH lightness', () {
      final layout = WheelLayout.build(
        palette: box80,
        ringMode: RingMode.value,
      );
      for (final s in layout.outer) {
        final l = s.item.okLab.l.clamp(0.0, 1.0);
        expect(
          s.radius,
          closeTo(outerRingMin + (outerRingMax - outerRingMin) * l, 1e-9),
        );
      }
    });
  });

  group('groupings', () {
    test('pen order follows the palette, not hue', () {
      final layout = WheelLayout.build(
        palette: box80,
        grouping: WheelGrouping.penOrder,
      );
      final chromatic = [
        for (final i in box80)
          if (!classify(i, WheelModel.ryb).isNeutral) i.code,
      ];
      expect(_codes(layout.outer), chromatic);
      expect(layout.sectors, isEmpty);
    });

    for (final model in WheelModel.values) {
      test('warm/cool (${model.name}): warm half then cool half, two tinted '
          'sectors', () {
        final layout = WheelLayout.build(
          palette: box80,
          grouping: WheelGrouping.warmCool,
          model: model,
        );
        final temps = [for (final s in layout.outer) s.family.temperature];
        final firstCool = temps.indexOf(Temperature.cool);
        expect(firstCool, greaterThan(0));
        expect(temps.sublist(0, firstCool), everyElement(Temperature.warm));
        expect(temps.sublist(firstCool), everyElement(Temperature.cool));
        expect(
          [for (final s in layout.sectors) s.temperature],
          [Temperature.warm, Temperature.cool],
        );
        // Reds stay together at the start of the warm half.
        final families = [for (final s in layout.outer) s.family];
        final reds = [
          for (final (i, f) in families.indexed)
            if (f == HueFamily.red) i,
        ];
        expect(reds.first, 0);
        expect(reds.last - reds.first + 1, reds.length);
      });
    }

    test('by box: the box at full strength, the rest dimmed', () {
      final box12 = supracolorSystem.sets
          .firstWhere((s) => s.id == 'box-12')
          .codes
          .toSet();
      final layout = WheelLayout.build(
        palette: box80,
        grouping: WheelGrouping.byBox,
        boxCodes: box12,
      );
      for (final s in [...layout.outer, ...layout.neutrals]) {
        expect(s.dimmed, !box12.contains(s.item.code), reason: s.item.code);
      }
      expect(layout.outer.where((s) => !s.dimmed), isNotEmpty);
    });

    test('owned/missing: owned first, then missing dimmed', () {
      final owned = {for (final i in box80) i.code};
      final missing = [
        for (final i in supracolorSystem.items)
          if (!owned.contains(i.code)) i,
      ];
      final layout = WheelLayout.build(
        palette: box80,
        missing: missing,
        grouping: WheelGrouping.ownedMissing,
        systemOrder: [for (final i in supracolorSystem.items) i.code],
      );
      final flags = [for (final s in layout.outer) s.missing];
      final firstMissing = flags.indexOf(true);
      expect(firstMissing, greaterThan(0));
      expect(flags.sublist(0, firstMissing), everyElement(isFalse));
      expect(flags.sublist(firstMissing), everyElement(isTrue));
      for (final s in layout.outer) {
        expect(s.dimmed, s.missing);
      }
      expect(
        layout.outer.length + layout.neutrals.length,
        supracolorSystem.items.length,
      );
    });

    test('show-all in pen order follows the system order', () {
      final owned = {for (final i in box80) i.code};
      final missing = [
        for (final i in supracolorSystem.items)
          if (!owned.contains(i.code)) i,
      ];
      final layout = WheelLayout.build(
        palette: box80,
        missing: missing,
        grouping: WheelGrouping.penOrder,
        systemOrder: [for (final i in supracolorSystem.items) i.code],
      );
      final expected = [
        for (final i in supracolorSystem.items)
          if (!classify(i, WheelModel.ryb).isNeutral) i.code,
      ];
      expect(_codes(layout.outer), expected);
    });
  });

  group('degenerate palettes', () {
    test('empty palette: nothing laid out, no selection', () {
      final layout = WheelLayout.build(palette: const []);
      expect(layout.outer, isEmpty);
      expect(layout.neutrals, isEmpty);
      expect(layout.sectors, isEmpty);
      expect(layout.step, 0);
      expect(layout.selectedIndex(0), isNull);
      expect(layout.selectedSlot(123), isNull);
    });

    test('only neutrals: outer ring empty', () {
      final layout = WheelLayout.build(
        palette: [
          item('w', '#FFFFFF'),
          item('k', '#000000'),
          item('b', '#664A3F'),
        ],
      );
      expect(layout.outer, isEmpty);
      expect(_codes(layout.neutrals), ['k', 'b', 'w']);
      expect(layout.selectedIndex(0), isNull);
    });

    test('a single pencil is always selected', () {
      final layout = WheelLayout.build(palette: [item('r', '#FF0000')]);
      for (final r in <double>[0, 90, 179, -179, 400]) {
        expect(layout.selectedIndex(r), 0);
      }
    });
  });
}
