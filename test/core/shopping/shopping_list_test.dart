import 'package:flutter_test/flutter_test.dart' hide Matcher;
import 'package:pigmento/core/color/ciede2000.dart';
import 'package:pigmento/core/color/cielab.dart';
import 'package:pigmento/core/model/active_palette.dart';
import 'package:pigmento/core/model/user_collection.dart';
import 'package:pigmento/core/shopping/shopping_list.dart';

import '../../helpers/palettes.dart';

ShoppingTarget _t(String hex) => ShoppingTarget.fromHex(hex);

double _de(String a, String b) => ciede2000(Lab.fromHex(a), Lab.fromHex(b));

List<String> _codes(List<Suggestion> list) => [
  for (final s in list) s.item.code,
];

void main() {
  final red = item('R', '#FF0000');
  final darkRed = item('DR', '#800000');
  final nearRed = item('NR', '#F00000');
  final blue = item('B', '#0000FF');
  final navy = item('N', '#000080');
  final green = item('G', '#00FF00');
  final catalogue = [darkRed, red, nearRed, navy, blue, green];

  group('improvesEnough', () {
    test('1.9 lower is not enough; exactly 2.0 lower is', () {
      expect(improvesEnough(5.0, 3.1), isFalse);
      expect(improvesEnough(5.0, 3.0), isTrue);
      expect(improvesEnough(5.0, 3.0 + 1e-12), isTrue);
      expect(improvesEnough(8.0, 2.0), isTrue);
      expect(improvesEnough(2.0, 2.0), isFalse);
    });

    test('no current match always qualifies', () {
      expect(improvesEnough(null, 40), isTrue);
    });

    test('follows minShoppingGain', () {
      expect(minShoppingGain, 2.0);
      expect(improvesEnough(10, 10 - minShoppingGain), isTrue);
    });
  });

  group('buildShoppingList', () {
    test('happy path: the closest unowned pencil per target, with ΔEs', () {
      final list = buildShoppingList(
        targets: [_t('#FF0000'), _t('#0000FF')],
        palette: [darkRed, navy],
        catalogue: catalogue,
      );
      expect(_codes(list)..sort(), ['B', 'R']);
      final r = list.firstWhere((s) => s.item.code == 'R');
      expect(r.improvements, hasLength(1));
      expect(r.best.target.hex, '#FF0000');
      expect(r.best.currentDeltaE, closeTo(_de('#FF0000', '#800000'), 1e-9));
      expect(r.best.newDeltaE, closeTo(0, 1e-9));
      expect(r.best.gain, closeTo(_de('#FF0000', '#800000'), 1e-9));
    });

    test('sorted by the largest gain, descending', () {
      final list = buildShoppingList(
        targets: [_t('#FF0000'), _t('#0000FF')],
        palette: [darkRed, navy],
        catalogue: catalogue,
      );
      expect(list.first.best.gain, greaterThanOrEqualTo(list.last.best.gain));
      final expected = _de('#FF0000', '#800000') > _de('#0000FF', '#000080')
          ? ['R', 'B']
          : ['B', 'R'];
      expect(_codes(list), expected);
    });

    test('one row per pencil; it lists every target it improves', () {
      final list = buildShoppingList(
        targets: [_t('#FF0000'), _t('#FE0000'), _t('#0000FF')],
        palette: [darkRed, navy],
        catalogue: catalogue,
      );
      final r = list.firstWhere((s) => s.item.code == 'R');
      expect(
        [for (final i in r.improvements) i.target.hex],
        ['#FF0000', '#FE0000'],
      );
      expect(_codes(list).where((c) => c == 'R'), hasLength(1));
      // Best is the exact match (largest gain).
      expect(r.best.target.hex, '#FF0000');
    });

    test('only the single best unowned pencil is attributed per target', () {
      final list = buildShoppingList(
        targets: [_t('#FF0000')],
        palette: [darkRed],
        catalogue: catalogue,
      );
      // nearRed also beats darkRed by far, but red is closer.
      expect(_codes(list), ['R']);
    });

    test('nothing better: owned match is the best there is', () {
      final list = buildShoppingList(
        targets: [_t('#FF0000'), _t('#0000FF')],
        palette: [red, blue],
        catalogue: catalogue,
      );
      expect(list, isEmpty);
    });

    test('small gain is not suggested', () {
      // Owned almostRed is already within 2.0 of red.
      final almostRed = item('AR', '#FD0000');
      expect(_de('#FF0000', '#FD0000'), lessThan(minShoppingGain));
      final list = buildShoppingList(
        targets: [_t('#FF0000')],
        palette: [almostRed],
        catalogue: [...catalogue, almostRed],
      );
      expect(list, isEmpty);
    });

    test('empty palette: the closest catalogue pencil per target', () {
      final list = buildShoppingList(
        targets: [_t('#FF0000'), _t('#000080'), _t('#00FF00')],
        palette: const [],
        catalogue: catalogue,
      );
      // All gains are infinite, so catalogue order decides.
      expect(_codes(list), ['R', 'N', 'G']);
      for (final s in list) {
        expect(s.best.currentDeltaE, isNull);
        expect(s.best.gain, double.infinity);
        expect(s.best.newDeltaE, closeTo(0, 1e-9));
      }
    });

    test('ties go to catalogue order', () {
      final a = item('A', '#123456');
      final b = item('B2', '#123456');
      final list = buildShoppingList(
        targets: [_t('#123456')],
        palette: const [],
        catalogue: [a, b],
      );
      expect(_codes(list), ['A']);
    });

    test('no targets: empty', () {
      expect(
        buildShoppingList(
          targets: const [],
          palette: [darkRed],
          catalogue: catalogue,
        ),
        isEmpty,
      );
    });

    test('whole catalogue owned: empty', () {
      expect(
        buildShoppingList(
          targets: [_t('#FF0000'), _t('#ABCDEF')],
          palette: catalogue,
          catalogue: catalogue,
        ),
        isEmpty,
      );
      final all = supracolorSystem.items;
      expect(
        buildShoppingList(
          targets: [for (final i in all.take(20)) _t(i.hex)],
          palette: all,
          catalogue: all,
        ),
        isEmpty,
      );
    });

    test('12 box against the Supracolor chart', () {
      final palette = activePalette(
        supracolorSystem,
        UserCollection(systemId: supracolorSystem.id, baseSetId: 'box-12'),
        const [],
      );
      final owned = {for (final p in palette) p.code};
      final unowned = [
        for (final i in supracolorSystem.items)
          if (!owned.contains(i.code)) i,
      ];
      final targets = [for (final i in unowned.take(30)) _t(i.hex)];
      final list = buildShoppingList(
        targets: targets,
        palette: palette,
        catalogue: supracolorSystem.items,
      );
      expect(list, isNotEmpty);
      for (final s in list) {
        expect(owned, isNot(contains(s.item.code)));
        for (final i in s.improvements) {
          expect(i.currentDeltaE! - i.newDeltaE, greaterThanOrEqualTo(2.0));
        }
      }
      for (var i = 1; i < list.length; i++) {
        expect(list[i - 1].best.gain, greaterThanOrEqualTo(list[i].best.gain));
      }
    });

    test('deterministic: same inputs give the same list and order', () {
      final palette = activePalette(
        supracolorSystem,
        UserCollection(systemId: supracolorSystem.id, baseSetId: 'box-12'),
        const [],
      );
      final targets = [
        for (final hex in ['#FF8800', '#224466', '#88AA22', '#CC3366']) _t(hex),
      ];
      List<(String, int, double)> run() => [
        for (final s in buildShoppingList(
          targets: targets,
          palette: palette,
          catalogue: supracolorSystem.items,
        ))
          (s.item.code, s.improvements.length, s.best.newDeltaE),
      ];
      expect(run(), run());
    });
  });

  group('targets', () {
    test('dedupeTargets: by hex, case-insensitive, first wins', () {
      final first = ShoppingTarget(hex: '#ff0000', lab: Lab.fromHex('#FF0000'));
      final list = dedupeTargets([
        first,
        _t('#FF0000'),
        _t('00ff00'),
        _t('#00FF00'),
      ]);
      expect(list, hasLength(2));
      expect(list.first, same(first));
      expect(list.last.hex, '#00FF00');
    });
  });
}
