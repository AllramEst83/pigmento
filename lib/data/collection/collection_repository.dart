import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/model/color_system.dart';
import '../../core/model/user_collection.dart';
import '../db/app_database.dart';
import '../systems/color_system_repository.dart';

/// Reads and writes the user's collections and colour overrides. This is the
/// only writer of collection state.
///
/// Changes are stored relative to the box: a code is only ever stored as
/// `added` when it is outside the box and as `removed` when it is inside it.
/// Toggling a pencil back to its box state deletes its change row, so no
/// no-op changes are ever kept.
class CollectionRepository {
  CollectionRepository(this._db, this._systems);

  final AppDatabase _db;
  final ColorSystemRepository _systems;

  static const _settingsId = 1;

  SimpleSelectStatement<$AppSettingsTable, AppSettingsRow> _settingsQuery() =>
      _db.select(_db.appSettings)..where((t) => t.id.equals(_settingsId));

  /// The id of the system whose collection is active, or null.
  Stream<String?> watchActiveSystemId() =>
      _settingsQuery().watchSingleOrNull().map((row) => row?.activeSystemId);

  Future<String?> activeSystemId() async =>
      (await _settingsQuery().getSingleOrNull())?.activeSystemId;

  /// The stored collection for [systemId], or null if there is none.
  Stream<UserCollection?> watchCollection(String systemId) =>
      _collectionQuery(systemId).watch().map(_toCollection);

  Future<UserCollection?> collection(String systemId) async =>
      _toCollection(await _collectionQuery(systemId).get());

  JoinedSelectStatement<HasResultSet, dynamic> _collectionQuery(
    String systemId,
  ) {
    final c = _db.collections;
    final ch = _db.collectionChanges;
    final query =
        _db.select(c).join([
            leftOuterJoin(ch, ch.systemId.equalsExp(c.systemId)),
          ])
          ..where(c.systemId.equals(systemId))
          ..orderBy([OrderingTerm.asc(ch.code)]);

    return query;
  }

  UserCollection? _toCollection(List<TypedResult> rows) {
    final c = _db.collections;
    final ch = _db.collectionChanges;
    if (rows.isEmpty) return null;
    final base = rows.first.readTable(c);
    final added = <String>[];
    final removed = <String>[];
    for (final row in rows) {
      final change = row.readTableOrNull(ch);
      if (change == null) continue;
      switch (change.kind) {
        case CollectionChangeKind.added:
          added.add(change.code);
        case CollectionChangeKind.removed:
          removed.add(change.code);
      }
    }
    return UserCollection(
      systemId: base.systemId,
      baseSetId: base.baseSetId,
      added: added,
      removed: removed,
    );
  }

  /// Every colour override stored for [systemId].
  Stream<List<ColorOverride>> watchOverrides(String systemId) {
    final query = _db.select(_db.colorOverrides)
      ..where((t) => t.systemId.equals(systemId))
      ..orderBy([(t) => OrderingTerm.asc(t.code)]);
    return query.watch().map(
      (rows) => [
        for (final r in rows)
          ColorOverride(
            systemId: r.systemId,
            code: r.code,
            hex: r.hex,
            source: r.source,
          ),
      ],
    );
  }

  /// Makes [setId] the box of [systemId]'s collection and makes that
  /// collection the active one. Creates the collection if needed.
  ///
  /// The user's changes carry over onto the new box; changes that no longer
  /// differ from it are dropped. Other systems' collections are untouched.
  ///
  /// Throws [ColorSystemNotFoundError] for an unknown system and
  /// [ArgumentError] for a set the system does not have.
  Future<void> setBase(String systemId, String setId) async {
    final system = await _systems.loadSystem(systemId);
    final set = system.sets.where((s) => s.id == setId).firstOrNull;
    if (set == null) {
      throw ArgumentError.value(setId, 'setId', 'not a set of $systemId');
    }

    await _db.transaction(() async {
      await _db
          .into(_db.collections)
          .insertOnConflictUpdate(
            CollectionsCompanion.insert(
              systemId: systemId,
              baseSetId: Value(setId),
            ),
          );
      await _db
          .into(_db.appSettings)
          .insertOnConflictUpdate(
            AppSettingsCompanion.insert(
              id: const Value(_settingsId),
              activeSystemId: Value(systemId),
            ),
          );

      final ch = _db.collectionChanges;
      // Added codes now in the box, and removed codes no longer in it, are
      // no-ops against the new box.
      await (_db.delete(ch)..where(
            (t) =>
                t.systemId.equals(systemId) &
                ((t.kind.equalsValue(CollectionChangeKind.added) &
                        t.code.isIn(set.codes)) |
                    (t.kind.equalsValue(CollectionChangeKind.removed) &
                        t.code.isNotIn(set.codes))),
          ))
          .go();
    });
  }

  /// Marks [code] as owned or not in the collection of [systemId] (the
  /// active system by default).
  ///
  /// Throws [StateError] if there is no such collection and
  /// [ArgumentError] if the system has no item with [code].
  Future<void> setOwned(String code, bool owned, {String? systemId}) {
    // Read and write in one transaction, so a concurrent setBase cannot
    // leave a change row that is a no-op against the new box.
    return _db.transaction(() => _setOwned(code, owned, systemId));
  }

  Future<void> _setOwned(String code, bool owned, String? systemId) async {
    final id = systemId ?? await activeSystemId();
    if (id == null) throw StateError('No active collection');
    final collection = await this.collection(id);
    if (collection == null) throw StateError('No collection for $id');

    final system = await _systems.loadSystem(id);
    if (!system.items.any((i) => i.code == code)) {
      throw ArgumentError.value(code, 'code', 'not an item of $id');
    }
    final inBox = _boxCodes(system, collection.baseSetId).contains(code);

    final ch = _db.collectionChanges;
    if (owned != inBox) {
      await _db
          .into(ch)
          .insertOnConflictUpdate(
            CollectionChangesCompanion.insert(
              systemId: id,
              code: code,
              kind: owned
                  ? CollectionChangeKind.added
                  : CollectionChangeKind.removed,
            ),
          );
    } else {
      // Back to the box baseline.
      await (_db.delete(
        ch,
      )..where((t) => t.systemId.equals(id) & t.code.equals(code))).go();
    }
  }

  static Set<String> _boxCodes(ColorSystem system, String? setId) {
    for (final set in system.sets) {
      if (set.id == setId) return set.codes.toSet();
    }
    return const {};
  }
}

final collectionRepositoryProvider = Provider<CollectionRepository>(
  (ref) => CollectionRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(colorSystemRepositoryProvider),
  ),
);
