import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/export/export_labels.dart';
import '../../core/export/pdf_page_size.dart';
import '../../core/harmony/harmony_engine.dart' show WheelModel;
import '../db/app_database.dart';

/// Reads and writes app-wide preferences in the single settings row.
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  static const _settingsId = 1;

  /// The wheel model used before the user picks one.
  static const defaultWheelModel = WheelModel.ryb;

  SimpleSelectStatement<$AppSettingsTable, AppSettingsRow> _settingsQuery() =>
      _db.select(_db.appSettings)..where((t) => t.id.equals(_settingsId));

  /// The stored wheel model, or [defaultWheelModel] when none is stored.
  Stream<WheelModel> watchWheelModel() => _settingsQuery()
      .watchSingleOrNull()
      .map((row) => row?.wheelModel ?? defaultWheelModel)
      .distinct();

  Future<WheelModel> wheelModel() async =>
      (await _settingsQuery().getSingleOrNull())?.wheelModel ??
      defaultWheelModel;

  /// Stores [model], leaving every other setting untouched.
  Future<void> setWheelModel(WheelModel model) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion(
          id: const Value(_settingsId),
          wheelModel: Value(model),
        ),
      );

  /// Whether haptics play before the user changes the setting.
  static const defaultHapticsEnabled = true;

  /// The stored haptics flag, or [defaultHapticsEnabled] when none is stored.
  Stream<bool> watchHapticsEnabled() => _settingsQuery()
      .watchSingleOrNull()
      .map((row) => row?.hapticsEnabled ?? defaultHapticsEnabled)
      .distinct();

  Future<bool> hapticsEnabled() async =>
      (await _settingsQuery().getSingleOrNull())?.hapticsEnabled ??
      defaultHapticsEnabled;

  /// Stores [enabled], leaving every other setting untouched.
  Future<void> setHapticsEnabled(bool enabled) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion(
          id: const Value(_settingsId),
          hapticsEnabled: Value(enabled),
        ),
      );

  /// The stored export labels, or [defaultExportLabels] when none are
  /// stored.
  Stream<Set<ExportLabel>> watchExportLabels() => _settingsQuery()
      .watchSingleOrNull()
      .map((row) => row?.exportLabels)
      .distinct()
      .map(
        (stored) =>
            stored == null ? defaultExportLabels : decodeExportLabels(stored),
      );

  Future<Set<ExportLabel>> exportLabels() async {
    final stored = (await _settingsQuery().getSingleOrNull())?.exportLabels;
    return stored == null ? defaultExportLabels : decodeExportLabels(stored);
  }

  /// Stores [labels], leaving every other setting untouched.
  Future<void> setExportLabels(Set<ExportLabel> labels) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion(
          id: const Value(_settingsId),
          exportLabels: Value(encodeExportLabels(labels)),
        ),
      );

  /// The stored PDF page size, or [defaultPdfPageSize] when none is stored.
  Stream<PdfPageSize> watchPdfPageSize() => _settingsQuery()
      .watchSingleOrNull()
      .map((row) => row?.pdfPageSize ?? defaultPdfPageSize)
      .distinct();

  Future<PdfPageSize> pdfPageSize() async =>
      (await _settingsQuery().getSingleOrNull())?.pdfPageSize ??
      defaultPdfPageSize;

  /// Stores [size], leaving every other setting untouched.
  Future<void> setPdfPageSize(PdfPageSize size) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion(
          id: const Value(_settingsId),
          pdfPageSize: Value(size),
        ),
      );

  /// Whether the walkthrough has already opened by itself after onboarding.
  Future<bool> walkthroughShown() async =>
      (await _settingsQuery().getSingleOrNull())?.walkthroughShown ?? false;

  /// Stores [shown], leaving every other setting untouched.
  Future<void> setWalkthroughShown(bool shown) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion(
          id: const Value(_settingsId),
          walkthroughShown: Value(shown),
        ),
      );

  /// The theme used before the user picks one: dark first.
  static const defaultThemeId = 'graphite_dark';

  /// The stored theme id (a registered id or `system`), or [defaultThemeId].
  Stream<String> watchThemeId() => _settingsQuery()
      .watchSingleOrNull()
      .map((row) => row?.themeId ?? defaultThemeId)
      .distinct();

  Future<String> themeId() async =>
      (await _settingsQuery().getSingleOrNull())?.themeId ?? defaultThemeId;

  /// Stores [id], leaving every other setting untouched.
  Future<void> setThemeId(String id) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion(id: const Value(_settingsId), themeId: Value(id)),
      );
}

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(appDatabaseProvider)),
);

/// The persisted wheel model (Painter's RYB by default).
final wheelModelProvider = StreamProvider<WheelModel>(
  (ref) => ref.watch(settingsRepositoryProvider).watchWheelModel(),
);

/// The persisted haptics flag (on by default).
final hapticsEnabledProvider = StreamProvider<bool>(
  (ref) => ref.watch(settingsRepositoryProvider).watchHapticsEnabled(),
);

/// The persisted export labels (pen number only by default).
final exportLabelsProvider = StreamProvider<Set<ExportLabel>>(
  (ref) => ref.watch(settingsRepositoryProvider).watchExportLabels(),
);

/// The persisted PDF page size (A4 by default).
final pdfPageSizeProvider = StreamProvider<PdfPageSize>(
  (ref) => ref.watch(settingsRepositoryProvider).watchPdfPageSize(),
);

/// The persisted theme id (`graphite_dark` by default; `system` follows the
/// phone).
final themeIdProvider = StreamProvider<String>(
  (ref) => ref.watch(settingsRepositoryProvider).watchThemeId(),
);
