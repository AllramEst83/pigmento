import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/core/harmony/harmony_engine.dart' show HarmonyType;
import 'package:pigmento/core/wheel/wheel_layout.dart';
import 'package:pigmento/features/wheel/wheel_controller.dart';

import '../helpers/collection_harness.dart';
import '../helpers/wheel_harness.dart';

// Recorded on Linux aarch64 with the test font. Regenerate with
// `flutter test --update-goldens test/goldens`.
void main() {
  const views = <(String, double, double)>[
    ('phone', 400, 800),
    ('tablet', 1000, 800),
  ];
  for (final (name, width, height) in views) {
    for (final ring in RingMode.values) {
      testWidgets('80 box, $name ${width.toInt()}×${height.toInt()}, '
          '${ring.name} rings', (tester) async {
        final c = await pumpWheel(
          tester,
          memoryDatabase(),
          width: width,
          height: height,
        );
        c.read(wheelRingModeProvider.notifier).set(ring);
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('wheel_${name}_${ring.name}.png'),
        );
      });
    }
    testWidgets('80 box, $name ${width.toInt()}×${height.toInt()}, '
        'Triadic overlay', (tester) async {
      final c = await pumpWheel(
        tester,
        memoryDatabase(),
        width: width,
        height: height,
      );
      final layout = c.read(wheelLayoutProvider).value!;
      c.read(wheelRotationProvider.notifier).set(layout.rotationFor(10));
      c.read(wheelHarmonyTypeProvider.notifier).set(HarmonyType.triadic);
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('wheel_${name}_triadic.png'),
      );
    });
  }
}
