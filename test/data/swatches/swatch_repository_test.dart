import 'dart:io';
import 'dart:typed_data';

import 'package:drift/backends.dart';
import 'package:drift/drift.dart' show OpeningDetails;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/export/export_labels.dart';
import 'package:pigmento/core/harmony/harmony_engine.dart';
import 'package:pigmento/core/model/swatch.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/data/settings/settings_repository.dart';
import 'package:pigmento/data/swatches/swatch_repository.dart';

import '../../helpers/collection_harness.dart';

/// The schema as shipped at version 3 (settings with haptics).
const _v3Schema = [
  'CREATE TABLE "app_settings" ("id" INTEGER NOT NULL DEFAULT 1, '
      '"active_system_id" TEXT NULL, '
      '"wheel_model" TEXT NOT NULL DEFAULT \'ryb\', '
      '"haptics_enabled" INTEGER NOT NULL DEFAULT 1 '
      'CHECK ("haptics_enabled" IN (0, 1)), '
      'PRIMARY KEY ("id"), CHECK (id = 1))',
  'CREATE TABLE "collections" ("system_id" TEXT NOT NULL, '
      '"base_set_id" TEXT NULL, PRIMARY KEY ("system_id"))',
  'CREATE TABLE "collection_changes" ("system_id" TEXT NOT NULL, '
      '"code" TEXT NOT NULL, "kind" TEXT NOT NULL, '
      'PRIMARY KEY ("system_id", "code"))',
  'CREATE TABLE "color_overrides" ("system_id" TEXT NOT NULL, '
      '"code" TEXT NOT NULL, "hex" TEXT NOT NULL, "source" TEXT NOT NULL, '
      'PRIMARY KEY ("system_id", "code"))',
];

/// The schema as shipped at version 4 (v3 plus the swatch tables).
final _v4Schema = [
  ..._v3Schema,
  'CREATE TABLE "swatches" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
      '"name" TEXT NOT NULL, "created_at" INTEGER NOT NULL, '
      '"updated_at" INTEGER NOT NULL, "system_id" TEXT NOT NULL, '
      '"source" TEXT NOT NULL, "harmony_type" TEXT NULL, '
      '"thumbnail" TEXT NULL)',
  'CREATE TABLE "swatch_entries" ("swatch_id" INTEGER NOT NULL, '
      '"position" INTEGER NOT NULL, "code" TEXT NOT NULL, '
      '"name" TEXT NOT NULL, "hex" TEXT NOT NULL, "original_hex" TEXT NULL, '
      '"note" TEXT NULL, "candidates" TEXT NOT NULL, '
      'PRIMARY KEY ("swatch_id", "position"))',
];

SwatchCandidate _cand(String code, double d) => SwatchCandidate(
  code: code,
  name: 'Pencil $code',
  hex: '#112233',
  deltaE: d,
);

SwatchEntry _entry(String code, {String? original, String? note}) =>
    SwatchEntry(
      code: code,
      name: 'Pencil $code',
      hex: '#${code.padLeft(6, '0').substring(0, 6)}',
      originalHex: original,
      note: note,
      candidates: [_cand(code, 0.5), _cand('9$code', 2.25), _cand('8$code', 7)],
    );

final _entries = [
  _entry('001', original: '#FFEEDD'),
  _entry('010', note: 'for shadows'),
  _entry('020', original: '#123456'),
];

final _jpeg = Uint8List.fromList([0xFF, 0xD8, 1, 2, 3, 0xFF, 0xD9]);

/// Every row of both swatch tables, as raw column maps.
Future<List<Map<String, Object?>>> _rawRows(AppDatabase db) async => [
  for (final r
      in await db.customSelect('SELECT * FROM swatches ORDER BY id').get())
    r.data,
  for (final r
      in await db
          .customSelect(
            'SELECT * FROM swatch_entries ORDER BY swatch_id, position',
          )
          .get())
    r.data,
];

void main() {
  late Directory dir;
  late AppDatabase db;
  late SwatchRepository repo;
  late DateTime now;

  setUp(() {
    now = DateTime(2026, 11, 30, 14, 5, 7, 345);
    dir = Directory.systemTemp.createTempSync('pigmento_swatches_');
    db = memoryDatabase();
    repo = SwatchRepository(db, directory: () async => dir, clock: () => now);
  });

  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  File thumbOf(int id) => File('${dir.path}/swatches/$id.jpg');

  Future<int> createPhoto({String name = 'Sky'}) => repo.create(
    name: name,
    systemId: supracolorId,
    source: SwatchSource.photo,
    entries: _entries,
    thumbnail: _jpeg,
  );

  test('create stores every field and the thumbnail file', () async {
    final id = await createPhoto();
    final s = (await repo.get(id))!;
    expect(s.name, 'Sky');
    expect(s.systemId, supracolorId);
    expect(s.source, SwatchSource.photo);
    expect(s.harmonyType, isNull);
    expect(s.createdAt, DateTime(2026, 11, 30, 14, 5, 7));
    expect(s.updatedAt, s.createdAt);
    expect(s.entries, _entries);
    expect(s.thumbnail, '$id.jpg');
    expect(thumbOf(id).readAsBytesSync(), _jpeg);
    expect((await repo.thumbnailFile(s))!.path, thumbOf(id).path);
  });

  test('harmony and picks swatches; no thumbnail', () async {
    final id = await repo.create(
      name: 'Triadic',
      systemId: supracolorId,
      source: SwatchSource.harmony,
      harmonyType: HarmonyType.triadic,
      entries: _entries,
    );
    final s = (await repo.get(id))!;
    expect(s.harmonyType, HarmonyType.triadic);
    expect(s.thumbnail, isNull);
    expect(await repo.thumbnailFile(s), isNull);
  });

  test('blank names are rejected', () async {
    expect(
      () => repo.create(
        name: '  ',
        systemId: supracolorId,
        source: SwatchSource.picks,
        entries: _entries,
      ),
      throwsArgumentError,
    );
    final id = await createPhoto();
    expect(() => repo.rename(id, ''), throwsArgumentError);
    expect((await repo.get(id))!.name, 'Sky');
  });

  test('the library is newest first', () async {
    final a = await createPhoto(name: 'A');
    now = now.add(const Duration(minutes: 1));
    final b = await createPhoto(name: 'B');
    now = now.add(const Duration(minutes: 1));
    final c = await createPhoto(name: 'C');
    final all = await repo.watchAll().first;
    expect([for (final s in all) s.id], [c, b, a]);
  });

  test('rename, reorder, swap and note', () async {
    final id = await createPhoto();
    now = now.add(const Duration(hours: 1));
    await repo.rename(id, '  Sky at dusk ');
    expect((await repo.get(id))!.name, 'Sky at dusk');
    expect((await repo.get(id))!.updatedAt, DateTime(2026, 11, 30, 15, 5, 7));

    await repo.moveEntry(id, 2, 0);
    expect(
      [for (final e in (await repo.get(id))!.entries) e.code],
      ['020', '001', '010'],
    );
    await repo.moveEntry(id, 0, 1);
    expect(
      [for (final e in (await repo.get(id))!.entries) e.code],
      ['001', '020', '010'],
    );

    final second = _entries[0].candidates[1];
    await repo.swapEntry(id, 0, second);
    final swapped = (await repo.get(id))!.entries[0];
    expect(swapped.code, second.code);
    expect(swapped.name, second.name);
    expect(swapped.hex, second.hex);
    expect(swapped.originalHex, '#FFEEDD');
    expect(swapped.candidates, _entries[0].candidates);

    await repo.setNote(id, 1, ' for shadows ');
    expect((await repo.get(id))!.entries[1].note, 'for shadows');
    await repo.setNote(id, 1, '   ');
    expect((await repo.get(id))!.entries[1].note, isNull);
  });

  test('delete entry and undo restores it in place', () async {
    final id = await createPhoto();
    final removed = await repo.deleteEntry(id, 1);
    expect(removed, _entries[1]);
    expect((await repo.get(id))!.entries, [_entries[0], _entries[2]]);
    await repo.restoreEntry(id, 1, removed);
    expect((await repo.get(id))!.entries, _entries);

    // Deleting every entry is allowed.
    for (var i = 0; i < 3; i++) {
      await repo.deleteEntry(id, 0);
    }
    expect((await repo.get(id))!.entries, isEmpty);
  });

  test('duplicate copies entries and the thumbnail', () async {
    final id = await createPhoto();
    await repo.setNote(id, 0, 'base');
    final copy = await repo.duplicate(id);
    expect(copy, isNot(id));
    final s = (await repo.get(copy))!;
    expect(s.name, 'Sky (copy)');
    expect(s.entries, (await repo.get(id))!.entries);
    expect(s.thumbnail, '$copy.jpg');
    expect(thumbOf(copy).readAsBytesSync(), _jpeg);
    // Its own file: deleting the original's file leaves the copy.
    thumbOf(id).deleteSync();
    expect(thumbOf(copy).existsSync(), isTrue);
  });

  test('delete, undo restores the same id, entries and thumbnail', () async {
    final id = await createPhoto();
    final before = await repo.get(id);
    final deleted = (await repo.delete(id))!;
    expect(await repo.get(id), isNull);
    expect(await repo.watchAll().first, isEmpty);
    // The file stays while the undo window is open.
    expect(thumbOf(id).existsSync(), isTrue);

    await repo.restore(deleted);
    expect(await repo.get(id), before);
    // Purging after an undo keeps the file.
    await repo.purgeThumbnail(deleted);
    expect(thumbOf(id).existsSync(), isTrue);
  });

  test('delete without undo removes the thumbnail once purged', () async {
    final id = await createPhoto();
    final deleted = (await repo.delete(id))!;
    await repo.purgeThumbnail(deleted);
    expect(thumbOf(id).existsSync(), isFalse);
    expect(await _rawRows(db), isEmpty);
  });

  test(
    'replace entries, then undo, gives the exact previous entries',
    () async {
      final id = await createPhoto();
      final previous = (await repo.get(id))!.entries;
      final rawBefore = await _rawRows(db);
      await repo.replaceEntries(id, [
        for (final e in previous)
          SwatchEntry(
            code: 'X${e.code}',
            name: 'Other',
            hex: '#000000',
            originalHex: e.originalHex,
            note: e.note,
            candidates: [_cand('X', 1)],
          ),
      ]);
      expect((await repo.get(id))!.entries.first.code, 'X001');
      await repo.replaceEntries(id, previous);
      expect((await repo.get(id))!.entries, previous);
      // Entry rows are byte-identical (only updated_at moved on).
      final rawAfter = await _rawRows(db);
      expect(rawAfter.skip(1), rawBefore.skip(1));
    },
  );

  test('collection changes never touch swatch rows', () async {
    final collections = CollectionRepository(db, testSystems());
    await collections.setBase(supracolorId, 'box-80');
    final id = await repo.create(
      name: 'Owned',
      systemId: supracolorId,
      source: SwatchSource.picks,
      entries: [_entry('001'), _entry('010')],
    );
    final before = await _rawRows(db);
    await collections.setOwned('001', false);
    await collections.setBase(supracolorId, 'box-40');
    await SettingsRepository(db).setWheelModel(WheelModel.oklch);
    expect(await _rawRows(db), before);
    expect((await repo.get(id))!.entries.first.code, '001');
  });

  test('watch emits edits', () async {
    final id = await createPhoto();
    final names = <String?>[];
    final sub = repo.watch(id).listen((s) => names.add(s?.name));
    await pumpEventQueue();
    await repo.rename(id, 'Renamed');
    await pumpEventQueue();
    await repo.delete(id);
    await pumpEventQueue();
    await sub.cancel();
    expect(names, ['Sky', 'Renamed', null]);
  });

  test('a malformed candidates row reads as no candidates', () async {
    final id = await createPhoto();
    await db.customStatement(
      "UPDATE swatch_entries SET candidates = '{not json' "
      'WHERE swatch_id = $id AND position = 1',
    );
    final all = await repo.watchAll().first;
    expect(all.single.entries[1].candidates, isEmpty);
    expect(all.single.entries[0].candidates, _entries[0].candidates);
  });

  test('out-of-range indices are rejected without a RangeError', () async {
    final id = await createPhoto();
    final rejected = throwsA(isA<SwatchEditError>());
    expect(() => repo.moveEntry(id, 0, 3), rejected);
    expect(() => repo.moveEntry(id, -1, 0), rejected);
    expect(() => repo.swapEntry(id, 3, _entries[0].candidates[1]), rejected);
    expect(() => repo.setNote(id, 5, 'x'), rejected);
    expect(() => repo.deleteEntry(id, 3), rejected);
    expect(() => repo.deleteEntry(id + 99, 0), rejected);
    await pumpEventQueue();
    expect((await repo.get(id))!.entries, _entries);
  });

  test('a failed create rolls back and deletes its thumbnail', () async {
    await db.customStatement(
      'CREATE TRIGGER fail_thumb BEFORE UPDATE OF thumbnail ON swatches '
      "BEGIN SELECT RAISE(ABORT, 'boom'); END",
    );
    await expectLater(createPhoto(), throwsA(anything));
    expect(await _rawRows(db), isEmpty);
    final folder = Directory('${dir.path}/swatches');
    expect(folder.listSync().where((f) => f.path.endsWith('.jpg')), isEmpty);
  });

  group('on disk', () {
    late File file;

    setUp(() => file = File('${dir.path}/pigmento.sqlite'));

    test('the library survives a restart', () async {
      var disk = AppDatabase(NativeDatabase(file));
      final id =
          await SwatchRepository(
            disk,
            directory: () async => dir,
            clock: () => now,
          ).create(
            name: 'Kept',
            systemId: supracolorId,
            source: SwatchSource.harmony,
            harmonyType: HarmonyType.square,
            entries: _entries,
            thumbnail: _jpeg,
          );
      final before = await SwatchRepository(
        disk,
        directory: () async => dir,
      ).get(id);
      await disk.close();

      disk = AppDatabase(NativeDatabase(file));
      final after = await SwatchRepository(
        disk,
        directory: () async => dir,
      ).get(id);
      expect(after, before);
      expect(after!.entries, _entries);
      expect(after.harmonyType, HarmonyType.square);
      expect(thumbOf(id).existsSync(), isTrue);
      await disk.close();
    });

    test('v3 database migrates to v8; settings and collection kept', () async {
      final v3 = NativeDatabase(
        file,
        setup: (raw) {
          for (final sql in _v3Schema) {
            raw.execute(sql);
          }
          raw.execute(
            "INSERT INTO app_settings "
            "(id, active_system_id, wheel_model, haptics_enabled) "
            "VALUES (1, '$supracolorId', 'oklch', 0)",
          );
          raw.execute(
            "INSERT INTO collections (system_id, base_set_id) "
            "VALUES ('$supracolorId', 'box-40')",
          );
          raw.execute(
            "INSERT INTO collection_changes (system_id, code, kind) "
            "VALUES ('$supracolorId', '001', 'removed')",
          );
          raw.execute('PRAGMA user_version = 3');
        },
      );
      await v3.ensureOpen(_NoMigrationUser(3));
      await v3.close();

      final disk = AppDatabase(NativeDatabase(file));
      final settings = SettingsRepository(disk);
      expect(await settings.wheelModel(), WheelModel.oklch);
      expect(await settings.hapticsEnabled(), isFalse);
      final collections = CollectionRepository(disk, testSystems());
      expect(await collections.activeSystemId(), supracolorId);
      final collection = (await collections.collection(supracolorId))!;
      expect(collection.baseSetId, 'box-40');
      expect(collection.removed, ['001']);
      final version = await disk
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(version.data.values.single, 8);

      // The new tables work.
      final swatches = SwatchRepository(disk, directory: () async => dir);
      final id = await swatches.create(
        name: 'After upgrade',
        systemId: supracolorId,
        source: SwatchSource.picks,
        entries: _entries,
      );
      expect((await swatches.get(id))!.entries, _entries);
      await disk.close();
    });

    test('v4 database migrates to v8; swatches and settings kept', () async {
      final created = DateTime(2026, 11, 30, 14, 5);
      final seconds = created.millisecondsSinceEpoch ~/ 1000;
      final v4 = NativeDatabase(
        file,
        setup: (raw) {
          for (final sql in _v4Schema) {
            raw.execute(sql);
          }
          raw.execute(
            "INSERT INTO app_settings "
            "(id, active_system_id, wheel_model, haptics_enabled) "
            "VALUES (1, '$supracolorId', 'oklch', 0)",
          );
          raw.execute(
            "INSERT INTO swatches (id, name, created_at, updated_at, "
            "system_id, source, harmony_type, thumbnail) VALUES "
            "(7, 'Old', $seconds, $seconds, '$supracolorId', 'photo', "
            "NULL, '7.jpg')",
          );
          raw.execute(
            "INSERT INTO swatch_entries (swatch_id, position, code, name, "
            "hex, original_hex, note, candidates) VALUES "
            "(7, 0, '001', 'White', '#FFFFFF', '#FAFAFA', 'n', '[]')",
          );
          raw.execute('PRAGMA user_version = 4');
        },
      );
      await v4.ensureOpen(_NoMigrationUser(4));
      await v4.close();

      final disk = AppDatabase(NativeDatabase(file));
      final settings = SettingsRepository(disk);
      expect(await settings.wheelModel(), WheelModel.oklch);
      expect(await settings.hapticsEnabled(), isFalse);
      expect(await settings.exportLabels(), defaultExportLabels);
      final swatch = (await SwatchRepository(
        disk,
        directory: () async => dir,
      ).get(7))!;
      expect(swatch.name, 'Old');
      expect(swatch.createdAt, created);
      expect(swatch.thumbnail, '7.jpg');
      expect(
        swatch.entries.single,
        const SwatchEntry(
          code: '001',
          name: 'White',
          hex: '#FFFFFF',
          originalHex: '#FAFAFA',
          note: 'n',
        ),
      );
      final version = await disk
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(version.data.values.single, 8);
      await settings.setExportLabels({ExportLabel.hex});
      expect(await settings.exportLabels(), {ExportLabel.hex});
      await disk.close();
    });
  });
}

/// Opens an executor without running drift migrations.
class _NoMigrationUser implements QueryExecutorUser {
  _NoMigrationUser(this.schemaVersion);

  @override
  final int schemaVersion;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}
