import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/app/router.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/features/extract/extract_screen.dart';
import 'package:pigmento/features/pencils/pencils_screen.dart';
import 'package:pigmento/features/settings/settings_screen.dart';
import 'package:pigmento/features/swatches/swatches_screen.dart';
import 'package:pigmento/features/wheel/wheel_screen.dart';
import 'package:pigmento/ui/theme.dart';

import '../helpers/collection_harness.dart';

void _setWidth(WidgetTester tester, double width) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
}

Future<GoRouter> _pumpApp(WidgetTester tester, double width) async {
  _setWidth(tester, width);
  addTearDown(tester.view.reset);
  final router = createRouter();
  addTearDown(router.dispose);
  // My pencils and Settings read the collection, so give them one.
  final db = memoryDatabase();
  addTearDown(() => tearDownApp(tester, db));
  await tester.runAsync(
    () =>
        CollectionRepository(db, testSystems()).setBase(supracolorId, 'box-12'),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: collectionOverrides(db, testSystems()),
      child: MaterialApp.router(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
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
}
