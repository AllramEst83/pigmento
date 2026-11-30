import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/core/model/color_system.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/features/pencils/collection_providers.dart';
import 'package:pigmento/features/pencils/pencil_tile.dart';
import 'package:pigmento/features/pencils/pencils_screen.dart';
import 'package:pigmento/ui/theme.dart';
import 'package:pigmento/ui/themes/graphite_dark.dart';

import '../helpers/collection_harness.dart';

/// Pumps My pencils over a Supracolor collection with the 80 box.
Future<ProviderContainer> _pumpPencils(
  WidgetTester tester,
  AppDatabase db, {
  Future<void> Function()? seed,
  TextScaler textScaler = TextScaler.noScaling,
}) async {
  // Tall enough to build all 120 tiles (30 rows of 4).
  setTestView(tester, 400, height: 4400);
  await tester.runAsync(() async {
    // Own system repository: see onboarding_flow_test.
    await CollectionRepository(
      db,
      testSystems(),
    ).setBase(supracolorId, 'box-80');
    await seed?.call();
  });
  addTearDown(() => tearDownApp(tester, db));
  await tester.pumpWidget(
    ProviderScope(
      overrides: collectionOverrides(db, testSystems()),
      child: MaterialApp(
        theme: buildTheme(graphiteDark),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child!,
        ),
        home: const Scaffold(body: PencilsScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(PencilsScreen)));
}

Finder _tile(String code) => find.byKey(ValueKey(code));

Finder _dashedTiles() => find.byWidgetPredicate(
  (w) => w is CustomPaint && w.foregroundPainter is DashedOutlinePainter,
);

List<String> _paletteCodes(ProviderContainer c) => [
  for (final ColorItem i in c.read(activePaletteProvider).value!) i.code,
];

Future<void> _toggleShowAll(WidgetTester tester) async {
  await tester.tap(find.byType(Switch).first);
  await tester.pumpAndSettle();
}

Future<void> _setOwnedInSheet(
  WidgetTester tester,
  String code,
  bool owned,
) async {
  await tester.tap(_tile(code));
  await tester.pumpAndSettle();
  final sheetSwitch = find.widgetWithText(SwitchListTile, 'I own this');
  expect(tester.widget<SwitchListTile>(sheetSwitch).value, !owned);
  await tester.tap(sheetSwitch);
  await tester.pumpAndSettle();
  expect(tester.widget<SwitchListTile>(sheetSwitch).value, owned);
  // Close the sheet.
  await tester.tapAt(const Offset(200, 10));
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase db;

  setUp(() => db = memoryDatabase());

  testWidgets('shows the owned count and the approximate-colours note', (
    tester,
  ) async {
    await _pumpPencils(tester, db);
    expect(find.text('80 of 120 owned'), findsOneWidget);
    expect(
      find.text('Colours are approximate, sampled from the printed chart'),
      findsOneWidget,
    );
    expect(find.byType(PencilTile), findsNWidgets(80));
    expect(_dashedTiles(), findsNothing);
  });

  testWidgets('show all reveals missing pencils, dimmed and dashed', (
    tester,
  ) async {
    await _pumpPencils(tester, db);
    await _toggleShowAll(tester);

    expect(find.byType(PencilTile), findsNWidgets(120));
    expect(find.text('80 of 120 owned'), findsOneWidget);
    expect(_dashedTiles(), findsNWidgets(40));
    final missing = tester.widget<PencilTile>(_tile('002'));
    expect(missing.owned, isFalse);
    expect(
      find.descendant(of: _tile('002'), matching: find.byType(Opacity)),
      findsOneWidget,
    );
    // Owned tiles look the same as with show-all off.
    expect(
      find.descendant(of: _tile('010'), matching: find.byType(Opacity)),
      findsNothing,
    );
  });

  testWidgets('tapping a tile opens the sheet and never toggles', (
    tester,
  ) async {
    final c = await _pumpPencils(tester, db);
    await tester.tap(_tile('010'));
    await tester.pumpAndSettle();
    expect(find.text('010 Yellow'), findsOneWidget);
    expect(find.text('#FBC81E'), findsOneWidget);
    expect(find.text('I own this'), findsOneWidget);
    expect(_paletteCodes(c), contains('010'));
  });

  testWidgets('removing and adding pencils updates count and palette', (
    tester,
  ) async {
    final c = await _pumpPencils(tester, db);

    await _setOwnedInSheet(tester, '010', false);
    expect(find.text('79 of 120 owned'), findsOneWidget);
    expect(find.byType(PencilTile), findsNWidgets(79));
    expect(_paletteCodes(c), isNot(contains('010')));

    await _toggleShowAll(tester);
    await _setOwnedInSheet(tester, '002', true);
    expect(find.text('80 of 120 owned'), findsOneWidget);
    expect(tester.widget<PencilTile>(_tile('002')).owned, isTrue);
    expect(_paletteCodes(c), contains('002'));
    expect(_paletteCodes(c), hasLength(80));

    // Toggling both back leaves no stored changes.
    await _setOwnedInSheet(tester, '010', true);
    await _setOwnedInSheet(tester, '002', false);
    expect(find.text('80 of 120 owned'), findsOneWidget);
    final changes = await tester.runAsync(
      () => db.select(db.collectionChanges).get(),
    );
    expect(changes, isEmpty);
  });

  testWidgets('an override shows its hex and a badge', (tester) async {
    await _pumpPencils(
      tester,
      db,
      seed: () async {
        for (final (code, hex) in [('010', '#123456'), ('002', '#654321')]) {
          await db
              .into(db.colorOverrides)
              .insert(
                ColorOverridesCompanion.insert(
                  systemId: supracolorId,
                  code: code,
                  hex: hex,
                  source: 'calibration',
                ),
              );
        }
      },
    );

    final tile = tester.widget<PencilTile>(_tile('010'));
    expect(tile.item.hex, '#123456');
    expect(tile.hasOverride, isTrue);
    expect(
      find.descendant(
        of: _tile('010'),
        matching: find.byKey(const ValueKey('override-badge')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _tile('001'),
        matching: find.byKey(const ValueKey('override-badge')),
      ),
      findsNothing,
    );

    await tester.tap(_tile('010'));
    await tester.pumpAndSettle();
    expect(find.textContaining('#123456 (measured override'), findsOneWidget);

    // Show all keeps the override hexes, for owned and missing pencils.
    await tester.tapAt(const Offset(200, 10));
    await tester.pumpAndSettle();
    await _toggleShowAll(tester);
    expect(tester.widget<PencilTile>(_tile('010')).item.hex, '#123456');
    final missing = tester.widget<PencilTile>(_tile('002'));
    expect(missing.owned, isFalse);
    expect(missing.item.hex, '#654321');
    expect(missing.hasOverride, isTrue);
  });

  testWidgets('tiles have semantics labels with code, name and state', (
    tester,
  ) async {
    // Disposed at the end of the body: handles are verified before
    // tear-downs run.
    final handle = tester.ensureSemantics();
    await _pumpPencils(tester, db);
    await _toggleShowAll(tester);

    expect(find.bySemanticsLabel('010 Yellow, owned'), findsOneWidget);
    expect(find.bySemanticsLabel('002 Silver grey, missing'), findsOneWidget);
    // The Show all switch announces its label.
    expect(
      tester.getSemantics(find.byType(Switch).first),
      matchesSemantics(
        label: 'Show all',
        hasToggledState: true,
        isToggled: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );

    // Every tile meets the 48 dp touch target.
    final size = tester.getSize(_tile('010'));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    handle.dispose();
  });

  testWidgets('tiles do not overflow at 2x text scale on a phone', (
    tester,
  ) async {
    await _pumpPencils(tester, db, textScaler: const TextScaler.linear(2.0));
    await _toggleShowAll(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(PencilTile), findsWidgets);
  });

  testWidgets('a removed box pencil reads Lost; an added single reads '
      'Single', (tester) async {
    await _pumpPencils(
      tester,
      db,
      seed: () async {
        final repo = CollectionRepository(db, testSystems());
        // 010 is in the 80 box; 002 is not.
        await repo.setOwned('010', false, systemId: supracolorId);
        await repo.setOwned('002', true, systemId: supracolorId);
      },
    );
    await _toggleShowAll(tester);
    expect(tester.widget<PencilTile>(_tile('010')).state, PencilTileState.lost);
    expect(
      find.descendant(of: _tile('010'), matching: find.text('Lost')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _tile('010'),
        matching: find.byKey(const ValueKey('lost-badge')),
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<PencilTile>(_tile('002')).state,
      PencilTileState.single,
    );
    expect(
      find.descendant(of: _tile('002'), matching: find.text('Single')),
      findsOneWidget,
    );
  });
}
