import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/app/routes.dart';
import 'package:pigmento/core/harmony/harmony_engine.dart' show HarmonyType;
import 'package:pigmento/core/model/color_system.dart';
import 'package:pigmento/core/model/swatch.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/data/swatches/swatch_repository.dart';
import 'package:pigmento/features/pencils/collection_providers.dart';
import 'package:pigmento/features/swatches/swatch_detail_screen.dart';
import 'package:pigmento/features/swatches/swatches_screen.dart';
import 'package:pigmento/ui/components/empty_state.dart';
import 'package:pigmento/ui/theme.dart';
import 'package:pigmento/ui/themes/graphite_dark.dart';

import '../helpers/collection_harness.dart';
import '../helpers/palettes.dart';

ColorItem _item(String code) =>
    supracolorSystem.items.firstWhere((i) => i.code == code);

SwatchCandidate _cand(String code, double d) {
  final i = _item(code);
  return SwatchCandidate(code: i.code, name: i.name, hex: i.hex, deltaE: d);
}

/// An entry for Supracolor [code] with candidates [code], then [others].
SwatchEntry _entry(
  String code, {
  String? original,
  List<String> others = const ['005', '030'],
}) {
  final i = _item(code);
  return SwatchEntry(
    code: i.code,
    name: i.name,
    hex: i.hex,
    originalHex: original,
    candidates: [
      _cand(code, 0),
      for (final (n, o) in others.indexed) _cand(o, 3.5 + n),
    ],
  );
}

class _Seed {
  _Seed(this.db, this.dir);

  final AppDatabase db;
  final Directory dir;
  var _minutes = 0;

  SwatchRepository get repo => _repoAt(_minutes);

  SwatchRepository _repoAt(int minute) => SwatchRepository(
    db,
    directory: () async => dir,
    clock: () => DateTime(2026, 11, 30, 14, minute),
  );

  Future<int> add(
    String name,
    SwatchSource source,
    List<SwatchEntry> entries, {
    String systemId = supracolorId,
    HarmonyType? harmonyType,
    Uint8List? thumbnail,
  }) => _repoAt(_minutes++).create(
    name: name,
    systemId: systemId,
    source: source,
    harmonyType: harmonyType,
    entries: entries,
    thumbnail: thumbnail,
  );
}

/// Seeds a Supracolor box-12 collection (owns 001, 005, 009, 030, 049, 070,
/// 090, 120, 140, 160, 220, 240), runs [seed] and pumps the Swatches tab in
/// a router.
Future<(ProviderContainer, _Seed, GoRouter)> _pump(
  WidgetTester tester, {
  Future<void> Function(_Seed seed)? seed,
  double width = 400,
}) async {
  setTestView(tester, width, height: 1000);
  final db = memoryDatabase();
  final dir = Directory.systemTemp.createTempSync('pigmento_lib_');
  addTearDown(() => dir.deleteSync(recursive: true));
  final s = _Seed(db, dir);
  await tester.runAsync(() async {
    await CollectionRepository(
      db,
      testSystems(),
    ).setBase(supracolorId, 'box-12');
    await seed?.call(s);
  });
  addTearDown(() => tearDownApp(tester, db));
  final router = GoRouter(
    initialLocation: AppRoutes.swatches,
    routes: [
      GoRoute(
        path: AppRoutes.swatches,
        builder: (_, _) => const Scaffold(body: SwatchesScreen()),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, state) => SwatchDetailScreen(
              id: int.tryParse(state.pathParameters['id']!),
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.extract,
        builder: (_, _) => const Scaffold(body: Text('Extract page')),
      ),
      GoRoute(
        path: AppRoutes.wheel,
        builder: (_, _) => const Scaffold(body: Text('Wheel page')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...collectionOverrides(db, testSystems()),
        swatchDirectoryProvider.overrideWithValue(() async => dir),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(graphiteDark),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  final c = ProviderScope.containerOf(
    tester.element(find.byType(Navigator).first),
  );
  return (c, s, router);
}

/// The three-swatch library: newest is Picks, then Harmony, then Photo.
Future<void> _three(_Seed s) async {
  await s.add('Sky study', SwatchSource.photo, [
    _entry('120', original: '#2A1B5A'),
    _entry('001', original: '#FAFAFA'),
  ]);
  await s.add('Triadic leaves', SwatchSource.harmony, [
    _entry('070', original: '#DB1F26'),
    _entry('249', original: '#9D8E25'),
  ], harmonyType: HarmonyType.triadic);
  await s.add('Picks evening', SwatchSource.picks, [_entry('009')]);
}

final _cards = find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('swatch-card-'),
);

/// Names of the shown cards, top-left first.
List<String> _shownNames(WidgetTester tester) {
  final names = ['Sky study', 'Triadic leaves', 'Picks evening'];
  final shown = [
    for (final n in names)
      if (find.text(n).evaluate().isNotEmpty) n,
  ];
  // Reading order: row by row, left to right.
  shown.sort((a, b) {
    Offset at(String n) => tester.getTopLeft(
      find.ancestor(of: find.text(n), matching: find.byType(Card)),
    );
    final pa = at(a);
    final pb = at(b);
    final byRow = pa.dy.compareTo(pb.dy);
    return byRow != 0 ? byRow : pa.dx.compareTo(pb.dx);
  });
  return shown;
}

Future<Swatch> _read(WidgetTester tester, _Seed s, int id) async =>
    (await tester.runAsync(() => s.repo.get(id)))!;

Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const ValueKey('swatch-search')), text);
  await tester.pumpAndSettle();
}

Future<void> _filter(WidgetTester tester, SwatchFilter f) async {
  final chip = find.byKey(ValueKey('filter-${f.name}'));
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

Future<void> _menu(WidgetTester tester, int index, String action) async {
  await tester.tap(find.byKey(ValueKey('entry-menu-$index')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(action).last);
  await tester.pumpAndSettle();
}

List<String> _codes(Swatch s) => [for (final e in s.entries) e.code];

void main() {
  testWidgets('empty library points to Extract and Wheel', (tester) async {
    await _pump(tester);
    expect(find.text('No swatches yet'), findsOneWidget);
    await tester.tap(find.text('Wheel'));
    await tester.pumpAndSettle();
    expect(find.text('Wheel page'), findsOneWidget);
  });

  testWidgets('library: newest first, with date, count and badge', (
    tester,
  ) async {
    await _pump(tester, seed: _three);
    expect(_shownNames(tester), [
      'Picks evening',
      'Triadic leaves',
      'Sky study',
    ]);
    expect(find.text('30 Nov 2026 · 2 colours'), findsNWidgets(2));
    expect(find.text('30 Nov 2026 · 1 colour'), findsOneWidget);
    // Only the harmony holds a pencil (249) outside box 12.
    final badge = find.byKey(const ValueKey('not-owned-badge'));
    expect(badge, findsOneWidget);
    expect(
      find.ancestor(
        of: badge,
        matching: find.byKey(const ValueKey('swatch-card-2')),
      ),
      findsOneWidget,
    );
    expect(_cards, findsNWidgets(3));
  });

  testWidgets('library grid is at most 320 dp per card', (tester) async {
    await _pump(tester, seed: _three, width: 1000);
    final w = tester.getSize(find.byKey(const ValueKey('swatch-card-1'))).width;
    expect(w, lessThanOrEqualTo(swatchCardMaxWidth));
    // Wide windows: the list pane (two cards a row) beside the detail pane.
    final ys = {
      // Newest first: 3 and 2 share the first row.
      for (final id in [3, 2])
        tester.getTopLeft(find.byKey(ValueKey('swatch-card-$id'))).dy,
    };
    expect(ys, hasLength(1));
    expect(find.text(selectSwatchText), findsOneWidget);
  });

  testWidgets('search by name, entry code and entry name', (tester) async {
    await _pump(tester, seed: _three);
    await _search(tester, 'SKY');
    expect(_shownNames(tester), ['Sky study']);
    await _search(tester, '120');
    expect(_shownNames(tester), ['Sky study']);
    await _search(tester, 'olive');
    expect(_shownNames(tester), ['Triadic leaves']);
    await _search(tester, 'nothing like this');
    expect(find.text(noMatchesText), findsOneWidget);
  });

  testWidgets('filters narrow the list and combine with search', (
    tester,
  ) async {
    await _pump(tester, seed: _three);
    await _filter(tester, SwatchFilter.photo);
    expect(_shownNames(tester), ['Sky study']);
    await _filter(tester, SwatchFilter.harmony);
    expect(_shownNames(tester), ['Triadic leaves']);
    await _filter(tester, SwatchFilter.picks);
    expect(_shownNames(tester), ['Picks evening']);
    await _filter(tester, SwatchFilter.notOwned);
    expect(_shownNames(tester), ['Triadic leaves']);
    await _search(tester, 'sky');
    expect(find.text(noMatchesText), findsOneWidget);
    await _filter(tester, SwatchFilter.all);
    expect(_shownNames(tester), ['Sky study']);
  });

  testWidgets('detail: reorder by menu and by drag', (tester) async {
    final (_, s, _) = await _pump(
      tester,
      seed: (s) => s.add('Row', SwatchSource.picks, [
        _entry('001'),
        _entry('005'),
        _entry('009'),
      ]),
    );
    await tester.tap(find.text('Row'));
    await tester.pumpAndSettle();
    expect(find.byType(SwatchDetailScreen), findsOneWidget);

    await _menu(tester, 2, 'Move up');
    expect(_codes(await _read(tester, s, 1)), ['001', '009', '005']);
    await tester.pumpAndSettle();
    await _menu(tester, 0, 'Move down');
    expect(_codes(await _read(tester, s, 1)), ['009', '001', '005']);
    await tester.pumpAndSettle();

    // Drag entry 3 to the top.
    final handles = find.byIcon(Icons.drag_indicator);
    final from = tester.getCenter(handles.at(2));
    final to = tester.getCenter(handles.at(0));
    final g = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 1; i <= 10; i++) {
      await g.moveTo(Offset.lerp(from, to - const Offset(0, 30), i / 10)!);
      await tester.pump(const Duration(milliseconds: 30));
    }
    await g.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // Shown in the new order at once, before the database answers.
    double y(String code) =>
        tester.getTopLeft(find.textContaining('$code ')).dy;
    expect(y('005'), lessThan(y('009')));
    expect(y('009'), lessThan(y('001')));
    await tester.pumpAndSettle();
    expect(_codes(await _read(tester, s, 1)), ['005', '009', '001']);
    expect(y('005'), lessThan(y('009')));
    expect(y('009'), lessThan(y('001')));
  });

  testWidgets('detail: swap, note, delete entry with undo, rename', (
    tester,
  ) async {
    final (_, s, _) = await _pump(
      tester,
      seed: (s) => s.add('Edit me', SwatchSource.photo, [
        _entry('120', original: '#2A1B5A', others: ['140', '160']),
        _entry('001'),
      ]),
    );
    await tester.tap(find.text('Edit me'));
    await tester.pumpAndSettle();

    // Swap to candidate 2.
    await tester.tap(find.text('120 Violet'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('swap-candidate-2')));
    await tester.pumpAndSettle();
    var e = (await _read(tester, s, 1)).entries.first;
    expect(e.code, '140');
    expect(e.name, _item('140').name);
    expect(e.hex, _item('140').hex);
    expect(e.originalHex, '#2A1B5A');
    await tester.pumpAndSettle();

    // Note.
    await _menu(tester, 0, 'Add note');
    await tester.enterText(
      find.byKey(const ValueKey('note-field')),
      'for shadows',
    );
    await tester.tap(find.byKey(const ValueKey('note-save')));
    await tester.pumpAndSettle();
    expect((await _read(tester, s, 1)).entries.first.note, 'for shadows');
    await tester.pumpAndSettle();
    expect(find.text('for shadows'), findsOneWidget);

    // Delete an entry, then undo.
    final before = (await _read(tester, s, 1)).entries;
    await _menu(tester, 1, 'Delete');
    expect(_codes(await _read(tester, s, 1)), ['140']);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect((await _read(tester, s, 1)).entries, before);
    await tester.pumpAndSettle();

    // Deleting the last entries leaves an empty swatch.
    await _menu(tester, 1, 'Delete');
    await tester.pumpAndSettle();
    await _menu(tester, 0, 'Delete');
    await tester.pumpAndSettle();
    expect(find.text(emptySwatchText), findsOneWidget);

    // Rename: blank is rejected.
    await tester.tap(find.byKey(const ValueKey('swatch-title')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('swatch-name-field')),
      ' ',
    );
    await tester.pump();
    expect(
      tester
          .widget<ButtonStyleButton>(
            find.byKey(const ValueKey('swatch-name-save')),
          )
          .onPressed,
      isNull,
    );
    await tester.enterText(
      find.byKey(const ValueKey('swatch-name-field')),
      'Renamed',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('swatch-name-save')));
    await tester.pumpAndSettle();
    expect((await _read(tester, s, 1)).name, 'Renamed');
    await tester.pumpAndSettle();
    expect(find.text('Renamed'), findsOneWidget);
  });

  testWidgets('duplicate goes to the copy without a loading flash', (
    tester,
  ) async {
    await _pump(
      tester,
      seed: (s) => s.add('Original', SwatchSource.picks, [_entry('009')]),
    );
    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('swatch-duplicate')));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byType(SkeletonList), findsNothing);
    }
    await tester.pumpAndSettle();
    expect(find.text('Original (copy)'), findsOneWidget);
  });

  testWidgets('duplicate opens the copy; delete with undo keeps the id', (
    tester,
  ) async {
    final (_, s, router) = await _pump(
      tester,
      seed: (s) => s.add('Original', SwatchSource.picks, [_entry('009')]),
    );
    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('swatch-duplicate')));
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      AppRoutes.swatch(2),
    );
    expect(find.text('Original (copy)'), findsOneWidget);
    expect(
      (await _read(tester, s, 2)).entries,
      (await _read(tester, s, 1)).entries,
    );

    final before = await _read(tester, s, 2);
    await tester.tap(find.byKey(const ValueKey('swatch-delete')));
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      AppRoutes.swatches,
    );
    expect(find.text('Original (copy)'), findsNothing);
    expect(await tester.runAsync(() => s.repo.get(2)), isNull);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await _read(tester, s, 2), before);
    expect(find.text('Original (copy)'), findsOneWidget);
  });

  for (final undo in [false, true]) {
    testWidgets('delete ${undo ? 'with' : 'without'} undo '
        '${undo ? 'keeps' : 'purges'} the thumbnail', (tester) async {
      final (_, s, _) = await _pump(
        tester,
        seed: (s) => s.add('Photo one', SwatchSource.photo, [
          _entry('001'),
        ], thumbnail: Uint8List.fromList([0xFF, 0xD8, 1, 2, 0xFF, 0xD9])),
      );
      final file = File('${s.dir.path}/swatches/1.jpg');
      expect(file.existsSync(), isTrue);
      await tester.tap(find.text('Photo one'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('swatch-delete')));
      await tester.pumpAndSettle();
      expect(find.text('Photo one'), findsNothing);
      // The file stays while Undo is on offer.
      expect(file.existsSync(), isTrue);
      if (undo) {
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
      } else {
        // Let the snackbar expire.
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.text('Undo'), findsNothing);
      }
      for (var i = 0; i < 100 && file.existsSync() != undo; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      // Give a wrongful purge the chance to happen.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      expect(file.existsSync(), undo);
      if (undo) expect(find.text('Photo one'), findsOneWidget);
    });
  }

  testWidgets('snapshot: removing an owned pencil leaves the rows unchanged '
      'and flags the entry', (tester) async {
    final (c, s, _) = await _pump(
      tester,
      seed: (s) => s.add('Kept', SwatchSource.photo, [
        _entry('120', original: '#2A1B5A'),
        _entry('001'),
      ]),
    );
    Future<List<Map<String, Object?>>> raw() async => (await tester.runAsync(
      () async => [
        for (final r in await s.db.customSelect('SELECT * FROM swatches').get())
          r.data,
        for (final r
            in await s.db
                .customSelect('SELECT * FROM swatch_entries ORDER BY position')
                .get())
          r.data,
      ],
    ))!;

    await tester.tap(find.text('Kept'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('entry-not-owned-0')), findsNothing);
    final before = await raw();

    await tester.runAsync(
      () => CollectionRepository(s.db, testSystems()).setOwned('120', false),
    );
    for (
      var i = 0;
      i < 100 &&
          (c.read(activePaletteProvider).value ?? const []).any(
            (p) => p.code == '120',
          );
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(await raw(), before);
    expect(find.byKey(const ValueKey('entry-not-owned-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('entry-not-owned-1')), findsNothing);
  });

  testWidgets('re-match, then undo restores the exact entries', (tester) async {
    final (c, s, _) = await _pump(
      tester,
      seed: (s) => s.add('Olives', SwatchSource.photo, [
        _entry('249', original: '#9D8E25'),
        _entry('159'),
        _entry('001', original: '#FAFAFA'),
      ]),
    );
    final previous = (await _read(tester, s, 1)).entries;
    await tester.tap(find.text('Olives'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('entry-not-owned-0')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('swatch-rematch')));
    await tester.pumpAndSettle();
    final owned = {
      for (final p in c.read(activePaletteProvider).value!) p.code,
    };
    final rematched = (await _read(tester, s, 1)).entries;
    expect(rematched, hasLength(3));
    for (final (i, e) in rematched.indexed) {
      expect(owned, contains(e.code));
      expect(e.originalHex, previous[i].originalHex);
      expect(e.candidates, hasLength(3));
      expect(e.candidates.first.code, e.code);
    }
    // White stays white; the olive moves to an owned pencil.
    expect(rematched[2].code, '001');
    expect(rematched[0].code, isNot('249'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('entry-not-owned-0')), findsNothing);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect((await _read(tester, s, 1)).entries, previous);
  });

  testWidgets('detail: paper hero, Re-match inside the not-owned banner, '
      'inline swap row, Export filled', (tester) async {
    await _pump(
      tester,
      seed: (s) => s.add('Olives', SwatchSource.photo, [
        _entry('249', original: '#9D8E25', others: ['159']),
        _entry('001'),
      ]),
    );
    await tester.tap(find.text('Olives'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('paper-hero')), findsOneWidget);
    final banner = find.byKey(const ValueKey('not-owned-banner'));
    expect(banner, findsOneWidget);
    expect(
      find.descendant(
        of: banner,
        matching: find.byKey(const ValueKey('swatch-rematch')),
      ),
      findsOneWidget,
    );
    expect(
      tester.widget(find.byKey(const ValueKey('swatch-export'))),
      isA<FilledButton>(),
    );
    expect(find.byKey(const ValueKey('swap-row')), findsNothing);
    await tester.tap(find.text('249 ${_item('249').name}'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('swap-row')), findsOneWidget);
    expect(find.byKey(const ValueKey('swap-candidate-1')), findsOneWidget);
  });

  testWidgets('re-match is disabled for another system', (tester) async {
    await _pump(
      tester,
      seed: (s) => s.add('Foreign', SwatchSource.picks, [
        const SwatchEntry(code: 'X1', name: 'Other', hex: '#123456'),
      ], systemId: syntheticId),
    );
    // Another system's codes are never flagged.
    expect(find.byKey(const ValueKey('not-owned-badge')), findsNothing);
    await tester.tap(find.text('Foreign'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ButtonStyleButton>(
            find.byKey(const ValueKey('swatch-rematch')),
          )
          .onPressed,
      isNull,
    );
    expect(find.text('Made with ${syntheticSystem.name}'), findsOneWidget);
    expect(find.byKey(const ValueKey('entry-not-owned-0')), findsNothing);
  });

  testWidgets('entry actions are at least 48 dp', (tester) async {
    await _pump(
      tester,
      seed: (s) => s.add('Sizes', SwatchSource.picks, [_entry('001')]),
    );
    await tester.tap(find.text('Sizes'));
    await tester.pumpAndSettle();
    for (final f in [
      find.byKey(const ValueKey('entry-menu-0')),
      find
          .ancestor(
            of: find.byIcon(Icons.drag_indicator),
            matching: find.byType(SizedBox),
          )
          .first,
      find.byKey(const ValueKey('swatch-duplicate')),
      find.byKey(const ValueKey('swatch-delete')),
      find.byKey(const ValueKey('swatch-title')),
    ]) {
      final size = tester.getSize(f);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });
}
