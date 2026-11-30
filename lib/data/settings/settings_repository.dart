import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
