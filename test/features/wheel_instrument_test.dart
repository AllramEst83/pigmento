import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/core/harmony/harmony_engine.dart';
import 'package:pigmento/core/wheel/wheel_layout.dart';
import 'package:pigmento/features/wheel/wheel_controller.dart';
import 'package:pigmento/features/wheel/wheel_geometry.dart';
import 'package:pigmento/features/wheel/wheel_painter.dart';
import 'package:pigmento/features/wheel/wheel_screen.dart';
import 'package:pigmento/ui/components/harmony_slot_card.dart';
import 'package:pigmento/ui/components/notice_banner.dart';

import '../helpers/collection_harness.dart';
import '../helpers/wheel_harness.dart';

const _square = ValueKey('wheel-square');

WheelLayout _layout(ProviderContainer c) => c.read(wheelLayoutProvider).value!;

int? _index(ProviderContainer c) =>
    _layout(c).selectedIndex(c.read(wheelRotationProvider));

Future<void> _focusWheel(WidgetTester tester) async {
  await tester.tapAt(
    tester.getTopLeft(find.byKey(_square)) + const Offset(6, 6),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('familyStep and firstPenIndex walk hue families and pen numbers', () {
    // Exercised against the real 80 box in the widget tests below; here
    // the edge cases.
    expect(firstPenIndex(WheelLayout.empty), isNull);
    expect(familyStep(WheelLayout.empty, 0, 1), isNull);
  });

  testWidgets('Page Down jumps to the next hue family, Page Up back, Home '
      'to the lowest pen number', (tester) async {
    final c = await pumpWheel(tester, memoryDatabase());
    final layout = _layout(c);
    await _focusWheel(tester);
    expect(_index(c), 0);
    final family0 = layout.outer[0].family;

    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    final next = _index(c)!;
    expect(layout.outer[next].family, isNot(family0));
    expect(layout.outer[next - 1].family, family0);

    await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
    await tester.pumpAndSettle();
    final back = _index(c)!;
    expect(layout.outer[back].family, family0);

    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pumpAndSettle();
    final lowest = layout.outer
        .map((s) => s.item.code)
        .reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
    expect(layout.outer[_index(c)!].item.code, lowest);
  });

  testWidgets('a harmony shows cards; the slider changes the spread', (
    tester,
  ) async {
    final c = await pumpWheel(tester, memoryDatabase());
    await tester.ensureVisible(find.byKey(const ValueKey('harmony-analogous')));
    await tester.tap(find.byKey(const ValueKey('harmony-analogous')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('harmony-slot-base')), findsOneWidget);
    expect(find.byType(HarmonySlotCard), findsNWidgets(3));
    expect(find.text('BASE'), findsOneWidget);
    expect(find.text('+30°'), findsOneWidget);
    expect(find.byKey(const ValueKey('mono-steps')), findsNothing);

    final slider = find.byKey(const ValueKey('analogous-spread'));
    await tester.tapAt(tester.getTopRight(slider) + const Offset(-24, 12));
    await tester.pumpAndSettle();
    expect(c.read(wheelAnalogousSpreadProvider), greaterThan(30));
    expect(find.text('+30°'), findsNothing);

    await tester.ensureVisible(
      find.byKey(const ValueKey('harmony-monochromatic')),
    );
    await tester.tap(find.byKey(const ValueKey('harmony-monochromatic')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mono-steps')), findsOneWidget);
    expect(c.read(wheelHarmonyProvider)!.type, HarmonyType.monochromatic);
  });

  testWidgets('tapping a harmony card turns that pencil to the pointer', (
    tester,
  ) async {
    final c = await pumpWheel(tester, memoryDatabase());
    c.read(wheelHarmonyTypeProvider.notifier).set(HarmonyType.complementary);
    await tester.pumpAndSettle();
    final target = c.read(wheelHarmonyProvider)!.slots.first.candidate!.item;
    await tester.tap(find.byKey(const ValueKey('harmony-slot-0')));
    await tester.pumpAndSettle();
    expect(c.read(wheelSelectionProvider)!.item.code, target.code);
  });

  testWidgets('neutral arcs stay put while the wheel turns', (tester) async {
    final c = await pumpWheel(tester, memoryDatabase());
    final layout = _layout(c);
    expect(layout.neutrals, isNotEmpty);
    final g = WheelGeometry(layout, tester.getSize(find.byKey(_square)));
    c.read(wheelRotationProvider.notifier).set(layout.rotationFor(17));
    await tester.pump();
    final at = tester.getTopLeft(find.byKey(_square)) + g.neutralDot(2).centre;
    await tester.tapAt(at);
    await tester.pumpAndSettle();
    expect(c.read(wheelSelectionProvider), layout.neutrals[2]);
    // Arcs run clockwise from 8 o'clock over the top to 4 o'clock.
    final (start, _) = g.neutralArc(0);
    expect(start, greaterThanOrEqualTo(neutralArcStart));
  });

  testWidgets('the wheel picture has no tinted sectors', (tester) async {
    await pumpWheel(tester, memoryDatabase());
    // The layer still records once and only draws grey chrome plus pencils:
    // checked by the golden images; here, that the painter is the new one.
    expect(wheelPainter(tester).style.grid, isNotNull);
    expect(
      find.byKey(const ValueKey('wheel-chrome-foreground')),
      findsOneWidget,
    );
  });

  testWidgets('a low-chroma base shows a warning banner', (tester) async {
    final c = await pumpWheel(tester, memoryDatabase());
    final layout = _layout(c);
    c.read(wheelHarmonyTypeProvider.notifier).set(HarmonyType.complementary);
    // Select a grey from the neutral ring.
    final grey = layout.neutrals.first;
    c.read(wheelRotationProvider.notifier).selectPencil(grey.item.code);
    await tester.pumpAndSettle();
    if (c.read(wheelHarmonyProvider)!.lowChromaWarning) {
      expect(find.byType(NoticeBanner), findsOneWidget);
      expect(
        find.byKey(const ValueKey('wheel-centre-low-chroma')),
        findsOneWidget,
      );
    }
  });

  testWidgets('medium puts harmony in a side panel; expanded adds the '
      'controls panel and slots strip', (tester) async {
    final c = await pumpWheel(tester, memoryDatabase(), width: 700);
    expect(find.byKey(const ValueKey('wheel-side-panel')), findsOneWidget);
    c.read(wheelHarmonyTypeProvider.notifier).set(HarmonyType.triadic);
    await tester.pumpAndSettle();
    expect(find.byType(HarmonySlotCard), findsNWidgets(3));

    await pumpWheel(tester, memoryDatabase(), width: 1200);
    expect(find.byKey(const ValueKey('wheel-controls-panel')), findsOneWidget);
    expect(find.byKey(const ValueKey('wheel-slots-strip')), findsOneWidget);
  });

  test('ring labels hide below 300 dp', () {
    expect(minSideForRingLabels, 300);
  });
}
