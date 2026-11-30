import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/features/wheel/harmony_overlay_painter.dart';
import 'package:pigmento/features/wheel/wheel_haptics.dart';
import 'package:pigmento/features/wheel/wheel_painter.dart';
import 'package:pigmento/features/wheel/wheel_screen.dart';
import 'package:pigmento/ui/theme.dart';
import 'package:pigmento/ui/themes/graphite_dark.dart';

import 'collection_harness.dart';

/// Pumps the Wheel tab over a Supracolor collection with [setId], in a
/// [width] × [height] view, and returns its provider container.
Future<ProviderContainer> pumpWheel(
  WidgetTester tester,
  AppDatabase db, {
  double width = 400,
  double height = 800,
  String setId = 'box-80',
  List<Override> overrides = const [],
}) async {
  setTestView(tester, width, height: height);
  await tester.runAsync(() async {
    // Own system repository: see onboarding_flow_test.
    await CollectionRepository(db, testSystems()).setBase(supracolorId, setId);
  });
  addTearDown(() => tearDownApp(tester, db));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...collectionOverrides(db, testSystems()), ...overrides],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(graphiteDark),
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

/// The harmony overlay painter on screen, or null when none is drawn.
HarmonyOverlayPainter? overlayPainter(WidgetTester tester) {
  final paints = tester.widgetList<CustomPaint>(
    find.descendant(
      of: find.byType(HarmonyOverlay),
      matching: find.byType(CustomPaint),
    ),
  );
  for (final p in paints) {
    if (p.painter case final HarmonyOverlayPainter painter) return painter;
  }
  return null;
}

/// Records the wheel's haptic ticks.
class RecordingHaptics implements WheelHaptics {
  final List<String> events = [];

  int get slots => events.where((e) => e == 'slot').length;
  int get families => events.where((e) => e == 'family').length;
  int get settles => events.where((e) => e == 'settle').length;
  int get picks => events.where((e) => e == 'pick').length;

  @override
  void slotTick() => events.add('slot');

  @override
  void familyTick() => events.add('family');

  @override
  void settleTick() => events.add('settle');

  @override
  void pickTick() => events.add('pick');
}
