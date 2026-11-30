import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/app/app.dart';
import 'package:pigmento/core/color/color_item_color.dart';
import 'package:pigmento/core/harmony/harmony_engine.dart' show WheelModel;
import 'package:pigmento/core/model/color_system.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/data/settings/settings_repository.dart';
import 'package:pigmento/features/debug/color_match_debug_screen.dart';
import 'package:pigmento/features/pencils/collection_providers.dart';
import 'package:pigmento/features/settings/settings_screen.dart';
import 'package:pigmento/ui/theme.dart';
import 'package:pigmento/ui/themes/graphite_dark.dart';

import '../helpers/collection_harness.dart';

Future<void> _seed(WidgetTester tester, AppDatabase db) async {
  // Own system repository: futures cached in the runAsync zone never
  // resolve inside the fake-async test zone.
  await tester.runAsync(
    () =>
        CollectionRepository(db, testSystems()).setBase(supracolorId, 'box-80'),
  );
}

/// Pumps the debug screen over a Supracolor collection with the 80 box.
Future<List<ColorItem>> _pumpDebug(WidgetTester tester, AppDatabase db) async {
  setTestView(tester, 400);
  await _seed(tester, db);
  addTearDown(() => tearDownApp(tester, db));
  await tester.pumpWidget(
    ProviderScope(
      overrides: collectionOverrides(db, testSystems()),
      child: MaterialApp(
        theme: buildTheme(graphiteDark),
        home: const ColorMatchDebugScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(ColorMatchDebugScreen)),
  );
  return container.read(activePaletteProvider).value!;
}

/// Finds [key] even in ListView children built offstage, so `findsNothing`
/// means the widget really is absent.
Finder _k(String key) => find.byKey(ValueKey(key), skipOffstage: false);

/// Pumps the debug screen over a fixed [palette], without a database.
Future<void> _pumpWithPalette(
  WidgetTester tester,
  List<ColorItem> palette,
) async {
  setTestView(tester, 400);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [activePaletteProvider.overrideWithValue(AsyncData(palette))],
      child: MaterialApp(
        theme: buildTheme(graphiteDark),
        home: const ColorMatchDebugScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String hex) async {
  await tester.enterText(find.byKey(const ValueKey('hex-field')), hex);
  await tester.pumpAndSettle();
}

String _tileText(WidgetTester tester, String key) {
  final tile = tester.widget<ListTile>(
    find
        .descendant(
          of: _k(key),
          matching: find.byType(ListTile),
          skipOffstage: false,
        )
        .first,
  );
  return '${(tile.title as Text).data} | ${(tile.subtitle as Text).data}';
}

String _matchText(WidgetTester tester, int i) {
  final tile = tester.widget<ListTile>(_k('match-$i'));
  return '${(tile.title as Text).data} | ${(tile.subtitle as Text).data}';
}

void main() {
  late AppDatabase db;
  setUp(() => db = memoryDatabase());

  testWidgets("typing a pencil's hex shows that pencil as Great", (
    tester,
  ) async {
    final palette = await _pumpDebug(tester, db);
    final pencil = palette.firstWhere((p) => p.code == '075');
    await _enter(tester, pencil.hex);

    expect(_k('target-swatch'), findsOneWidget);
    expect(_matchText(tester, 0), '075 ${pencil.name} | ΔE 0.0 · Great');
  });

  testWidgets('an invalid hex shows an error and no results', (tester) async {
    await _pumpDebug(tester, db);
    await _enter(tester, '#12345G');
    expect(find.text('Enter a colour as #RRGGBB'), findsOneWidget);
    expect(_k('match-0'), findsNothing);

    await _enter(tester, '#ABC');
    expect(find.text('Enter a colour as #RRGGBB'), findsOneWidget);

    await _enter(tester, '#AABBCC');
    expect(find.text('Enter a colour as #RRGGBB'), findsNothing);
    expect(_k('match-0'), findsOneWidget);
  });

  testWidgets('#FF0000: three pencils with ΔE and grade, RYB complement '
      'green, OKLCH complement different', (tester) async {
    final palette = await _pumpDebug(tester, db);
    await _enter(tester, '#FF0000');

    for (var i = 0; i < 3; i++) {
      expect(
        _matchText(tester, i),
        matches(RegExp(r'^\S+ .+ \| ΔE \d+\.\d · (Great|Close|Far)$')),
      );
    }
    expect(_k('match-3'), findsNothing);

    // Complementary and painter's RYB are the defaults.
    final ryb = _tileText(tester, 'slot-0');
    expect(ryb, isNot(startsWith('No close pencil')));
    final rybCode = ryb.split(' ').first;
    final rybHue = palette
        .firstWhere((p) => p.code == rybCode)
        .okLab
        .toOkLch()
        .h;
    expect(rybHue, inInclusiveRange(125.0, 165.0), reason: ryb);

    await tester.tap(find.text('OKLCH'));
    await tester.pumpAndSettle();
    final ok = _tileText(tester, 'slot-0');
    expect(ok, isNot(startsWith('No close pencil')));
    expect(ok.split(' ').first, isNot(rybCode));
  });

  testWidgets('the wheel model starts from the stored setting', (tester) async {
    await tester.runAsync(
      () => SettingsRepository(db).setWheelModel(WheelModel.oklch),
    );
    await _pumpDebug(tester, db);
    await _enter(tester, '#FF0000');

    final toggle = tester.widget<SegmentedButton<WheelModel>>(
      find.byType(SegmentedButton<WheelModel>, skipOffstage: false),
    );
    expect(toggle.selected, {WheelModel.oklch});
    final ok = _tileText(tester, 'slot-0');

    // The stored OKLCH complement differs from the RYB one.
    await tester.tap(find.text("Painter's RYB"));
    await tester.pumpAndSettle();
    expect(
      _tileText(tester, 'slot-0').split(' ').first,
      isNot(ok.split(' ').first),
    );
  });

  testWidgets('switching harmony type changes the slot count', (tester) async {
    await _pumpDebug(tester, db);
    await _enter(tester, '#3949AB');
    expect(_k('slot-base'), findsOneWidget);
    expect(_k('slot-1'), findsNothing);

    await tester.tap(find.text('Square'));
    await tester.pumpAndSettle();
    expect(_k('slot-2'), findsOneWidget);
    expect(_k('slot-3'), findsNothing);
  });

  testWidgets('a grey shows the low-chroma warning', (tester) async {
    await _pumpDebug(tester, db);
    await _enter(tester, '#808080');
    expect(_k('low-chroma-warning'), findsOneWidget);
    await _enter(tester, '#D91433');
    expect(_k('low-chroma-warning'), findsNothing);
  });

  testWidgets('a slot with no close pencil says so and names the nearest', (
    tester,
  ) async {
    await db.close();
    await _pumpWithPalette(tester, const [
      ColorItem(code: '070', name: 'Scarlet', hex: '#DB1F26'),
      ColorItem(code: '001', name: 'White', hex: '#FFFFFF'),
    ]);
    await _enter(tester, '#FF0000');

    expect(_tileText(tester, 'slot-base'), startsWith('070 Scarlet'));
    final complement = _tileText(tester, 'slot-0');
    expect(complement, startsWith('No close pencil'));
    expect(complement, contains('nearest:'));
  });

  testWidgets('an empty palette shows the empty message', (tester) async {
    await db.close();
    await _pumpWithPalette(tester, const []);
    await _enter(tester, '#FF0000');

    expect(find.text('No pencils in your collection.'), findsOneWidget);
    expect(_k('match-0'), findsNothing);
    expect(_k('slot-base'), findsNothing);
  });

  testWidgets('Settings has a Debug: colour match row that opens the screen', (
    tester,
  ) async {
    setTestView(tester, 400);
    await _seed(tester, db);
    await tester.pumpWidget(
      ProviderScope(
        overrides: collectionOverrides(db, testSystems()),
        child: const PigmentoApp(),
      ),
    );
    addTearDown(() => tearDownApp(tester, db));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.tap(find.text('Debug: colour match'));
    await tester.pumpAndSettle();
    expect(find.byType(ColorMatchDebugScreen), findsOneWidget);
  });
}
