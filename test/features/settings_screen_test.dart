import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pigmento/app/app.dart';
import 'package:pigmento/data/settings/settings_repository.dart';
import 'package:pigmento/features/settings/settings_screen.dart';

import '../helpers/collection_harness.dart';

Future<ProviderContainer> _pumpSettings(
  WidgetTester tester,
  double width,
) async {
  final db = memoryDatabase();
  setTestView(tester, width, height: 1400);
  addTearDown(() => tearDownApp(tester, db));
  await tester.pumpWidget(
    ProviderScope(
      overrides: collectionOverrides(db, testSystems()),
      child: const MaterialApp(home: SettingsScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(SettingsScreen)));
}

void main() {
  testWidgets('sections and theme rows are shown; Dark is the default', (
    tester,
  ) async {
    await _pumpSettings(tester, 400);
    for (final s in ['PENCILS', 'WHEEL', 'DISPLAY', 'HELP']) {
      expect(find.text(s), findsOneWidget);
    }
    for (final t in ['System', 'Dark', 'Light']) {
      expect(find.text(t), findsOneWidget);
    }
    expect(find.text('Follows your phone'), findsOneWidget);
    final dark = tester.widget<RadioListTile<String>>(
      find.byKey(const ValueKey('theme-graphite_dark')),
    );
    expect(dark.value, 'graphite_dark');
    expect(
      RadioGroup.maybeOf<String>(
        tester.element(find.byKey(const ValueKey('theme-graphite_dark'))),
      )?.groupValue,
      'graphite_dark',
    );
    expect(find.byKey(const ValueKey('settings-two-columns')), findsNothing);
  });

  testWidgets('shows the version and build number', (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'Pigmento',
      packageName: 'app.pigmento',
      version: '0.0.1',
      buildNumber: '42',
      buildSignature: '',
    );
    await _pumpSettings(tester, 400);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('app-version')),
      200,
    );
    expect(find.text('0.0.1 (build 42)'), findsOneWidget);
  });

  test('version label without a build number is just the version', () {
    final info = PackageInfo(
      appName: 'Pigmento',
      packageName: 'app.pigmento',
      version: '0.0.1',
      buildNumber: '',
    );
    expect(appVersionLabel(info), '0.0.1');
  });

  testWidgets('choosing Light stores it', (tester) async {
    final c = await _pumpSettings(tester, 400);
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(c.read(themeIdProvider).value, 'graphite_light');
  });

  testWidgets('medium width shows two columns', (tester) async {
    await _pumpSettings(tester, 800);
    expect(find.byKey(const ValueKey('settings-two-columns')), findsOneWidget);
  });

  testWidgets('the app follows the stored theme without a restart', (
    tester,
  ) async {
    final db = memoryDatabase();
    setTestView(tester, 400, height: 800);
    addTearDown(() => tearDownApp(tester, db));
    await tester.pumpWidget(
      ProviderScope(
        overrides: collectionOverrides(db, testSystems()),
        child: const PigmentoApp(),
      ),
    );
    await tester.pumpAndSettle();
    final c = ProviderScope.containerOf(
      tester.element(find.byType(PigmentoApp)),
    );
    MaterialApp app() => tester.widget(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.dark);
    await c.read(settingsRepositoryProvider).setThemeId('graphite_light');
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.light);
    await c.read(settingsRepositoryProvider).setThemeId('system');
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.system);
  });
}
