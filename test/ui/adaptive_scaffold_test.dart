import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/app/router.dart';
import 'package:pigmento/core/harmony/harmony_engine.dart' show HarmonyType;
import 'package:pigmento/core/model/swatch.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/data/swatches/swatch_repository.dart';
import 'package:pigmento/features/extract/extract_screen.dart';
import 'package:pigmento/features/pencils/pencils_screen.dart';
import 'package:pigmento/features/settings/settings_screen.dart';
import 'package:pigmento/features/swatches/swatch_detail_screen.dart';
import 'package:pigmento/features/swatches/swatches_screen.dart';
import 'package:pigmento/features/wheel/wheel_controller.dart';
import 'package:pigmento/features/wheel/wheel_screen.dart';
import 'package:pigmento/ui/theme.dart';
import 'package:pigmento/ui/tokens/glyphs.dart';
import 'package:pigmento/ui/themes/graphite_dark.dart';
import 'package:pigmento/ui/themes/graphite_light.dart';

import '../helpers/collection_harness.dart';

void _setWidth(WidgetTester tester, double width) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
}

Future<GoRouter> _pumpApp(
  WidgetTester tester,
  double width, {
  Future<void> Function(AppDatabase db, Directory dir)? seed,
}) async {
  _setWidth(tester, width);
  addTearDown(tester.view.reset);
  final router = createRouter();
  addTearDown(router.dispose);
  // My pencils and Settings read the collection, so give them one.
  final db = memoryDatabase();
  addTearDown(() => tearDownApp(tester, db));
  final dir = Directory.systemTemp.createTempSync('pigmento_shell_');
  addTearDown(() => dir.deleteSync(recursive: true));
  await tester.runAsync(() async {
    await CollectionRepository(
      db,
      testSystems(),
    ).setBase(supracolorId, 'box-12');
    await seed?.call(db, dir);
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...collectionOverrides(db, testSystems()),
        swatchDirectoryProvider.overrideWithValue(() async => dir),
      ],
      child: MaterialApp.router(
        theme: buildTheme(graphiteLight),
        darkTheme: buildTheme(graphiteDark),
        themeMode: ThemeMode.dark,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

String _path(GoRouter router) => router.state.uri.path;

Finder _navLabel(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is NavigationBar || w is NavigationRail),
  matching: find.text(label),
);

void main() {
  group('navigation type follows width', () {
    testWidgets('599 dp: bottom bar, no rail', (tester) async {
      await _pumpApp(tester, 599);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
    });

    testWidgets('600 dp: rail, not extended, no bar', (tester) async {
      await _pumpApp(tester, 600);
      expect(find.byType(NavigationBar), findsNothing);
      final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
      expect(rail.extended, isFalse);
    });

    testWidgets('839 dp: rail, not extended', (tester) async {
      await _pumpApp(tester, 839);
      expect(find.byType(NavigationBar), findsNothing);
      final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
      expect(rail.extended, isFalse);
    });

    testWidgets('840 dp: extended rail', (tester) async {
      await _pumpApp(tester, 840);
      expect(find.byType(NavigationBar), findsNothing);
      final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
      expect(rail.extended, isTrue);
    });
  });

  testWidgets('resizing 840 -> 500 keeps tab 3 selected', (tester) async {
    final router = await _pumpApp(tester, 840);
    await tester.tap(_navLabel('Swatches'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex,
      2,
    );

    _setWidth(tester, 500);
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsNothing);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );
    expect(find.byType(SwatchesScreen), findsOneWidget);
    expect(_path(router), AppRoutes.swatches);
  });

  for (final width in [599.0, 600.0, 840.0]) {
    testWidgets('tapping Swatches at $width dp goes to /swatches', (
      tester,
    ) async {
      final router = await _pumpApp(tester, width);
      expect(_path(router), AppRoutes.wheel);

      await tester.tap(_navLabel('Swatches'));
      await tester.pumpAndSettle();

      expect(_path(router), AppRoutes.swatches);
      expect(find.byType(SwatchesScreen), findsOneWidget);
    });
  }

  // Each nav label must lead to its own route, screen and app bar title, so a
  // reorder of appDestinations vs the shell branches is caught. Tabs are
  // visited in reverse so each tap is a real branch change.
  const tabs = <(String, String, Type)>[
    ('My pencils', AppRoutes.pencils, PencilsScreen),
    ('Swatches', AppRoutes.swatches, SwatchesScreen),
    ('Extract', AppRoutes.extract, ExtractScreen),
    ('Wheel', AppRoutes.wheel, WheelScreen),
  ];
  for (final width in [599.0, 600.0, 840.0]) {
    testWidgets('every tab at $width dp maps to its route, screen and title', (
      tester,
    ) async {
      final router = await _pumpApp(tester, width);
      for (final (label, path, screen) in tabs) {
        await tester.tap(_navLabel(label));
        await tester.pumpAndSettle();

        expect(_path(router), path, reason: label);
        expect(find.byType(screen), findsOneWidget, reason: label);
        expect(
          find.descendant(of: find.byType(AppBar), matching: find.text(label)),
          findsOneWidget,
          reason: label,
        );
      }
    });
  }

  for (final width in [599.0, 600.0, 840.0]) {
    testWidgets(
      'gear at $width dp opens Settings above the shell; back returns',
      (tester) async {
        final router = await _pumpApp(tester, width);
        await tester.tap(_navLabel('Swatches'));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();

        expect(_path(router), AppRoutes.settings);
        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        expect(find.byType(NavigationRail), findsNothing);

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(_path(router), AppRoutes.swatches);
        expect(find.byType(SettingsScreen), findsNothing);
        expect(find.byType(SwatchesScreen), findsOneWidget);
      },
    );
  }

  group('swatch detail route', () {
    testWidgets('/swatches/:id opens the detail; bad ids show not found', (
      tester,
    ) async {
      final router = await _pumpApp(
        tester,
        400,
        seed: (db, dir) =>
            SwatchRepository(db, directory: () async => dir).create(
              name: 'Routed',
              systemId: supracolorId,
              source: SwatchSource.picks,
              entries: const [
                SwatchEntry(code: '001', name: 'White', hex: '#FFFFFF'),
              ],
            ),
      );
      router.go(AppRoutes.swatch(1));
      await tester.pumpAndSettle();
      expect(find.byType(SwatchDetailScreen), findsOneWidget);
      expect(find.text('Routed'), findsOneWidget);
      expect(find.text(swatchNotFoundText), findsNothing);

      for (final bad in ['/swatches/999', '/swatches/abc']) {
        router.go(bad);
        await tester.pumpAndSettle();
        expect(find.byType(SwatchDetailScreen), findsOneWidget, reason: bad);
        expect(find.text(swatchNotFoundText), findsOneWidget, reason: bad);
      }
    });

    testWidgets("the save snackbar's View opens the new swatch", (
      tester,
    ) async {
      final router = await _pumpApp(tester, 400);
      final c = ProviderScope.containerOf(
        tester.element(find.byType(WheelScreen)),
      );
      c.read(wheelHarmonyTypeProvider.notifier).set(HarmonyType.complementary);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('harmony-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('swatch-name-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      expect(_path(router), AppRoutes.swatch(1));
      expect(find.byType(SwatchDetailScreen), findsOneWidget);
      expect(find.text(swatchNotFoundText), findsNothing);
    });
  });

  group('Instrument shell', () {
    testWidgets('expanded shows the wordmark; medium does not', (tester) async {
      await _pumpApp(tester, 1000);
      expect(find.byKey(const ValueKey('rail-wordmark')), findsOneWidget);
      expect(find.text('Pigmento'), findsOneWidget);
    });

    testWidgets('medium has no wordmark', (tester) async {
      await _pumpApp(tester, 700);
      expect(find.byKey(const ValueKey('rail-wordmark')), findsNothing);
    });

    testWidgets('Wheel uses the wheel glyph', (tester) async {
      await _pumpApp(tester, 400);
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.byType(PigmentoGlyph),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Swatches gets a dot when a swatch has pencils not owned', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpApp(
        tester,
        400,
        seed: (db, dir) =>
            SwatchRepository(db, directory: () async => dir).create(
              name: 'Has missing',
              systemId: supracolorId,
              source: SwatchSource.picks,
              entries: const [
                // 999 is in no box, so it is never owned.
                SwatchEntry(code: '999', name: 'Nobody', hex: '#123456'),
              ],
            ),
      );
      expect(find.byType(Badge), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Some swatches have pencils not owned')),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('no dots without reasons', (tester) async {
      await _pumpApp(tester, 400);
      expect(find.byType(Badge), findsNothing);
    });

    testWidgets('Swatches list-detail: a card opens beside the list and the '
        'selection survives a resize', (tester) async {
      final router = await _pumpApp(
        tester,
        1000,
        seed: (db, dir) =>
            SwatchRepository(db, directory: () async => dir).create(
              name: 'Beside',
              systemId: supracolorId,
              source: SwatchSource.picks,
              entries: const [
                SwatchEntry(code: '001', name: 'White', hex: '#FFFFFF'),
              ],
            ),
      );
      router.go(AppRoutes.swatches);
      await tester.pumpAndSettle();
      expect(find.text(selectSwatchText), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('swatch-card-1')));
      await tester.pumpAndSettle();
      expect(find.byType(SwatchDetailScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('swatch-card-1')), findsOneWidget);

      _setWidth(tester, 700);
      await tester.pumpAndSettle();
      expect(find.byType(SwatchDetailScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('swatch-card-1')), findsOneWidget);

      // Compact: the detail alone.
      _setWidth(tester, 400);
      await tester.pumpAndSettle();
      expect(find.byType(SwatchDetailScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('swatch-card-1')), findsNothing);
    });
  });
}
