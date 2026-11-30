import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/features/wheel/wheel_painter.dart';
import 'package:pigmento/features/wheel/wheel_screen.dart';
import 'package:pigmento/ui/theme.dart';

import 'collection_harness.dart';

/// Pumps the Wheel tab over a Supracolor collection with [setId], in a
/// [width] × [height] view, and returns its provider container.
Future<ProviderContainer> pumpWheel(
  WidgetTester tester,
  AppDatabase db, {
  double width = 400,
  double height = 800,
  String setId = 'box-80',
}) async {
  setTestView(tester, width, height: height);
  await tester.runAsync(() async {
    // Own system repository: see onboarding_flow_test.
    await CollectionRepository(db, testSystems()).setBase(supracolorId, setId);
  });
  addTearDown(() => tearDownApp(tester, db));
  await tester.pumpWidget(
    ProviderScope(
      overrides: collectionOverrides(db, testSystems()),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        home: const Scaffold(body: WheelScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(WheelScreen)));
}

/// The painter of the wheel layer currently on screen.
WheelPainter wheelPainter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.descendant(
                of: find.byType(WheelLayer),
                matching: find.byType(CustomPaint),
              ),
            )
            .painter!
        as WheelPainter;
