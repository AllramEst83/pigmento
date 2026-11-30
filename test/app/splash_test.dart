import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/app/app.dart';
import 'package:pigmento/app/router.dart';
import 'package:pigmento/core/model/color_system.dart' show ColorItem;
import 'package:pigmento/data/settings/settings_repository.dart';
import 'package:pigmento/features/pencils/collection_providers.dart';

void main() {
  testWidgets('the splash is blank at first and shows progress after '
      '400 ms', (tester) async {
    final never = Completer<CollectionStatus>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          collectionStatusProvider.overrideWith((ref) => never.future),
          activePaletteProvider.overrideWith(
            (ref) => const AsyncLoading<List<ColorItem>>(),
          ),
          themeIdProvider.overrideWith((ref) => Stream.value('graphite_dark')),
        ],
        child: const PigmentoApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('splash-progress')), findsNothing);
    await tester.pump(splashProgressDelay);
    expect(find.byKey(const ValueKey('splash-progress')), findsOneWidget);
    expect(find.text(splashLoadingText), findsOneWidget);
    // Leave no timers or animations running.
    await tester.pumpWidget(const SizedBox());
  });
}
