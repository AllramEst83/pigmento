import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/core/color/color_item_color.dart';
import 'package:pigmento/core/harmony/harmony_engine.dart';
import 'package:pigmento/core/matching/match_thresholds.dart';
import 'package:pigmento/core/matching/matcher.dart' as m;
import 'package:pigmento/data/settings/settings_repository.dart';
import 'package:pigmento/features/pencils/collection_providers.dart';
import 'package:pigmento/core/wheel/hue_family.dart';
import 'package:pigmento/core/wheel/wheel_layout.dart';
import 'package:pigmento/features/wheel/harmony_overlay_painter.dart';
import 'package:pigmento/features/wheel/wheel_controller.dart';
import 'package:pigmento/features/wheel/wheel_geometry.dart';
import 'package:pigmento/features/wheel/wheel_screen.dart';

import '../helpers/collection_harness.dart';
import '../helpers/wheel_harness.dart';

const _square = ValueKey('wheel-square');

WheelLayout _layout(ProviderContainer c) => c.read(wheelLayoutProvider).value!;

Future<void> _rotateTo(WidgetTester tester, ProviderContainer c, int i) async {
  c.read(wheelRotationProvider.notifier).set(_layout(c).rotationFor(i));
  await tester.pump();
}

Future<void> _choose(
  WidgetTester tester,
  ProviderContainer c,
  HarmonyType? type,
) async {
  c.read(wheelHarmonyTypeProvider.notifier).set(type);
  await tester.pump();
}

OverlayPlan _plan(WidgetTester tester) => overlayPainter(tester)!.lastPlan!;

WheelGeometry _geometry(WidgetTester tester, ProviderContainer c) =>
    WheelGeometry(_layout(c), tester.getSize(find.byKey(_square)));

void main() {
  testWidgets('None is the default and draws nothing', (tester) async {
    final c = await pumpWheel(tester, memoryDatabase());
    expect(c.read(wheelHarmonyTypeProvider), isNull);
    expect(c.read(wheelHarmonyProvider), isNull);
    expect(overlayPainter(tester), isNull);
    expect(find.byKey(const ValueKey('low-chroma-warning')), findsNothing);
    final none = tester.widget<ChoiceChip>(
      find.byKey(const ValueKey('harmony-none')),
    );
    expect(none.selected, isTrue);
  });

  testWidgets('the chip row picks the harmony', (tester) async {
    final c = await pumpWheel(tester, memoryDatabase());
    for (final label in [
      'None',
      'Complementary',
      'Analogous',
      'Split',
      'Triadic',
      'Tetradic',
      'Square',
      'Mono',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.ensureVisible(find.text('Triadic'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Triadic'));
    await tester.pumpAndSettle();
    expect(c.read(wheelHarmonyTypeProvider), HarmonyType.triadic);
    expect(overlayPainter(tester), isNotNull);
    await tester.ensureVisible(find.text('None'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('None'));
    await tester.pumpAndSettle();
    expect(overlayPainter(tester), isNull);
  });

  testWidgets('Complementary: spokes to the base and the complement, ringed', (
    tester,
  ) async {
    final c = await pumpWheel(tester, memoryDatabase());
    await _rotateTo(tester, c, 7);
    await _choose(tester, c, HarmonyType.complementary);
    final result = c.read(wheelHarmonyProvider)!;
    final base = _layout(c).outer[7].item;
    expect(result.base.h, closeTo(base.okLab.toOkLch().h, 1e-9));

    final plan = _plan(tester);
    final g = _geometry(tester, c);
    expect(plan.shape, OverlayShape.spokes);
    expect(plan.centre, g.centre);
    expect(
      [for (final p in plan.points) p.code],
      [base.code, result.slots.single.candidate!.item.code],
    );
    expect(plan.points.first.isBase, isTrue);
    expect(plan.points.first.centre, g.outerDot(7).centre);
    expect(
      plan.points.last.centre,
      g.dotOf(result.slots.single.candidate!.item.code)!.centre,
    );
  });

  testWidgets('on the OKLCH model the partners match the engine', (
    tester,
  ) async {
    final c = await pumpWheel(tester, memoryDatabase());
    await c.read(settingsRepositoryProvider).setWheelModel(WheelModel.oklch);
    await tester.pumpAndSettle();
    await _rotateTo(tester, c, 7);
    await _choose(tester, c, HarmonyType.complementary);
    final result = c.read(wheelHarmonyProvider)!;
    expect(result.model, WheelModel.oklch);
    final base = c.read(wheelSelectionProvider)!.item;
    final direct = harmony(
      base.okLab.toOkLch(),
      HarmonyType.complementary,
      m.Matcher(c.read(activePaletteProvider).value!),
      model: WheelModel.oklch,
    );
    expect(
      [for (final p in _plan(tester).points.skip(1)) p.code],
      [for (final s in direct.slots) s.candidate!.item.code],
    );
  });

  testWidgets('the overlay and warning are visible to screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final c = await pumpWheel(tester, memoryDatabase());
    await _rotateTo(tester, c, 12);
    await _choose(tester, c, HarmonyType.triadic);
    final result = c.read(wheelHarmonyProvider)!;
    final base = c.read(wheelSelectionProvider)!.item;
    final label = harmonySemanticsLabel(result, base);
    expect(label, startsWith('Triadic harmony: ${base.code} ${base.name}'));
    for (final s in result.slots) {
      expect(label, contains(s.candidate!.item.code));
    }
    expect(find.bySemanticsLabel(label), findsOneWidget);

    final grey = _layout(c).neutrals
        .firstWhere((s) => s.family == HueFamily.grey);
    c.read(wheelNeutralSelectionProvider.notifier).select(grey);
    await tester.pump();
    final warning = tester.getSemantics(find.text(lowChromaWarningText));
    expect(warning.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
    handle.dispose();
  });

  testWidgets('Triadic, Tetradic and Square join the dots into a polygon', (
    tester,
  ) async {
    final c = await pumpWheel(tester, memoryDatabase());
    await _rotateTo(tester, c, 12);
    for (final (type, count) in [
      (HarmonyType.triadic, 3),
      (HarmonyType.tetradic, 4),
      (HarmonyType.square, 4),
    ]) {
      await _choose(tester, c, type);
      final plan = _plan(tester);
      expect(plan.shape, OverlayShape.polygon, reason: type.name);
      expect(plan.points, hasLength(count), reason: type.name);
      final result = c.read(wheelHarmonyProvider)!;
      expect(
        [for (final p in plan.points.skip(1)) p.code],
        [for (final s in result.slots) s.candidate!.item.code],
      );
    }
  });

  testWidgets('Mono rings the step pencils with no polygon', (tester) async {
    final c = await pumpWheel(tester, memoryDatabase());
    await _rotateTo(tester, c, 20);
    await _choose(tester, c, HarmonyType.monochromatic);
    final plan = _plan(tester);
    expect(plan.shape, OverlayShape.rings);
    expect(plan.points, hasLength(1 + defaultMonoSteps));
  });

  testWidgets('a slot with no close pencil is marked, with a dashed line', (
    tester,
  ) async {
    // A small box leaves gaps in the wheel.
    final c = await pumpWheel(tester, memoryDatabase(), setId: 'box-12');
    final layout = _layout(c);
    int? found;
    HarmonyType? foundType;
    search:
    for (final type in [
      HarmonyType.complementary,
      HarmonyType.splitComplementary,
      HarmonyType.triadic,
      HarmonyType.square,
    ]) {
      await _choose(tester, c, type);
      for (var i = 0; i < layout.outer.length; i++) {
        await _rotateTo(tester, c, i);
        final result = c.read(wheelHarmonyProvider)!;
        if (result.slots.any((s) => s.noClosePencil)) {
          found = i;
          foundType = type;
          break search;
        }
      }
    }
    expect(found, isNotNull, reason: 'the 12 box should have a gap');
    final result = c.read(wheelHarmonyProvider)!;
    final far = result.slots.firstWhere((s) => s.noClosePencil);
    expect(far.candidate!.deltaE, greaterThan(noClosePencilAbove));
    await tester.pump();
    final plan = _plan(tester);
    final marked = plan.points.where((p) => p.noClosePencil).toList();
    expect(marked, isNotEmpty, reason: foundType!.name);
    expect(marked.first.code, far.candidate!.item.code);
  });

  testWidgets('a low-chroma base shows the warning line', (tester) async {
    final c = await pumpWheel(tester, memoryDatabase());
    final layout = _layout(c);
    final grey = layout.neutrals.firstWhere((s) => s.family == HueFamily.grey);
    await _choose(tester, c, HarmonyType.complementary);
    expect(find.byKey(const ValueKey('low-chroma-warning')), findsNothing);
    c.read(wheelNeutralSelectionProvider.notifier).select(grey);
    await tester.pump();
    expect(c.read(wheelHarmonyProvider)!.lowChromaWarning, isTrue);
    expect(find.text(lowChromaWarningText), findsOneWidget);
    // The base is the neutral, drawn at its dot.
    final plan = _plan(tester);
    expect(plan.points.first.code, grey.item.code);
    expect(
      plan.points.first.centre,
      _geometry(tester, c).dotOf(grey.item.code)!.centre,
    );

    await _choose(tester, c, null);
    expect(find.byKey(const ValueKey('low-chroma-warning')), findsNothing);
  });

  testWidgets('the overlay and wheel picture are not repainted while the '
      'wheel turns', (tester) async {
    final c = await pumpWheel(tester, memoryDatabase());
    await _choose(tester, c, HarmonyType.triadic);
    await tester.pumpAndSettle();
    final overlay = overlayPainter(tester)!;
    final wheel = wheelPainter(tester);
    final overlayPaints = overlay.paintCount;
    final wheelPaints = wheel.paintCount;
    final records = wheel.recordCount;
    final result = c.read(wheelHarmonyProvider);

    // Drag across several slots.
    final centre = tester.getCenter(find.byKey(_square));
    final g = await tester.startGesture(WheelGeometry.pointAt(centre, 30, 80));
    await tester.pump(const Duration(milliseconds: 16));
    for (var i = 0; i <= 20; i++) {
      await g.moveTo(WheelGeometry.pointAt(centre, 30 + i * 2.0, 170));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(c.read(wheelSelectionProvider), isNot(_layout(c).outer.first));
    expect(identical(c.read(wheelHarmonyProvider), result), isTrue);
    expect(identical(overlayPainter(tester), overlay), isTrue);
    expect(overlay.paintCount, overlayPaints);
    expect(wheel.paintCount, wheelPaints);

    // And through a fling.
    await g.up();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(overlay.paintCount, overlayPaints);
    await tester.pumpAndSettle();
    expect(wheel.recordCount, records);

    // Once settled, the harmony follows the new selection.
    final settled = c.read(wheelHarmonyProvider)!;
    expect(identical(settled, result), isFalse);
    expect(
      _plan(tester).points.first.code,
      c.read(wheelSelectionProvider)!.item.code,
    );
  });
}
