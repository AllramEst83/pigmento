import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show Value;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/app/app.dart';
import 'package:pigmento/app/router.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/data/systems/color_system_repository.dart';
import 'package:pigmento/features/onboarding/onboarding_screen.dart';
import 'package:pigmento/features/pencils/collection_providers.dart';
import 'package:pigmento/features/pencils/pencil_tile.dart';
import 'package:pigmento/features/settings/settings_screen.dart';
import 'package:pigmento/features/walkthrough/walkthrough_screen.dart';
import 'package:pigmento/features/wheel/wheel_screen.dart';

import '../helpers/collection_harness.dart';

Future<void> _pumpApp(
  WidgetTester tester,
  AppDatabase db,
  ColorSystemRepository systems,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: collectionOverrides(db, systems),
      child: const PigmentoApp(),
    ),
  );
  addTearDown(() => tearDownApp(tester, db));
  await tester.pumpAndSettle();
}

Finder _navLabel(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is NavigationBar || w is NavigationRail),
  matching: find.text(label),
);

String _path(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).first)).state.uri.path;

List<String> _tileCodes(WidgetTester tester) => [
  for (final t in tester.widgetList<PencilTile>(find.byType(PencilTile)))
    t.item.code,
];

Future<void> _closeWalkthrough(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const ValueKey('walkthrough-done')),
    300,
    scrollable: find.descendant(
      of: find.byKey(const ValueKey('walkthrough-list')),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.tap(find.byKey(const ValueKey('walkthrough-done')));
  await tester.pumpAndSettle();
}

Future<void> _openMyPencils(WidgetTester tester) async {
  await tester.tap(_navLabel('My pencils'));
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase db;
  late ColorSystemRepository systems;

  setUp(() {
    db = memoryDatabase();
    systems = testSystems();
  });

  for (final width in [400.0, 1000.0]) {
    testWidgets('first launch → onboarding → 80 box → 80 tiles at $width dp', (
      tester,
    ) async {
      setTestView(tester, width);
      await _pumpApp(tester, db, systems);

      // Onboarding replaces the shell and cannot be skipped.
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byTooltip('Back'), findsNothing);

      await tester.tap(find.text('Supracolor Soft'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Calibration — coming later'), findsOneWidget);
      await tester.tap(find.text('Box of 80'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();

      // The first setup opens the walkthrough once; closing goes on to the
      // Wheel.
      expect(find.byType(WalkthroughScreen), findsOneWidget);
      await _closeWalkthrough(tester);
      expect(find.byType(WheelScreen), findsOneWidget);
      expect(_path(tester), AppRoutes.wheel);

      await _openMyPencils(tester);
      final system = await systems.loadSystem(supracolorId);
      final box80 = system.sets.firstWhere((s) => s.id == 'box-80').codes;
      final penOrder = [
        for (final i in system.items)
          if (box80.contains(i.code)) i.code,
      ];
      expect(_tileCodes(tester), penOrder);
      expect(find.byType(PencilTile), findsNWidgets(80));
      expect(find.text('80 of 120 owned'), findsOneWidget);
    });
  }

  testWidgets('a single bundled system is auto-selected', (tester) async {
    setTestView(tester, 400);
    systems = testSystems(synthetic: false);
    await _pumpApp(tester, db, systems);

    expect(find.text('Next'), findsNothing);
    expect(find.text('Box of 80'), findsOneWidget);
    await tester.tap(find.text('Box of 40'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();

    await _closeWalkthrough(tester);
    expect(find.byType(WheelScreen), findsOneWidget);
    await _openMyPencils(tester);
    expect(find.byType(PencilTile), findsNWidgets(40));
  });

  testWidgets('relaunch with a saved collection skips onboarding', (
    tester,
  ) async {
    setTestView(tester, 400);
    // Seed through its own system repository: futures cached in the
    // runAsync zone never resolve inside the fake-async test zone.
    final repo = CollectionRepository(db, testSystems());
    await tester.runAsync(() => repo.setBase(supracolorId, 'box-80'));
    await _pumpApp(tester, db, systems);

    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(WheelScreen), findsOneWidget);
    await _openMyPencils(tester);
    expect(find.byType(PencilTile), findsNWidgets(80));
  });

  testWidgets('stale system id returns to onboarding', (tester) async {
    setTestView(tester, 400);
    await tester.runAsync(
      () => db
          .into(db.appSettings)
          .insert(
            AppSettingsCompanion.insert(activeSystemId: const Value('gone')),
          ),
    );
    await _pumpApp(tester, db, systems);

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Nothing valid to pre-select, so Next stays disabled.
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Next'))
          .onPressed,
      isNull,
    );
  });

  testWidgets('stale box id returns to onboarding with the system kept', (
    tester,
  ) async {
    setTestView(tester, 400);
    await tester.runAsync(() async {
      await db
          .into(db.appSettings)
          .insert(
            AppSettingsCompanion.insert(
              activeSystemId: const Value(supracolorId),
              // Onboarded before: the walkthrough has opened already.
              walkthroughShown: const Value(true),
            ),
          );
      await db
          .into(db.collections)
          .insert(
            CollectionsCompanion.insert(
              systemId: supracolorId,
              baseSetId: const Value('box-999'),
            ),
          );
    });
    await _pumpApp(tester, db, systems);

    expect(find.byType(OnboardingScreen), findsOneWidget);
    // The system is pre-selected, so Next is enabled straight away.
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Box of 80'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Finish'))
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Box of 80'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    // Set up before, so the walkthrough does not open again.
    expect(find.byType(WalkthroughScreen), findsNothing);
    expect(find.byType(WheelScreen), findsOneWidget);
  });

  testWidgets('Settings: changing the box updates the palette at once', (
    tester,
  ) async {
    setTestView(tester, 400);
    // Seed through its own system repository: futures cached in the
    // runAsync zone never resolve inside the fake-async test zone.
    final repo = CollectionRepository(db, testSystems());
    await tester.runAsync(() => repo.setBase(supracolorId, 'box-80'));
    await _pumpApp(tester, db, systems);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(WheelScreen)),
    );
    expect(container.read(activePaletteProvider).value, hasLength(80));

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.tap(find.text('Box'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Box of 40 (40)'));
    await tester.pumpAndSettle();

    expect(container.read(activePaletteProvider).value, hasLength(40));
    expect(find.text('Box of 40'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await _openMyPencils(tester);
    expect(find.byType(PencilTile), findsNWidgets(40));
  });

  testWidgets('Settings: changing the system keeps the earlier collection', (
    tester,
  ) async {
    setTestView(tester, 400);
    // Seed through its own system repository: futures cached in the
    // runAsync zone never resolve inside the fake-async test zone.
    final repo = CollectionRepository(db, testSystems());
    await tester.runAsync(() => repo.setBase(supracolorId, 'box-80'));
    await _pumpApp(tester, db, systems);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Colour system'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Testworks Synthetic Test Range'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('(6)'));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsScreen)),
    );
    expect(container.read(activePaletteProvider).value, hasLength(6));
    final earlier = await tester.runAsync(() => repo.collection(supracolorId));
    expect(earlier!.baseSetId, 'box-80');
  });

  testWidgets('AppBar Back and system back return to the system step', (
    tester,
  ) async {
    setTestView(tester, 400);
    await _pumpApp(tester, db, systems);

    Future<void> toBoxStep() async {
      await tester.tap(find.text('Supracolor Soft'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Box of 80'), findsOneWidget);
    }

    await toBoxStep();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Box of 80'), findsNothing);

    await toBoxStep();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Box of 80'), findsNothing);
  });
}
