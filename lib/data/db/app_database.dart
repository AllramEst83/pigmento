import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/export/export_labels.dart';
import '../../core/export/pdf_page_size.dart';
import '../../core/harmony/harmony_engine.dart' show HarmonyType, WheelModel;
import '../../core/model/swatch.dart' show SwatchSource;

part 'app_database.g.dart';

/// Single-row app settings. [id] is always 1.
@DataClassName('AppSettingsRow')
class AppSettings extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();

  /// The system whose collection is active, or null before onboarding.
  TextColumn get activeSystemId => text().nullable()();

  /// The hue wheel the colour wheel and harmonies use. Added in v2.
  TextColumn get wheelModel =>
      textEnum<WheelModel>().withDefault(Constant(WheelModel.ryb.name))();

  /// Whether the wheel plays haptic ticks. Added in v3.
  BoolColumn get hapticsEnabled =>
      boolean().withDefault(const Constant(true))();

  /// The labels exported cards and strips show, as stored by
  /// `encodeExportLabels`. Added in v5.
  TextColumn get exportLabels =>
      text().withDefault(Constant(encodeExportLabels(defaultExportLabels)))();

  /// The paper size of the PDF export. Added in v6.
  TextColumn get pdfPageSize =>
      textEnum<PdfPageSize>().withDefault(Constant(defaultPdfPageSize.name))();

  /// Whether the walkthrough has opened by itself after onboarding. Added in
  /// v7; rows from earlier versions (already onboarded) are set to true.
  BoolColumn get walkthroughShown =>
      boolean().withDefault(const Constant(false))();

  /// The chosen theme: a registered theme id, or `system` to follow the
  /// phone. Added in v8.
  TextColumn get themeId =>
      text().withDefault(const Constant('graphite_dark'))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (id = 1)'];
}

/// One stored collection per colour system.
@DataClassName('CollectionRow')
class Collections extends Table {
  TextColumn get systemId => text()();

  /// The owned box, or null when only singles are owned.
  TextColumn get baseSetId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {systemId};
}

/// How one pencil differs from the box baseline.
enum CollectionChangeKind { added, removed }

/// The user's changes to a collection's box: one row per code, so a code
/// can never be both added and removed, nor listed twice.
@DataClassName('CollectionChangeRow')
class CollectionChanges extends Table {
  TextColumn get systemId => text()();
  TextColumn get code => text()();
  TextColumn get kind => textEnum<CollectionChangeKind>()();

  @override
  Set<Column<Object>> get primaryKey => {systemId, code};
}

/// User-measured colours that supersede the chart hex. Read-only in v1.
@DataClassName('ColorOverrideRow')
class ColorOverrides extends Table {
  TextColumn get systemId => text()();
  TextColumn get code => text()();
  TextColumn get hex => text()();
  TextColumn get source => text()();

  @override
  Set<Column<Object>> get primaryKey => {systemId, code};
}

/// A saved swatch. Added in v4. Only user actions on swatches write here;
/// collection changes never do.
@DataClassName('SwatchRow')
class Swatches extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get systemId => text()();
  TextColumn get source => textEnum<SwatchSource>()();
  TextColumn get harmonyType => textEnum<HarmonyType>().nullable()();

  /// File name of the swatch's thumbnail in the swatches folder, or null.
  TextColumn get thumbnail => text().nullable()();
}

/// The ordered entries of a swatch. Added in v4.
@DataClassName('SwatchEntryRow')
class SwatchEntries extends Table {
  IntColumn get swatchId => integer()();

  /// 0-based position in the swatch.
  IntColumn get position => integer()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get hex => text()();
  TextColumn get originalHex => text().nullable()();
  TextColumn get note => text().nullable()();

  /// The top-3 candidates as a JSON list.
  TextColumn get candidates => text()();

  @override
  Set<Column<Object>> get primaryKey => {swatchId, position};
}

@DriftDatabase(
  tables: [
    AppSettings,
    Collections,
    CollectionChanges,
    ColorOverrides,
    Swatches,
    SwatchEntries,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens the on-device database file.
  factory AppDatabase.open() => AppDatabase(driftDatabase(name: 'pigmento'));

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(appSettings, appSettings.wheelModel);
      }
      if (from < 3) {
        await m.addColumn(appSettings, appSettings.hapticsEnabled);
      }
      if (from < 4) {
        await m.createTable(swatches);
        await m.createTable(swatchEntries);
      }
      if (from < 5) {
        await m.addColumn(appSettings, appSettings.exportLabels);
      }
      if (from < 6) {
        await m.addColumn(appSettings, appSettings.pdfPageSize);
      }
      if (from < 7) {
        await m.addColumn(appSettings, appSettings.walkthroughShown);
        // Installs from before the walkthrough have onboarded already: it
        // only opens by itself after a fresh onboarding.
        await customStatement('UPDATE app_settings SET walkthrough_shown = 1');
      }
      if (from < 8) {
        await m.addColumn(appSettings, appSettings.themeId);
      }
    },
  );
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});
