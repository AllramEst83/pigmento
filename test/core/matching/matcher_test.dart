import 'package:flutter_test/flutter_test.dart' hide Matcher;
import 'package:pigmento/core/color/ciede2000.dart';
import 'package:pigmento/core/color/cielab.dart';
import 'package:pigmento/core/color/color_item_color.dart';
import 'package:pigmento/core/matching/match_thresholds.dart';
import 'package:pigmento/core/matching/matcher.dart';

import '../../helpers/palettes.dart';

void main() {
  final palette = supracolor80();

  group('gradeFor', () {
    test('bounds: 5.0 / 5.01 / 10.0 / 10.01', () {
      expect(gradeFor(0), MatchGrade.great);
      expect(gradeFor(5.0), MatchGrade.great);
      expect(gradeFor(5.01), MatchGrade.close);
      expect(gradeFor(10.0), MatchGrade.close);
      expect(gradeFor(10.01), MatchGrade.far);
      expect(gradeFor(40), MatchGrade.far);
    });

    test('follows the named constants', () {
      expect(gradeFor(greatMax), MatchGrade.great);
      expect(gradeFor(closeMax), MatchGrade.close);
      expect(greatMax, lessThan(closeMax));
      expect(closeMax, lessThan(noClosePencilAbove));
    });
  });

  group('Matcher', () {
    test('exact pencil: every owned pencil matches itself, ΔE 0, Great', () {
      final matcher = Matcher(palette);
      for (final p in palette) {
        final best = matcher.match(Lab.fromHex(p.hex)).best!;
        expect(best.item.hex, p.hex, reason: p.code);
        expect(best.deltaE, closeTo(0, 1e-9), reason: p.code);
        expect(best.grade, MatchGrade.great, reason: p.code);
      }
    });

    test('top 3 ordered by ΔE ascending, best graded', () {
      final matcher = Matcher(palette);
      for (final hex in ['#FF0000', '#123456', '#808080', '#A0F0C0']) {
        final result = matcher.match(Lab.fromHex(hex));
        expect(result.candidates, hasLength(3));
        final ds = [for (final c in result.candidates) c.deltaE];
        expect(ds, orderedEquals([...ds]..sort()));
        expect(result.best, same(result.candidates.first));
        expect(result.grade, gradeFor(ds.first));
        // The best really is the global minimum.
        final minDelta = palette
            .map((p) => ciede2000(Lab.fromHex(hex), p.lab))
            .reduce((a, b) => a < b ? a : b);
        expect(ds.first, minDelta);
      }
    });

    test('rank covers the whole palette with owned pencils only', () {
      final matcher = Matcher(palette);
      final ranked = matcher.rank(Lab.fromHex('#336699'));
      expect(ranked, hasLength(palette.length));
      for (final c in ranked) {
        expect(palette.any((p) => identical(p, c.item)), isTrue);
      }
    });

    test('small palettes return as many candidates as pencils', () {
      final one = Matcher([item('A', '#FF0000')]);
      final two = Matcher([item('A', '#FF0000'), item('B', '#00FF00')]);
      expect(one.match(Lab.fromHex('#00FF00')).candidates, hasLength(1));
      final r = two.match(Lab.fromHex('#00FF00'));
      expect([for (final c in r.candidates) c.item.code], ['B', 'A']);
    });

    test('empty palette: no candidates, no grade, no exception', () {
      final r = Matcher(const []).match(Lab.fromHex('#FF0000'));
      expect(r.candidates, isEmpty);
      expect(r.best, isNull);
      expect(r.grade, isNull);
    });

    test('ties are broken by palette order', () {
      final a = item('A', '#3366CC');
      final b = item('B', '#3366CC');
      final target = Lab.fromHex('#3366CC');
      expect(Matcher([a, b]).match(target).best!.item.code, 'A');
      expect(Matcher([b, a]).match(target).best!.item.code, 'B');
    });

    test('deterministic across runs', () {
      final target = Lab.fromHex('#7A5BC4');
      List<String> codes() => [
        for (final c in Matcher(palette).match(target, count: 10).candidates)
          c.item.code,
      ];
      expect(codes(), codes());
    });

    test('uses the cached item Lab, unclipped target', () {
      final p = palette.first;
      expect(identical(p.lab, p.lab), isTrue);
      // An out-of-gamut target is compared as-is, not clamped to sRGB.
      const target = Lab(30, -100, -100);
      final best = Matcher(palette).match(target).best!;
      expect(best.deltaE, ciede2000(target, best.item.lab));
      final clamped = Lab.fromHex(target.toHex());
      expect(
        (best.deltaE - ciede2000(clamped, best.item.lab)).abs(),
        greaterThan(5),
      );
    });

    test('count below 1 throws', () {
      expect(
        () => Matcher(palette).match(Lab.fromHex('#000000'), count: 0),
        throwsArgumentError,
      );
    });
  });
}
