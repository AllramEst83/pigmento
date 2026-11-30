import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/core/color/color_item_color.dart';
import 'package:pigmento/core/harmony/harmony_engine.dart' show WheelModel;
import 'package:pigmento/core/wheel/wheel_layout.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/settings/settings_repository.dart';
import 'package:pigmento/features/pencils/collection_providers.dart';
import 'package:pigmento/features/settings/settings_screen.dart';
import 'package:pigmento/features/wheel/wheel_centre.dart';
import 'package:pigmento/features/wheel/wheel_controller.dart';
import 'package:pigmento/features/wheel/wheel_screen.dart';

import '../helpers/collection_harness.dart';
import '../helpers/wheel_harness.dart';

WheelLayout _layout(ProviderContainer c) => c.read(wheelLayoutProvider).value!;

String? _selectedCode(ProviderContainer c) =>
    c.read(wheelSelectionProvider)?.item.code;

Future<void> _rotateTo(
  WidgetTester tester,
  ProviderContainer c,
  int index,
) async {
  c.read(wheelRotationProvider.notifier).set(_layout(c).rotationFor(index));
  await tester.pump();
}

/// Scrolls a chip into view and taps it.
Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
}

void main() {
  testWidgets('opens on the 80 box with slot 0 selected in the centre', (
    tester,
  ) async {
    final c = await pumpWheel(tester, memoryDatabase());
    final layout = _layout(c);
    expect(layout.outer.length + layout.neutrals.length, 80);
    final first = layout.outer.first.item;
    expect(_selectedCode(c), first.code);
    expect(find.text(first.code), findsOneWidget);
    expect(find.text(first.name), findsOneWidget);
    expect(find.text(first.hex), findsOneWidget);
    expect(find.text('L* ${first.lab.l.round()}'), findsOneWidget);
  });

  testWidgets('rotation changes the centre without rebuilding the wheel', (
    tester,
  ) async {
    final c = await pumpWheel(tester, memoryDatabase());
    final layout = _layout(c);
    final painter = wheelPainter(tester);
    final paints = painter.paintCount;
    final records = painter.recordCount;
    expect(records, 1);

    for (final i in [5, 17, layout.outer.length - 1]) {
      await _rotateTo(tester, c, i);
      final item = layout.outer[i].item;
      expect(find.text(item.code), findsOneWidget);
      expect(find.text(item.name), findsOneWidget);
    }
    // Between stops: the nearest slot is selected.
    c
        .read(wheelRotationProvider.notifier)
        .set(layout.rotationFor(3) - layout.step * 0.4);
    await tester.pump();
    expect(_selectedCode(c), layout.outer[3].item.code);

    expect(identical(_layout(c), layout), isTrue);
    expect(identical(wheelPainter(tester), painter), isTrue);
    expect(painter.paintCount, paints);
    expect(painter.recordCount, records);
  });

  testWidgets('the centre has a semantics label with code, name and L*', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final c = await pumpWheel(tester, memoryDatabase());
    await _rotateTo(tester, c, 9);
    final item = _layout(c).outer[9].item;
    expect(
      find.bySemanticsLabel(wheelCentreSemanticsLabel(item)),
      findsOneWidget,
    );
    final label = wheelCentreSemanticsLabel(item);
    expect(label, contains(item.code));
    expect(label, contains(item.name));
    expect(label, contains('L* ${item.lab.l.round()}'));
    handle.dispose();
  });

  testWidgets('the wheel is square and fills the shortest side', (
    tester,
  ) async {
    for (final (w, h) in [(400.0, 800.0), (1000.0, 800.0)]) {
      await pumpWheel(tester, memoryDatabase(), width: w, height: h);
      final square = tester.getSize(find.byKey(const ValueKey('wheel-square')));
      // The wheel's own pane (the nearest LayoutBuilder): side panels on
      // wider windows take the rest.
      final pane = find
          .ancestor(
            of: find.byKey(const ValueKey('wheel-square')),
            matching: find.byType(LayoutBuilder),
          )
          .first;
      final area = tester.getSize(pane);
      expect(square.width, square.height);
      expect(square.width, area.shortestSide);
      final centre = tester.getCenter(
        find.byKey(const ValueKey('wheel-square')),
      );
      expect(centre.dx, closeTo(tester.getCenter(pane).dx, 0.01));
    }
  });

  testWidgets('grouping chips re-lay out the wheel', (tester) async {
    final c = await pumpWheel(tester, memoryDatabase());
    final hueLayout = _layout(c);
    final painter = wheelPainter(tester);

    await _tapText(tester, 'Pen order');
    await tester.pumpAndSettle();
    expect(c.read(effectiveWheelGroupingProvider), WheelGrouping.penOrder);
    expect(identical(_layout(c), hueLayout), isFalse);
    expect(identical(wheelPainter(tester), painter), isFalse);
    expect(wheelPainter(tester).recordCount, 1);

    await _tapText(tester, 'Warm/cool');
    await tester.pumpAndSettle();
    expect(_layout(c).sectors, hasLength(2));

    // By box shows the system's boxes, defaulting to the owned one.
    expect(find.text('Box of 12'), findsNothing);
    await _tapText(tester, 'By box');
    await tester.pumpAndSettle();
    for (final label in ['Box of 12', 'Box of 40', 'Box of 80']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(_layout(c).outer.where((s) => s.dimmed), isEmpty);
    await _tapText(tester, 'Box of 12');
    await tester.pumpAndSettle();
    final lit =
        _layout(c).outer.where((s) => !s.dimmed).length +
        _layout(c).neutrals.where((s) => !s.dimmed).length;
    expect(lit, 12);

    await _tapText(tester, 'Value rings');
    await tester.pumpAndSettle();
    expect(c.read(wheelRingModeProvider), RingMode.value);
  });

  testWidgets('show-all adds missing pencils and the owned/missing chip', (
    tester,
  ) async {
    final c = await pumpWheel(tester, memoryDatabase(), setId: 'box-40');
    expect(find.text('Owned/missing'), findsNothing);
    expect(_layout(c).outer.where((s) => s.missing), isEmpty);

    c.read(showAllProvider.notifier).set(true);
    await tester.pumpAndSettle();
    final system = c.read(activeSystemProvider).value!;
    final all = _layout(c);
    expect(all.outer.length + all.neutrals.length, system.items.length);
    expect(all.outer.where((s) => s.missing), isNotEmpty);
    expect(all.outer.where((s) => s.missing).every((s) => s.dimmed), isTrue);

    await _tapText(tester, 'Owned/missing');
    await tester.pumpAndSettle();
    final flags = [for (final s in _layout(c).outer) s.missing];
    expect(flags.indexOf(true), flags.where((m) => !m).length);

    // Turning show-all off hides the chip and falls back to hue family.
    c.read(showAllProvider.notifier).set(false);
    await tester.pumpAndSettle();
    expect(find.text('Owned/missing'), findsNothing);
    expect(c.read(effectiveWheelGroupingProvider), WheelGrouping.hueFamily);
    expect(_layout(c).outer.where((s) => s.missing), isEmpty);
  });

  testWidgets('a palette change keeps the selection on the same pencil', (
    tester,
  ) async {
    final c = await pumpWheel(tester, memoryDatabase());
    final repo = c.read(collectionRepositoryProvider);
    await _rotateTo(tester, c, 20);
    final selected = _selectedCode(c)!;
    final before = _layout(c);

    // Remove another pencil before the selection, so its index shifts.
    final other = before.outer[3].item.code;
    await repo.setOwned(other, false);
    await tester.pumpAndSettle();
    expect(_layout(c).indexOfCode(other), isNull);
    expect(_selectedCode(c), selected);
    expect(find.text(selected), findsOneWidget);

    // Adding it back also keeps the selection.
    await repo.setOwned(other, true);
    await tester.pumpAndSettle();
    expect(_selectedCode(c), selected);

    // Removing the selected pencil moves to the nearest slot.
    final rotation = c.read(wheelRotationProvider);
    await repo.setOwned(selected, false);
    await tester.pumpAndSettle();
    final after = _layout(c);
    expect(after.indexOfCode(selected), isNull);
    final now = _selectedCode(c);
    expect(now, isNotNull);
    expect(now, after.outer[after.selectedIndex(rotation)!].item.code);
    // The wheel is turned exactly onto the new selection.
    expect(
      c.read(wheelRotationProvider),
      after.rotationFor(after.indexOfCode(now!)!),
    );
  });

  testWidgets('changing the wheel model in settings re-lays out the wheel', (
    tester,
  ) async {
    final c = await pumpWheel(tester, memoryDatabase());
    final ryb = _layout(c);
    await c.read(settingsRepositoryProvider).setWheelModel(WheelModel.oklch);
    await tester.pumpAndSettle();
    final ok = _layout(c);
    expect(identical(ok, ryb), isFalse);
    final okHues = [for (final s in ok.outer) s.item.okLab.toOkLch().h];
    expect(okHues, orderedEquals([...okHues]..sort()));
  });

  testWidgets('an empty palette shows the hint, no exception', (tester) async {
    final db = memoryDatabase();
    // The synthetic system's tin, minus every colourful pencil.
    final systems = testSystems();
    await tester.runAsync(() async {
      final repo = CollectionRepository(db, systems);
      await repo.setBase(syntheticId, 'tin-15');
      for (var i = 5; i <= 15; i++) {
        await repo.setOwned('S-${i.toString().padLeft(2, '0')}', false);
      }
    });
    setTestView(tester, 400, height: 800);
    addTearDown(() => tearDownApp(tester, db));
    await tester.pumpWidget(
      ProviderScope(
        overrides: collectionOverrides(db, testSystems()),
        child: const MaterialApp(home: Scaffold(body: WheelScreen())),
      ),
    );
    await tester.pumpAndSettle();
    final c = ProviderScope.containerOf(
      tester.element(find.byType(WheelScreen)),
    );
    expect(_layout(c).outer, isEmpty);
    expect(_layout(c).neutrals, hasLength(4));
    expect(find.text(wheelEmptyHint), findsOneWidget);
    expect(c.read(wheelSelectionProvider), isNull);
    expect(tester.takeException(), isNull);

    // Removing the rest leaves an empty palette.
    final repo = c.read(collectionRepositoryProvider);
    for (var i = 1; i <= 4; i++) {
      await repo.setOwned('S-0$i', false);
    }
    await tester.pumpAndSettle();
    expect(c.read(activePaletteProvider).value, isEmpty);
    expect(_layout(c).neutrals, isEmpty);
    expect(find.text(wheelEmptyHint), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chips are at least 48 dp tall', (tester) async {
    await pumpWheel(tester, memoryDatabase());
    for (final label in ['Hue family', 'Pen order', 'Hue rings']) {
      final box = find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate(
          (w) => w is ChoiceChip || w is SegmentedButton,
        ),
      );
      expect(tester.getSize(box.first).height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('Settings: the wheel model row persists the choice', (
    tester,
  ) async {
    final db = memoryDatabase();
    setTestView(tester, 400, height: 800);
    addTearDown(() => tearDownApp(tester, db));
    await tester.pumpWidget(
      ProviderScope(
        overrides: collectionOverrides(db, testSystems()),
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Painter's RYB"), findsOneWidget);

    await tester.tap(find.text('Wheel model'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perceptual OKLCH'));
    await tester.pumpAndSettle();

    expect(find.text('Perceptual OKLCH'), findsOneWidget);
    final c = ProviderScope.containerOf(
      tester.element(find.byType(SettingsScreen)),
    );
    expect(c.read(wheelModelProvider).value, WheelModel.oklch);
  });

  testWidgets('selectPencil rotates to an outer pencil or selects a neutral', (
    tester,
  ) async {
    final c = await pumpWheel(tester, memoryDatabase());
    final layout = _layout(c);
    final notifier = c.read(wheelRotationProvider.notifier);

    final outer = layout.outer[11].item.code;
    expect(notifier.selectPencil(outer), isTrue);
    await tester.pump();
    expect(_selectedCode(c), outer);
    expect(c.read(wheelRotationProvider), layout.rotationFor(11));

    final neutral = layout.neutrals.first.item.code;
    expect(notifier.selectPencil(neutral), isTrue);
    await tester.pump();
    expect(_selectedCode(c), neutral);

    // Back to an outer pencil clears the neutral selection.
    expect(notifier.selectPencil(outer), isTrue);
    await tester.pump();
    expect(_selectedCode(c), outer);
    expect(notifier.selectPencil('no-such-code'), isFalse);
  });
}
