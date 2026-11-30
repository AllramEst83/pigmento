import 'dart:io';

import 'package:drift/backends.dart';
import 'package:drift/drift.dart' show OpeningDetails;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/export/export_labels.dart';
import 'package:pigmento/core/export/pdf_page_size.dart';
import 'package:pigmento/core/harmony/harmony_engine.dart' show WheelModel;
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/data/settings/settings_repository.dart';

import '../../helpers/collection_harness.dart';

/// The schema as shipped at version 2: v1 plus the wheel model.
final _v2Schema = [
  'CREATE TABLE "app_settings" ("id" INTEGER NOT NULL DEFAULT 1, '
      '"active_system_id" TEXT NULL, '
      '"wheel_model" TEXT NOT NULL DEFAULT \'ryb\', '
      'PRIMARY KEY ("id"), CHECK (id = 1))',
  ..._v1Schema.skip(1),
];

/// The schema as shipped at version 1.
const _v1Schema = [
  'CREATE TABLE "app_settings" ("id" INTEGER NOT NULL DEFAULT 1, '
      '"active_system_id" TEXT NULL, PRIMARY KEY ("id"), CHECK (id = 1))',
  'CREATE TABLE "collections" ("system_id" TEXT NOT NULL, '
      '"base_set_id" TEXT NULL, PRIMARY KEY ("system_id"))',
  'CREATE TABLE "collection_changes" ("system_id" TEXT NOT NULL, '
      '"code" TEXT NOT NULL, "kind" TEXT NOT NULL, '
      'PRIMARY KEY ("system_id", "code"))',
  'CREATE TABLE "color_overrides" ("system_id" TEXT NOT NULL, '
      '"code" TEXT NOT NULL, "hex" TEXT NOT NULL, "source" TEXT NOT NULL, '
      'PRIMARY KEY ("system_id", "code"))',
];

void main() {
  test('schema version is 8', () async {
    final db = memoryDatabase();
    expect(db.schemaVersion, 8);
    await db.close();
  });

  test('defaults to RYB with no settings row', () async {
    final db = memoryDatabase();
    final repo = SettingsRepository(db);
    expect(await repo.wheelModel(), WheelModel.ryb);
    expect(await repo.watchWheelModel().first, WheelModel.ryb);
    await db.close();
  });

  test('persists the wheel model without touching the collection', () async {
    final db = memoryDatabase();
    final settings = SettingsRepository(db);
    final collections = CollectionRepository(db, testSystems());
    await collections.setBase(supracolorId, 'box-80');

    await settings.setWheelModel(WheelModel.oklch);
    expect(await settings.wheelModel(), WheelModel.oklch);
    expect(await collections.activeSystemId(), supracolorId);

    // Changing the box must not reset the wheel model.
    await collections.setBase(supracolorId, 'box-40');
    expect(await settings.wheelModel(), WheelModel.oklch);

    await settings.setWheelModel(WheelModel.ryb);
    expect(await settings.wheelModel(), WheelModel.ryb);
    await db.close();
  });

  test('setting the model before onboarding creates the row', () async {
    final db = memoryDatabase();
    final settings = SettingsRepository(db);
    await settings.setWheelModel(WheelModel.oklch);
    expect(await settings.wheelModel(), WheelModel.oklch);
    expect(
      await CollectionRepository(db, testSystems()).activeSystemId(),
      isNull,
    );
    await db.close();
  });

  test('haptics default on with no settings row', () async {
    final db = memoryDatabase();
    final repo = SettingsRepository(db);
    expect(await repo.hapticsEnabled(), isTrue);
    expect(await repo.watchHapticsEnabled().first, isTrue);
    await db.close();
  });

  test('persists haptics without touching other settings', () async {
    final db = memoryDatabase();
    final settings = SettingsRepository(db);
    final collections = CollectionRepository(db, testSystems());
    await collections.setBase(supracolorId, 'box-80');
    await settings.setWheelModel(WheelModel.oklch);

    await settings.setHapticsEnabled(false);
    expect(await settings.hapticsEnabled(), isFalse);
    expect(await settings.wheelModel(), WheelModel.oklch);
    expect(await collections.activeSystemId(), supracolorId);

    await settings.setWheelModel(WheelModel.ryb);
    expect(await settings.hapticsEnabled(), isFalse);

    final seen = <bool>[];
    final sub = settings.watchHapticsEnabled().listen(seen.add);
    await pumpEventQueue();
    await settings.setHapticsEnabled(true);
    await pumpEventQueue();
    await sub.cancel();
    expect(seen, [false, true]);
    await db.close();
  });

  test('watch emits changes', () async {
    final db = memoryDatabase();
    final settings = SettingsRepository(db);
    final seen = <WheelModel>[];
    final sub = settings.watchWheelModel().listen(seen.add);
    await pumpEventQueue();
    await settings.setWheelModel(WheelModel.oklch);
    await pumpEventQueue();
    await sub.cancel();
    expect(seen, [WheelModel.ryb, WheelModel.oklch]);
    await db.close();
  });

  test(
    'export labels default to the pen number with no settings row',
    () async {
      final db = memoryDatabase();
      final repo = SettingsRepository(db);
      expect(await repo.exportLabels(), {ExportLabel.number});
      expect(await repo.watchExportLabels().first, {ExportLabel.number});
      await db.close();
    },
  );

  test('persists export labels without touching other settings', () async {
    final db = memoryDatabase();
    final settings = SettingsRepository(db);
    await settings.setWheelModel(WheelModel.oklch);
    await settings.setHapticsEnabled(false);

    final seen = <Set<ExportLabel>>[];
    final sub = settings.watchExportLabels().listen(seen.add);
    await pumpEventQueue();
    await settings.setExportLabels({ExportLabel.name, ExportLabel.hex});
    await pumpEventQueue();
    await settings.setExportLabels({});
    await pumpEventQueue();
    await sub.cancel();

    expect(seen, [
      {ExportLabel.number},
      {ExportLabel.name, ExportLabel.hex},
      <ExportLabel>{},
    ]);
    expect(await settings.exportLabels(), isEmpty);
    expect(await settings.wheelModel(), WheelModel.oklch);
    expect(await settings.hapticsEnabled(), isFalse);
    await db.close();
  });

  test('PDF page size defaults to A4 with no settings row', () async {
    final db = memoryDatabase();
    final repo = SettingsRepository(db);
    expect(await repo.pdfPageSize(), PdfPageSize.a4);
    expect(await repo.watchPdfPageSize().first, PdfPageSize.a4);
    await db.close();
  });

  test('persists the PDF page size without touching other settings', () async {
    final db = memoryDatabase();
    final settings = SettingsRepository(db);
    await settings.setWheelModel(WheelModel.oklch);
    await settings.setExportLabels({ExportLabel.hex});

    final seen = <PdfPageSize>[];
    final sub = settings.watchPdfPageSize().listen(seen.add);
    await pumpEventQueue();
    await settings.setPdfPageSize(PdfPageSize.a5);
    await pumpEventQueue();
    await sub.cancel();

    expect(seen, [PdfPageSize.a4, PdfPageSize.a5]);
    expect(await settings.pdfPageSize(), PdfPageSize.a5);
    expect(await settings.wheelModel(), WheelModel.oklch);
    expect(await settings.exportLabels(), {ExportLabel.hex});
    await db.close();
  });

  test('the walkthrough is not shown yet with no settings row', () async {
    final db = memoryDatabase();
    expect(await SettingsRepository(db).walkthroughShown(), isFalse);
    await db.close();
  });

  test('a fresh onboarding row starts with the walkthrough not shown, and '
      'the flag persists without touching other settings', () async {
    final db = memoryDatabase();
    final settings = SettingsRepository(db);
    await CollectionRepository(
      db,
      testSystems(),
    ).setBase(supracolorId, 'box-80');
    await settings.setHapticsEnabled(false);
    expect(await settings.walkthroughShown(), isFalse);
    await settings.setWalkthroughShown(true);
    expect(await settings.walkthroughShown(), isTrue);
    expect(await settings.hapticsEnabled(), isFalse);
    await db.close();
  });

  test('the theme defaults to graphite_dark and persists alone', () async {
    final db = memoryDatabase();
    final settings = SettingsRepository(db);
    expect(await settings.themeId(), 'graphite_dark');
    expect(await settings.watchThemeId().first, 'graphite_dark');
    await settings.setHapticsEnabled(false);
    await settings.setThemeId('system');
    expect(await settings.themeId(), 'system');
    expect(await settings.hapticsEnabled(), isFalse);
    await db.close();
  });

  group('on disk', () {
    late Directory dir;
    late File file;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('pigmento_settings_');
      file = File('${dir.path}/pigmento.sqlite');
    });

    tearDown(() => dir.deleteSync(recursive: true));

    test('the wheel model survives a restart', () async {
      var db = AppDatabase(NativeDatabase(file));
      await SettingsRepository(db).setWheelModel(WheelModel.oklch);
      await db.close();

      db = AppDatabase(NativeDatabase(file));
      expect(await SettingsRepository(db).wheelModel(), WheelModel.oklch);
      await db.close();
    });

    test('haptics survive a restart', () async {
      var db = AppDatabase(NativeDatabase(file));
      await SettingsRepository(db).setHapticsEnabled(false);
      await db.close();

      db = AppDatabase(NativeDatabase(file));
      expect(await SettingsRepository(db).hapticsEnabled(), isFalse);
      await db.close();
    });

    test('export labels survive a restart', () async {
      var db = AppDatabase(NativeDatabase(file));
      await SettingsRepository(db).setExportLabels({
        ExportLabel.name,
        ExportLabel.rgb,
        ExportLabel.lightness,
      });
      await db.close();

      db = AppDatabase(NativeDatabase(file));
      expect(await SettingsRepository(db).exportLabels(), {
        ExportLabel.name,
        ExportLabel.rgb,
        ExportLabel.lightness,
      });
      await db.close();
    });

    test('the theme survives a restart', () async {
      var db = AppDatabase(NativeDatabase(file));
      await SettingsRepository(db).setThemeId('graphite_light');
      await db.close();

      db = AppDatabase(NativeDatabase(file));
      expect(await SettingsRepository(db).themeId(), 'graphite_light');
      await db.close();
    });

    test('the PDF page size survives a restart', () async {
      var db = AppDatabase(NativeDatabase(file));
      await SettingsRepository(db).setPdfPageSize(PdfPageSize.a5);
      await db.close();

      db = AppDatabase(NativeDatabase(file));
      expect(await SettingsRepository(db).pdfPageSize(), PdfPageSize.a5);
      await db.close();
    });

    test('v2 database migrates to v8 with haptics on; settings kept', () async {
      final v2 = NativeDatabase(
        file,
        setup: (raw) {
          for (final sql in _v2Schema) {
            raw.execute(sql);
          }
          raw.execute(
            "INSERT INTO app_settings (id, active_system_id, wheel_model) "
            "VALUES (1, '$supracolorId', 'oklch')",
          );
          raw.execute(
            "INSERT INTO collections (system_id, base_set_id) "
            "VALUES ('$supracolorId', 'box-40')",
          );
          raw.execute('PRAGMA user_version = 2');
        },
      );
      await v2.ensureOpen(_NoMigrationUser(2));
      await v2.close();

      final db = AppDatabase(NativeDatabase(file));
      final settings = SettingsRepository(db);
      expect(await settings.hapticsEnabled(), isTrue);
      expect(await settings.wheelModel(), WheelModel.oklch);
      expect(await settings.pdfPageSize(), PdfPageSize.a4);
      // Onboarded before the walkthrough existed: it must not pop up.
      expect(await settings.walkthroughShown(), isTrue);
      expect(await settings.themeId(), 'graphite_dark');
      final collections = CollectionRepository(db, testSystems());
      expect(await collections.activeSystemId(), supracolorId);
      expect((await collections.collection(supracolorId))!.baseSetId, 'box-40');
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.data.values.single, 8);
      await db.close();
    });

    test('v1 database migrates to v8 with RYB; collection untouched', () async {
      final v1 = NativeDatabase(
        file,
        setup: (raw) {
          for (final sql in _v1Schema) {
            raw.execute(sql);
          }
          raw.execute(
            "INSERT INTO app_settings (id, active_system_id) "
            "VALUES (1, '$supracolorId')",
          );
          raw.execute(
            "INSERT INTO collections (system_id, base_set_id) "
            "VALUES ('$supracolorId', 'box-40')",
          );
          raw.execute(
            "INSERT INTO collection_changes (system_id, code, kind) "
            "VALUES ('$supracolorId', '001', 'removed')",
          );
          raw.execute('PRAGMA user_version = 1');
        },
      );
      // Opening once with the raw setup writes the v1 file; close the
      // executor without letting drift migrate it.
      await v1.ensureOpen(_NoMigrationUser(1));
      await v1.close();

      final db = AppDatabase(NativeDatabase(file));
      expect(await SettingsRepository(db).wheelModel(), WheelModel.ryb);
      final collections = CollectionRepository(db, testSystems());
      expect(await collections.activeSystemId(), supracolorId);
      final collection = await collections.collection(supracolorId);
      expect(collection!.baseSetId, 'box-40');
      expect(collection.removed, ['001']);
      expect(collection.added, isEmpty);
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.data.values.single, 8);
      expect(await SettingsRepository(db).hapticsEnabled(), isTrue);
      await db.close();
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
