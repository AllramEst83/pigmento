import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/app/app.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/features/wheel/wheel_screen.dart';

import '../helpers/collection_harness.dart';

void main() {
  testWidgets('launches on the Wheel placeholder in the dark theme', (
    tester,
  ) async {
    final db = memoryDatabase();
    await tester.runAsync(
      () => CollectionRepository(
        db,
        testSystems(),
      ).setBase(supracolorId, 'box-80'),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: collectionOverrides(db, testSystems()),
        child: const PigmentoApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(WheelScreen), findsOneWidget);
    final context = tester.element(find.byType(WheelScreen));
    expect(Theme.of(context).brightness, Brightness.dark);

    await tearDownApp(tester, db);
  });
}
