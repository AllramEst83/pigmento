import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/core/color/color_item_color.dart';
import 'package:pigmento/core/harmony/harmony_engine.dart';
import 'package:pigmento/core/matching/matcher.dart' as m;
import 'package:pigmento/core/model/swatch.dart';
import 'package:pigmento/core/wheel/wheel_layout.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/data/swatches/swatch_repository.dart';
import 'package:pigmento/features/extract/extract_controller.dart';
import 'package:pigmento/features/extract/thumbnail.dart';
import 'package:pigmento/features/pencils/collection_providers.dart';
import 'package:pigmento/features/swatches/save_swatch_dialog.dart';
import 'package:pigmento/features/swatches/swatch_builders.dart';
import 'package:pigmento/features/wheel/wheel_controller.dart';
import 'package:pigmento/features/wheel/wheel_geometry.dart';
import 'package:pigmento/features/wheel/wheel_haptics.dart';
import 'package:pigmento/features/wheel/wheel_screen.dart' show addToPicksLabel;

import '../helpers/collection_harness.dart';
import '../helpers/extract_harness.dart';
import '../helpers/palettes.dart';
import '../helpers/wheel_harness.dart';

const _square = ValueKey('wheel-square');
const _nameField = ValueKey('swatch-name-field');
const _nameSave = ValueKey('swatch-name-save');

Directory _tempDir() {
  final dir = Directory.systemTemp.createTempSync('pigmento_save_');
  addTearDown(() => dir.deleteSync(recursive: true));
  return dir;
}

Future<List<Swatch>> _all(WidgetTester tester, AppDatabase db, Directory dir) =>
    tester
        .runAsync(
          () =>
              SwatchRepository(db, directory: () async => dir).watchAll().first,
        )
        .then((v) => v!);

String _nameText(WidgetTester tester) =>
    tester.widget<TextField>(find.byKey(_nameField)).controller!.text;

bool _enabled(WidgetTester tester, Key key) =>
    tester.widget<ButtonStyleButton>(find.byKey(key)).onPressed != null;

final _dayTime = RegExp(r'^\d{1,2} [A-Z][a-z]{2} \d\d:\d\d$');

Offset _outerDotOnScreen(WidgetTester tester, ProviderContainer c, int i) {
  final layout = c.read(wheelLayoutProvider).value!;
  final g = WheelGeometry(layout, tester.getSize(find.byKey(_square)));
  return tester.getTopLeft(find.byKey(_square)) +
      g.rotate(g.outerDot(i).centre, c.read(wheelRotationProvider));
}

void main() {
  test('default names', () {
    final t = DateTime(2026, 11, 30, 14, 5);
    expect(defaultSwatchName(SwatchSource.photo, t), 'Photo 30 Nov 14:05');
    expect(
      defaultSwatchName(
        SwatchSource.harmony,
        t,
        harmonyType: HarmonyType.triadic,
      ),
      'Triadic 30 Nov 14:05',
    );
    expect(defaultSwatchName(SwatchSource.picks, t), 'Picks 30 Nov 14:05');
  });

  test('harmony entries: no-close-pencil slots get a note', () {
    // Three reds: a triadic of red has no close pencil for its slots.
    final palette = [
      item('R1', '#D02020'),
      item('R2', '#B01818'),
      item('R3', '#E04040'),
    ];
    final matcher = m.Matcher(palette);
    final result = harmony(
      palette.first.okLab.toOkLch(),
      HarmonyType.triadic,
      matcher,
    );
    final entries = entriesFromHarmony(result, matcher);
    expect(entries, hasLength(3));
    expect(entries.first.code, 'R1');
    expect(entries.first.note, isNull);
    expect(entries.first.originalHex, result.baseSlot.targetOkLch.toHex());
    for (final (i, slot) in result.slots.indexed) {
      final e = entries[i + 1];
      expect(slot.noClosePencil, isTrue);
      expect(e.note, noClosePencilNote);
      expect(e.originalHex, slot.targetOkLch.toHex());
      expect(e.code, slot.candidate!.item.code);
      expect(e.candidates, hasLength(3));
    }
  });

  testWidgets('save from Extract: 6 entries in strip order and a thumbnail', (
    tester,
  ) async {
    final dir = _tempDir();
    final db = memoryDatabase();
    final f = ExtractFakes(files: {'hote_view': fixtureBytes('hote_view')})
      ..extra = [swatchDirectoryProvider.overrideWithValue(() async => dir)];
    final c = await pumpExtract(tester, db, f);

    // No strip yet: no Save.
    expect(find.byKey(const ValueKey('extract-save')), findsNothing);

    f.source.nextPick = 'hote_view';
    await act(tester, c, () => tester.tap(find.text('Gallery').first));
    final view = c.read(extractViewProvider);
    expect(view.swatches, hasLength(6));
    expect(_enabled(tester, const ValueKey('extract-save')), isTrue);

    // The tap starts encoding the thumbnail (real async).
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const ValueKey('extract-save')));
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pumpAndSettle();
    expect(_nameText(tester), startsWith('Photo '));
    expect(_nameText(tester).substring(6), matches(_dayTime));

    // Blank name: Save disabled.
    await tester.enterText(find.byKey(_nameField), '   ');
    await tester.pump();
    expect(_enabled(tester, _nameSave), isFalse);
    await tester.enterText(find.byKey(_nameField), 'Town roofs');
    await tester.pump();
    await tester.tap(find.byKey(_nameSave));

    List<Swatch> saved = const [];
    for (var i = 0; i < 300 && saved.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
      saved = await _all(tester, db, dir);
    }
    expect(saved, hasLength(1));
    final s = saved.single;
    expect(s.name, 'Town roofs');
    expect(s.source, SwatchSource.photo);
    expect(s.systemId, supracolorId);
    expect(s.entries, hasLength(6));
    for (final (i, sw) in view.swatches.indexed) {
      final e = s.entries[i];
      expect(e.code, sw.pencil!.item.code);
      expect(e.hex, sw.pencil!.item.hex);
      expect(e.originalHex, sw.colors.first.shifted.toHex());
      expect(
        [for (final x in e.candidates) x.code],
        [for (final x in sw.candidates) x.item.code],
      );
      expect(e.candidates, hasLength(3));
    }

    // Its own thumbnail: at most thumbnailMaxLongSide px, no EXIF, not the last photo.
    expect(s.thumbnail, '${s.id}.jpg');
    final file = File('${dir.path}/swatches/${s.thumbnail}');
    final bytes = (await tester.runAsync(file.readAsBytes))!;
    final decoded = img.decodeJpg(bytes)!;
    expect(
      decoded.width > decoded.height ? decoded.width : decoded.height,
      lessThanOrEqualTo(thumbnailMaxLongSide),
    );
    expect(decoded.exif.isEmpty, isTrue);
    expect(bytes, isNot(f.store.photo));

    await tester.pumpAndSettle();
    expect(find.text('Saved “Town roofs”'), findsOneWidget);
  });

  testWidgets('save harmony: base plus slots, harmony type Triadic', (
    tester,
  ) async {
    final dir = _tempDir();
    final db = memoryDatabase();
    final c = await pumpWheel(
      tester,
      db,
      overrides: [swatchDirectoryProvider.overrideWithValue(() async => dir)],
    );
    // Harmony None: no button.
    expect(find.byKey(const ValueKey('harmony-save')), findsNothing);

    final layout = c.read(wheelLayoutProvider).value!;
    c.read(wheelRotationProvider.notifier).set(layout.rotationFor(10));
    c.read(wheelHarmonyTypeProvider.notifier).set(HarmonyType.triadic);
    await tester.pumpAndSettle();
    final result = c.read(wheelHarmonyProvider)!;

    await tester.tap(find.byKey(const ValueKey('harmony-save')));
    await tester.pumpAndSettle();
    expect(_nameText(tester), startsWith('Triadic '));
    expect(_nameText(tester).substring(8), matches(_dayTime));
    await tester.tap(find.byKey(_nameSave));
    await tester.pumpAndSettle();

    final s = (await _all(tester, db, dir)).single;
    expect(s.source, SwatchSource.harmony);
    expect(s.harmonyType, HarmonyType.triadic);
    expect(s.thumbnail, isNull);
    final slots = [result.baseSlot, ...result.slots];
    expect(s.entries, hasLength(slots.length));
    for (final (i, slot) in slots.indexed) {
      final e = s.entries[i];
      expect(e.code, slot.candidate!.item.code);
      expect(e.originalHex, slot.targetOkLch.toHex());
      expect(e.note, slot.noClosePencil ? noClosePencilNote : null);
      expect(e.candidates, hasLength(3));
    }
  });

  testWidgets('Picks tray: long-press adds chips in order, no duplicates, '
      'Save stores a picks swatch and clears the tray', (tester) async {
    final dir = _tempDir();
    final db = memoryDatabase();
    final haptics = RecordingHaptics();
    final c = await pumpWheel(
      tester,
      db,
      overrides: [
        swatchDirectoryProvider.overrideWithValue(() async => dir),
        wheelHapticsProvider.overrideWithValue(haptics),
      ],
    );
    // Tray empty: no Save.
    expect(find.byKey(const ValueKey('picks-save')), findsNothing);

    final layout = c.read(wheelLayoutProvider).value!;
    final rotation = c.read(wheelRotationProvider);
    final indices = [3, 20, 40];
    final codes = [for (final i in indices) layout.outer[i].item.code];
    for (final i in indices) {
      await tester.longPressAt(_outerDotOnScreen(tester, c, i));
      await tester.pumpAndSettle();
    }
    // Long-pressing never turns the wheel.
    expect(c.read(wheelRotationProvider), rotation);
    expect([for (final p in c.read(wheelPicksProvider)) p.code], codes);
    for (final code in codes) {
      expect(find.byKey(ValueKey('pick-$code')), findsOneWidget);
    }
    expect(haptics.picks, 3);

    // A pencil already in the tray is not added again.
    await tester.longPressAt(_outerDotOnScreen(tester, c, indices[1]));
    await tester.pumpAndSettle();
    expect(c.read(wheelPicksProvider), hasLength(3));
    expect(haptics.picks, 3);

    // Chips are removable.
    final remove = find.descendant(
      of: find.byKey(ValueKey('pick-${codes[1]}')),
      matching: find.byIcon(Icons.clear),
    );
    await tester.ensureVisible(remove);
    await tester.pumpAndSettle();
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(
      [for (final p in c.read(wheelPicksProvider)) p.code],
      [codes[0], codes[2]],
    );

    await tester.tap(find.byKey(const ValueKey('picks-save')));
    await tester.pumpAndSettle();
    expect(_nameText(tester), startsWith('Picks '));
    await tester.tap(find.byKey(_nameSave));
    await tester.pumpAndSettle();

    expect(c.read(wheelPicksProvider), isEmpty);
    expect(find.byKey(const ValueKey('picks-save')), findsNothing);
    final s = (await _all(tester, db, dir)).single;
    expect(s.source, SwatchSource.picks);
    expect([for (final e in s.entries) e.code], [codes[0], codes[2]]);
    for (final e in s.entries) {
      expect(e.originalHex, isNull);
      expect(e.candidates, hasLength(3));
      expect(e.candidates.first.code, e.code);
      expect(e.candidates.first.deltaE, 0);
    }
  });

  testWidgets('cancelling the dialog keeps the tray', (tester) async {
    final dir = _tempDir();
    final db = memoryDatabase();
    final c = await pumpWheel(
      tester,
      db,
      overrides: [swatchDirectoryProvider.overrideWithValue(() async => dir)],
    );
    await tester.longPressAt(_outerDotOnScreen(tester, c, 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('picks-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(c.read(wheelPicksProvider), hasLength(1));
    expect(await _all(tester, db, dir), isEmpty);
  });

  test('the outer ring is laid out', () {
    // Guards the indices the Picks test long-presses.
    final layout = WheelLayout.build(
      palette: supracolor80(),
      grouping: WheelGrouping.hueFamily,
      ringMode: RingMode.hue,
      model: WheelModel.ryb,
    );
    expect(layout.outer.length, greaterThan(40));
  });

  test('re-match recomputes the automatic note, keeps the user note', () {
    final palette = [item('R1', '#D02020'), item('G1', '#20A040')];
    SwatchEntry e(String hex, String? note) => SwatchEntry(
      code: 'X',
      name: 'X',
      hex: hex,
      originalHex: hex,
      note: note,
    );
    final out = rematchEntries([
      e('#D02020', noClosePencilNote), // now close: note cleared
      e('#2020D0', null), // far from both: note set
      e('#2020D0', 'for shadows'), // the user's own note stays
      e('#20A040', 'for shadows'),
    ], palette);
    expect(out[0].note, isNull);
    expect(out[1].note, noClosePencilNote);
    expect(out[2].note, 'for shadows');
    expect(out[3].note, 'for shadows');
  });

  testWidgets('the Picks tray empties when the active system changes', (
    tester,
  ) async {
    final dir = _tempDir();
    final db = memoryDatabase();
    final c = await pumpWheel(
      tester,
      db,
      overrides: [swatchDirectoryProvider.overrideWithValue(() async => dir)],
    );
    await tester.longPressAt(_outerDotOnScreen(tester, c, 5));
    await tester.pumpAndSettle();
    expect(c.read(wheelPicksProvider), hasLength(1));

    // Another box of the same system keeps the tray.
    await tester.runAsync(
      () => CollectionRepository(
        db,
        testSystems(),
      ).setBase(supracolorId, 'box-40'),
    );
    await tester.pumpAndSettle();
    expect(c.read(wheelPicksProvider), hasLength(1));

    await tester.runAsync(
      () => CollectionRepository(
        db,
        testSystems(),
      ).setBase(syntheticId, 'tin-15'),
    );
    for (
      var i = 0;
      i < 100 && c.read(activeSystemIdProvider).value != syntheticId;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(c.read(wheelPicksProvider), isEmpty);
    expect(find.byKey(const ValueKey('picks-save')), findsNothing);
  });

  testWidgets('the screen-reader action adds the selection to Picks', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final dir = _tempDir();
    final c = await pumpWheel(
      tester,
      memoryDatabase(),
      overrides: [swatchDirectoryProvider.overrideWithValue(() async => dir)],
    );
    final selected = c.read(wheelSelectionProvider)!.item;
    final node = tester.getSemantics(
      find.byKey(const ValueKey('wheel-semantics')),
    );
    node.owner!.performAction(
      node.id,
      SemanticsAction.customAction,
      CustomSemanticsAction.getIdentifier(
        const CustomSemanticsAction(label: addToPicksLabel),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      [for (final p in c.read(wheelPicksProvider)) p.code],
      [selected.code],
    );
    handle.dispose();
  });

  testWidgets('a failed save shows a snackbar and keeps the Picks tray', (
    tester,
  ) async {
    final dir = _tempDir();
    final db = memoryDatabase();
    final c = await pumpWheel(
      tester,
      db,
      overrides: [
        swatchDirectoryProvider.overrideWithValue(() async => dir),
        swatchRepositoryProvider.overrideWith(
          (ref) => _FailingRepository(db, dir),
        ),
      ],
    );
    await tester.longPressAt(_outerDotOnScreen(tester, c, 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('picks-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_nameSave));
    await tester.pumpAndSettle();
    expect(find.text(saveFailedMessage), findsOneWidget);
    expect(c.read(wheelPicksProvider), hasLength(1));
    expect(await _all(tester, db, dir), isEmpty);
  });

  testWidgets('a photo save that fails leaves no row and no .jpg; a failed '
      'thumbnail still saves', (tester) async {
    final dir = _tempDir();
    final db = memoryDatabase();
    var failThumbnail = false;
    final f = ExtractFakes(files: {'hote_view': fixtureBytes('hote_view')})
      ..extra = [
        swatchDirectoryProvider.overrideWithValue(() async => dir),
        thumbnailEncoderProvider.overrideWithValue(
          (image) => failThumbnail
              ? Future.error(StateError('no pixels'))
              : encodeThumbnail(image),
        ),
      ];
    final c = await pumpExtract(tester, db, f);
    f.source.nextPick = 'hote_view';
    await act(tester, c, () => tester.tap(find.text('Gallery').first));
    // The thumbnail is written, then the row update fails: rolled back.
    await tester.runAsync(
      () => db.customStatement(
        'CREATE TRIGGER fail_thumb BEFORE UPDATE OF thumbnail ON swatches '
        "BEGIN SELECT RAISE(ABORT, 'boom'); END",
      ),
    );

    Future<void> saveAndWait(Finder expected) async {
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const ValueKey('extract-save')));
        await Future<void>.delayed(const Duration(milliseconds: 10));
      });
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_nameSave));
      for (var i = 0; i < 300 && expected.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      expect(expected, findsOneWidget);
    }

    await saveAndWait(find.text(saveFailedMessage));
    expect(await _all(tester, db, dir), isEmpty);
    final folder = Directory('${dir.path}/swatches');
    final jpgs = (await tester.runAsync(
      () async => folder.existsSync()
          ? folder.listSync().where((e) => e.path.endsWith('.jpg')).toList()
          : <FileSystemEntity>[],
    ))!;
    expect(jpgs, isEmpty);

    // A thumbnail that cannot be made: the swatch saves without one.
    await tester.runAsync(() => db.customStatement('DROP TRIGGER fail_thumb'));
    failThumbnail = true;
    // Let the failure snackbar go; it covers the Save button.
    ScaffoldMessenger.of(
      tester.element(find.byKey(const ValueKey('extract-save'))),
    ).removeCurrentSnackBar();
    await tester.pumpAndSettle();
    await saveAndWait(find.textContaining('Saved “Photo '));
    final saved = (await _all(tester, db, dir)).single;
    expect(saved.thumbnail, isNull);
    expect(saved.entries, hasLength(6));
  });
}

/// A swatch repository whose saves always fail.
class _FailingRepository extends SwatchRepository {
  _FailingRepository(super.db, Directory dir)
    : super(directory: () async => dir);

  @override
  Future<int> create({
    required String name,
    required String systemId,
    required SwatchSource source,
    HarmonyType? harmonyType,
    required List<SwatchEntry> entries,
    Uint8List? thumbnail,
  }) => Future.error(StateError('disk full'));
}
