import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/app/router.dart';
import 'package:pigmento/core/model/color_system.dart';
import 'package:pigmento/core/model/swatch.dart';
import 'package:pigmento/core/shopping/shopping_list.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/data/swatches/swatch_repository.dart';
import 'package:pigmento/features/extract/extract_controller.dart';
import 'package:pigmento/features/pencils/collection_providers.dart';
import 'package:pigmento/features/pencils/pencils_screen.dart';
import 'package:pigmento/features/shopping/shopping_controller.dart';
import 'package:pigmento/features/shopping/shopping_screen.dart';
import 'package:pigmento/ui/theme.dart';
import 'package:pigmento/ui/themes/graphite_dark.dart';

import '../helpers/collection_harness.dart';
import '../helpers/extract_harness.dart';

SwatchEntry _target(String hex) =>
    SwatchEntry(code: '001', name: 'White', hex: '#FFFFFF', originalHex: hex);

/// Pumps the whole app on My pencils over a Supracolor 12 box, with one
/// saved swatch per entry of [swatches] (system id → target hexes). Extract
/// runs on [fakes] (an empty store by default); [seed] writes more rows.
Future<(GoRouter, ProviderContainer)> _pumpApp(
  WidgetTester tester, {
  double width = 400,
  Map<String, List<String>> swatches = const {},
  ExtractFakes? fakes,
  Future<void> Function(AppDatabase db)? seed,
}) async {
  setTestView(tester, width, height: 900);
  final router = createRouter(initialLocation: AppRoutes.pencils);
  addTearDown(router.dispose);
  final db = memoryDatabase();
  addTearDown(() => tearDownApp(tester, db));
  final dir = Directory.systemTemp.createTempSync('pigmento_shopping_');
  addTearDown(() => dir.deleteSync(recursive: true));
  await tester.runAsync(() async {
    await CollectionRepository(
      db,
      testSystems(),
    ).setBase(supracolorId, 'box-12');
    final repo = SwatchRepository(db, directory: () async => dir);
    for (final MapEntry(key: systemId, value: hexes) in swatches.entries) {
      await repo.create(
        name: 'Targets $systemId',
        systemId: systemId,
        source: SwatchSource.photo,
        entries: [for (final h in hexes) _target(h)],
      );
    }
    await seed?.call(db);
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...(fakes ?? ExtractFakes()).overrides(db),
        swatchDirectoryProvider.overrideWithValue(() async => dir),
      ],
      child: MaterialApp.router(
        theme: buildTheme(graphiteDark),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  final c = ProviderScope.containerOf(
    tester.element(find.byType(PencilsScreen)),
  );
  return (router, c);
}

/// Opens the Shopping list from the My pencils AppBar action.
Future<void> _openShopping(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Shopping list'));
  await tester.pumpAndSettle();
  expect(find.byType(ShoppingScreen), findsOneWidget);
}

Finder _row(String code) => find.byKey(ValueKey('shopping-$code'));

// Unowned in the 12 box: 010 Yellow, 002 Silver grey.
const _yellow = '#FBC81E';
const _silver = '#D2E1E7';
// Owned in the 12 box: 001 White.
const _white = '#FFFFFF';

void main() {
  testWidgets('entry action on My pencils opens /pencils/shopping', (
    tester,
  ) async {
    final (router, _) = await _pumpApp(tester);
    expect(find.byTooltip('Shopping list'), findsOneWidget);
    await _openShopping(tester);
    expect(router.state.uri.path, AppRoutes.shopping);
    // Not offered again on the list itself.
    expect(find.byTooltip('Shopping list'), findsNothing);
    // Back returns to My pencils.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.pencils);
    expect(find.byType(ShoppingScreen), findsNothing);
    expect(find.byTooltip('Shopping list'), findsOneWidget);
  });

  testWidgets('the action is only on My pencils', (tester) async {
    final (router, _) = await _pumpApp(tester);
    router.go(AppRoutes.swatches);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Shopping list'), findsNothing);
  });

  testWidgets('no targets: explains where targets come from', (tester) async {
    await _pumpApp(tester);
    await _openShopping(tester);
    expect(find.text(noTargetsTitle), findsOneWidget);
    expect(find.text(noTargetsText), findsOneWidget);
    expect(find.text(alreadyBestText), findsNothing);
  });

  testWidgets('nothing better: "Your pencils already match best"', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      swatches: {
        supracolorId: [_white],
        // Another system's swatches are not targets.
        syntheticId: [_yellow],
      },
    );
    await _openShopping(tester);
    expect(find.text(alreadyBestText), findsOneWidget);
    expect(find.text(noTargetsTitle), findsNothing);
  });

  testWidgets('rows render with semantics, sorted by gain', (tester) async {
    final handle = tester.ensureSemantics();
    final (_, c) = await _pumpApp(
      tester,
      swatches: {
        supracolorId: [_yellow, _silver, _white, _yellow.toLowerCase()],
      },
    );
    await _openShopping(tester);

    final list = c.read(shoppingListProvider).value!;
    expect([for (final s in list) s.item.code]..sort(), ['002', '010']);
    // Deduplicated: yellow counts once.
    expect(c.read(shoppingTargetsProvider), hasLength(3));
    for (var i = 1; i < list.length; i++) {
      expect(list[i - 1].best.gain, greaterThanOrEqualTo(list[i].best.gain));
    }

    for (final s in list) {
      final best = s.best;
      final current = best.currentDeltaE!.toStringAsFixed(1);
      final next = best.newDeltaE.toStringAsFixed(1);
      expect(_row(s.item.code), findsOneWidget);
      expect(find.text('${s.item.code} ${s.item.name}'), findsOneWidget);
      expect(
        find.text('Improves 1 colour · ΔE $current → $next'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Buy ${s.item.code} ${s.item.name}, improves 1 colour, '
          'best Delta E $current to $next',
        ),
        findsOneWidget,
      );
      expect(
        tester.getSize(_row(s.item.code)).height,
        greaterThanOrEqualTo(48),
      );
    }
    // Rows appear in list order.
    final firstY = tester.getTopLeft(_row(list.first.item.code)).dy;
    final lastY = tester.getTopLeft(_row(list.last.item.code)).dy;
    expect(firstY, lessThan(lastY));
    handle.dispose();
  });

  testWidgets('Mark owned removes the row; Undo restores it', (tester) async {
    final (_, c) = await _pumpApp(
      tester,
      swatches: {
        supracolorId: [_yellow],
      },
    );
    await _openShopping(tester);
    expect(_row('010'), findsOneWidget);

    await tester.tap(
      find.descendant(of: _row('010'), matching: find.text('Mark owned')),
    );
    await tester.pumpAndSettle();
    expect(_row('010'), findsNothing);
    expect(find.text(alreadyBestText), findsOneWidget);
    expect([
      for (final ColorItem i in c.read(activePaletteProvider).value!) i.code,
    ], contains('010'));
    // Matching now uses the new pencil.
    expect(c.read(shoppingListProvider).value, isEmpty);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(_row('010'), findsOneWidget);
    expect([
      for (final ColorItem i in c.read(activePaletteProvider).value!) i.code,
    ], isNot(contains('010')));
  });

  for (final width in [400.0, 700.0, 1000.0]) {
    testWidgets('lays out at $width dp', (tester) async {
      await _pumpApp(
        tester,
        width: width,
        swatches: {
          supracolorId: [_yellow, _silver],
        },
      );
      await _openShopping(tester);
      expect(tester.takeException(), isNull);
      expect(_row('010'), findsOneWidget);
      expect(_row('002'), findsOneWidget);
      final rowWidth = tester.getSize(_row('010')).width;
      expect(rowWidth, lessThanOrEqualTo(720));
    });
  }

  testWidgets('a restored Extract photo gives targets before swatches', (
    tester,
  ) async {
    final fakes = ExtractFakes();
    fakes.store
      ..photo = fixtureBytes('town')
      ..settings = const ExtractSettings().toJson();
    final (_, c) = await _pumpApp(
      tester,
      fakes: fakes,
      swatches: {
        supracolorId: [_yellow],
      },
    );
    // Extract was never visited: the Shopping list restores it.
    expect(c.read(extractControllerProvider).result, isNull);
    await _openShopping(tester);
    await act(tester, c);

    final result = c.read(extractControllerProvider).result;
    expect(result, isNotNull);
    final extractHexes = <String>[];
    for (final color in result!.colors) {
      final hex = color.shifted.toHex();
      if (!extractHexes.contains(hex)) extractHexes.add(hex);
    }
    expect(extractHexes, isNotEmpty);
    expect(
      [for (final t in c.read(shoppingTargetsProvider)) t.hex],
      [...extractHexes, if (!extractHexes.contains(_yellow)) _yellow],
    );
    expect(find.text(noTargetsTitle), findsNothing);
  });

  testWidgets('catalogue pencils use their overrides (this system only)', (
    tester,
  ) async {
    Future<void> override(AppDatabase db, String systemId, String hex) => db
        .into(db.colorOverrides)
        .insert(
          ColorOverridesCompanion.insert(
            systemId: systemId,
            code: '010',
            hex: hex,
            source: 'calibration',
          ),
        );
    const measured = '#2E8B57';
    final (_, c) = await _pumpApp(
      tester,
      swatches: {
        supracolorId: [measured],
      },
      seed: (db) async {
        await override(db, supracolorId, measured);
        await override(db, syntheticId, '#FF00FF');
      },
    );
    final catalogue = c.read(catalogueProvider).value!;
    expect(catalogue, hasLength(120));
    expect(catalogue.firstWhere((i) => i.code == '010').hex, measured);

    await _openShopping(tester);
    final list = c.read(shoppingListProvider).value!;
    final yellow = list.singleWhere((s) => s.item.code == '010');
    expect(yellow.item.hex, measured);
    expect(yellow.best.target.hex, measured);
    // Measured against the overridden hex, not the chart yellow.
    expect(yellow.best.newDeltaE, closeTo(0, 1e-9));
    expect(_row('010'), findsOneWidget);
  });

  test('row texts: matched and unmatched targets', () {
    const pencil = ColorItem(code: '049', name: "Payne's grey", hex: '#3B4B5A');
    Suggestion s(double? current, double next, {int targets = 1}) => Suggestion(
      item: pencil,
      improvements: [
        for (var i = 0; i < targets; i++)
          ShoppingImprovement(
            target: ShoppingTarget.fromHex('#000000'),
            currentDeltaE: current,
            newDeltaE: next,
          ),
      ],
    );
    expect(improvementText(s(8.0, 2.0)), 'ΔE 8.0 → 2.0');
    expect(
      suggestionSemantics(s(8.2, 1.4, targets: 3)),
      "Buy 049 Payne's grey, improves 3 colours, best Delta E 8.2 to 1.4",
    );
    expect(improvementText(s(null, 1.4)), 'No match → ΔE 1.4');
    expect(
      suggestionSemantics(s(null, 1.4)),
      "Buy 049 Payne's grey, improves 1 colour, no current match, "
      'new Delta E 1.4',
    );
  });

  testWidgets('Mark owned button names the pencil to screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pumpApp(
      tester,
      swatches: {
        supracolorId: [_yellow],
      },
    );
    await _openShopping(tester);
    expect(find.bySemanticsLabel('Mark 010 Yellow owned'), findsOneWidget);
    handle.dispose();
  });

  test('targets: Extract colours first, then active-system swatches', () {
    final now = DateTime(2026, 11, 30);
    Swatch swatch(String systemId, List<SwatchEntry> entries) => Swatch(
      id: 1,
      name: 's',
      createdAt: now,
      updatedAt: now,
      systemId: systemId,
      source: SwatchSource.picks,
      entries: entries,
    );
    final targets = buildShoppingTargets(
      extractColors: [ShoppingTarget.fromHex('#112233')],
      swatches: [
        swatch(supracolorId, [
          _target('#112233'),
          _target('#445566'),
          const SwatchEntry(code: '001', name: 'White', hex: '#FFFFFF'),
        ]),
        swatch(syntheticId, [_target('#778899')]),
      ],
      systemId: supracolorId,
    );
    expect([for (final t in targets) t.hex], ['#112233', '#445566']);
    expect(
      buildShoppingTargets(
        extractColors: const [],
        swatches: [
          swatch(supracolorId, [_target('#445566')]),
        ],
        systemId: null,
      ),
      isEmpty,
    );
  });
}
