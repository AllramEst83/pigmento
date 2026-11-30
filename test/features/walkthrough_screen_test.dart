import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/app/app.dart';
import 'package:pigmento/app/router.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/data/settings/settings_repository.dart';
import 'package:pigmento/data/systems/color_system_repository.dart';
import 'package:pigmento/features/walkthrough/walkthrough_content.dart';
import 'package:pigmento/features/walkthrough/walkthrough_screen.dart';
import 'package:pigmento/features/wheel/wheel_screen.dart';

import '../helpers/collection_harness.dart';

/// Pumps the app with an onboarded 80-box collection.
Future<void> _pumpOnboarded(
  WidgetTester tester,
  AppDatabase db,
  ColorSystemRepository systems,
) async {
  final repo = CollectionRepository(db, testSystems());
  await tester.runAsync(() async {
    await repo.setBase(supracolorId, 'box-80');
    await SettingsRepository(db).setWalkthroughShown(true);
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: collectionOverrides(db, systems),
      child: const PigmentoApp(),
    ),
  );
  addTearDown(() => tearDownApp(tester, db));
  await tester.pumpAndSettle();
}

Finder _navLabel(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is NavigationBar || w is NavigationRail),
  matching: find.text(label),
);

/// Whether the section titled [title] is expanded.
bool _expanded(WidgetTester tester, String title) {
  final tile = find.ancestor(
    of: find.text(title),
    matching: find.byType(ExpansionTile),
  );
  return tester.widget<ExpansionTile>(tile.first).initiallyExpanded;
}

void main() {
  late AppDatabase db;
  late ColorSystemRepository systems;

  setUp(() {
    db = memoryDatabase();
    systems = testSystems();
  });

  for (final width in [400.0, 1000.0]) {
    for (final (tab, sectionId) in [
      ('Wheel', WalkthroughIds.wheel),
      ('Extract', WalkthroughIds.extract),
      ('Swatches', WalkthroughIds.swatches),
      ('My pencils', WalkthroughIds.pencils),
    ]) {
      testWidgets('$width dp: Help on $tab opens its section', (tester) async {
        setTestView(tester, width);
        await _pumpOnboarded(tester, db, systems);
        await tester.tap(_navLabel(tab));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Help'));
        await tester.pumpAndSettle();

        expect(find.byType(WalkthroughScreen), findsOneWidget);
        final section = walkthroughSection(sectionId)!;
        expect(_expanded(tester, section.title), isTrue);
        // Its first control is on screen, scrolled to.
        expect(find.text(section.items.first.control), findsOneWidget);
        expect(
          tester.getRect(find.text(section.title)).top,
          lessThan(
            tester.view.physicalSize.height / tester.view.devicePixelRatio,
          ),
        );

        // Back returns to the tab.
        // The walkthrough always closes from its top-left Close button.
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        expect(find.byType(WalkthroughScreen), findsNothing);
      });
    }
  }

  testWidgets('Settings › Walkthrough opens it at the start', (tester) async {
    setTestView(tester, 400);
    await _pumpOnboarded(tester, db, systems);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Walkthrough'));
    await tester.pumpAndSettle();
    expect(find.byType(WalkthroughScreen), findsOneWidget);
    expect(_expanded(tester, walkthroughSections.first.title), isTrue);
    expect(find.byKey(const ValueKey('walkthrough-done')), findsNothing);
  });

  testWidgets('every section opens to show each control and explanation', (
    tester,
  ) async {
    setTestView(tester, 400, height: 4000);
    await _pumpOnboarded(tester, db, systems);
    final router = GoRouter.of(tester.element(find.byType(WheelScreen)));
    for (final s in walkthroughSections) {
      router.push(AppRoutes.walkthroughAt(s.id));
      await tester.pumpAndSettle();
      final tile = find.ancestor(
        of: find.text(s.title),
        matching: find.byType(ExpansionTile),
      );
      for (final item in s.items) {
        expect(
          find.descendant(of: tile, matching: find.text(item.control)),
          findsOneWidget,
          reason: item.control,
        );
        expect(
          find.descendant(of: tile, matching: find.text(item.what)),
          findsOneWidget,
        );
      }
      router.pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('after setup, system back goes on to the Wheel', (tester) async {
    setTestView(tester, 400);
    await _pumpOnboarded(tester, db, systems);
    GoRouter.of(tester.element(find.byType(WheelScreen)))
        .go(AppRoutes.walkthroughAfterSetup);
    await tester.pumpAndSettle();
    expect(find.byType(WalkthroughScreen), findsOneWidget);
    expect(find.byTooltip('Close'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(WalkthroughScreen), findsNothing);
    expect(find.byType(WheelScreen), findsOneWidget);
  });

  testWidgets('walkthrough sections are readable by a screen reader', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    setTestView(tester, 400);
    await _pumpOnboarded(tester, db, systems);
    GoRouter.of(tester.element(find.byType(WheelScreen)))
        .push(AppRoutes.walkthroughAt(WalkthroughIds.extract));
    await tester.pumpAndSettle();
    final item = walkthroughSection(WalkthroughIds.extract)!.items.first;
    expect(
      find.bySemanticsLabel(RegExp(RegExp.escape(item.control))),
      findsWidgets,
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });
}
