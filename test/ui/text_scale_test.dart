import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/app/router.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/swatches/swatch_repository.dart';
import 'package:pigmento/ui/theme.dart';
import 'package:pigmento/ui/themes/graphite_dark.dart';
import 'package:pigmento/ui/themes/graphite_light.dart';

import '../helpers/collection_harness.dart';

/// Every main screen at 200 % text on a phone, in both themes: nothing
/// overflows and nothing throws.
void main() {
  for (final light in [false, true]) {
    for (final route in [
      AppRoutes.wheel,
      AppRoutes.extract,
      AppRoutes.swatches,
      AppRoutes.pencils,
      AppRoutes.settings,
    ]) {
      testWidgets('$route at 200 % (${light ? 'light' : 'dark'})', (
        tester,
      ) async {
        setTestView(tester, 412, height: 915);
        final router = createRouter();
        addTearDown(router.dispose);
        final db = memoryDatabase();
        addTearDown(() => tearDownApp(tester, db));
        final dir = Directory.systemTemp.createTempSync('pigmento_scale_');
        addTearDown(() => dir.deleteSync(recursive: true));
        await tester.runAsync(
          () => CollectionRepository(
            db,
            testSystems(),
          ).setBase(supracolorId, 'box-80'),
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...collectionOverrides(db, testSystems()),
              swatchDirectoryProvider.overrideWithValue(() async => dir),
            ],
            child: MaterialApp.router(
              theme: buildTheme(graphiteLight),
              darkTheme: buildTheme(graphiteDark),
              themeMode: light ? ThemeMode.light : ThemeMode.dark,
              routerConfig: router,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        router.go(route);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
