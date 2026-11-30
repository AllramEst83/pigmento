import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/harmony/harmony_engine.dart' show HarmonyType;
import '../../core/model/swatch.dart';
import '../db/app_database.dart';

/// An edit that cannot apply: the swatch or the entry no longer exists.
class SwatchEditError implements Exception {
  const SwatchEditError(this.message);

  final String message;

  @override
  String toString() => 'SwatchEditError: $message';
}

/// Reads and writes saved swatches and their thumbnail files. Only user
/// actions call the writers, and each write is a single transaction.
///
/// Thumbnails live in `<directory>/swatches/<id>.jpg`; they are the
/// swatch's own copy and never the Extract tab's last photo.
class SwatchRepository {
  SwatchRepository(
    this._db, {
    Future<Directory> Function()? directory,
    DateTime Function()? clock,
  }) : _directory = directory ?? getApplicationSupportDirectory,
       _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final Future<Directory> Function() _directory;
  final DateTime Function() _clock;

  static const folder = 'swatches';

  /// Now, to the second (what the database stores), so a swatch read back
  /// equals the one written.
  DateTime _now() {
    final t = _clock();
    return DateTime.fromMillisecondsSinceEpoch(
      t.millisecondsSinceEpoch ~/ 1000 * 1000,
    );
  }

  Future<Directory> thumbnailDirectory() async {
    final dir = Directory('${(await _directory()).path}/$folder');
    await dir.create(recursive: true);
    return dir;
  }

  /// The thumbnail file of [swatch], or null when it has none.
  Future<File?> thumbnailFile(Swatch swatch) async {
    final name = swatch.thumbnail;
    if (name == null) return null;
    return File('${(await thumbnailDirectory()).path}/$name');
  }

  static String _thumbnailName(int id) => '$id.jpg';

  // ---------------------------------------------------------------- reads

  /// Every swatch, newest first.
  Stream<List<Swatch>> watchAll() {
    final s = _db.swatches;
    final e = _db.swatchEntries;
    final query =
        _db.select(s).join([leftOuterJoin(e, e.swatchId.equalsExp(s.id))])
          ..orderBy([
            OrderingTerm.desc(s.createdAt),
            OrderingTerm.desc(s.id),
            OrderingTerm.asc(e.position),
          ]);
    return query.watch().map(_toSwatches);
  }

  /// The swatch with [id], or null when there is none.
  Stream<Swatch?> watch(int id) =>
      _oneQuery(id).watch().map((rows) => _toSwatches(rows).firstOrNull);

  Future<Swatch?> get(int id) async =>
      _toSwatches(await _oneQuery(id).get()).firstOrNull;

  JoinedSelectStatement<HasResultSet, dynamic> _oneQuery(int id) {
    final s = _db.swatches;
    final e = _db.swatchEntries;
    return _db.select(s).join([leftOuterJoin(e, e.swatchId.equalsExp(s.id))])
      ..where(s.id.equals(id))
      ..orderBy([OrderingTerm.asc(e.position)]);
  }

  List<Swatch> _toSwatches(List<TypedResult> rows) {
    final s = _db.swatches;
    final e = _db.swatchEntries;
    final order = <int>[];
    final heads = <int, SwatchRow>{};
    final entries = <int, List<SwatchEntry>>{};
    for (final row in rows) {
      final head = row.readTable(s);
      if (!heads.containsKey(head.id)) {
        heads[head.id] = head;
        order.add(head.id);
        entries[head.id] = [];
      }
      final entry = row.readTableOrNull(e);
      if (entry != null) entries[head.id]!.add(_toEntry(entry));
    }
    return [
      for (final id in order)
        Swatch(
          id: id,
          name: heads[id]!.name,
          createdAt: heads[id]!.createdAt,
          updatedAt: heads[id]!.updatedAt,
          systemId: heads[id]!.systemId,
          source: heads[id]!.source,
          harmonyType: heads[id]!.harmonyType,
          thumbnail: heads[id]!.thumbnail,
          entries: List.unmodifiable(entries[id]!),
        ),
    ];
  }

  static SwatchEntry _toEntry(SwatchEntryRow r) => SwatchEntry(
    code: r.code,
    name: r.name,
    hex: r.hex,
    originalHex: r.originalHex,
    note: r.note,
    candidates: _parseCandidates(r.candidates),
  );

  /// The stored candidates, or none when they cannot be read (one bad row
  /// must not break the library).
  static List<SwatchCandidate> _parseCandidates(String json) {
    try {
      return List.unmodifiable([
        for (final c in jsonDecode(json) as List) SwatchCandidate.fromJson(c),
      ]);
    } on Object {
      return const [];
    }
  }

  // --------------------------------------------------------------- writes

  /// Stores a new swatch and, when given, its JPEG [thumbnail] bytes.
  /// Returns its id.
  ///
  /// Throws [ArgumentError] for a blank [name].
  Future<int> create({
    required String name,
    required String systemId,
    required SwatchSource source,
    HarmonyType? harmonyType,
    required List<SwatchEntry> entries,
    Uint8List? thumbnail,
  }) {
    final trimmed = _checkName(name);
    File? written;
    return _db
        .transaction(() async {
          final now = _now();
          final id = await _db
              .into(_db.swatches)
              .insert(
                SwatchesCompanion.insert(
                  name: trimmed,
                  createdAt: now,
                  updatedAt: now,
                  systemId: systemId,
                  source: source,
                  harmonyType: Value(harmonyType),
                ),
              );
          await _insertEntries(id, entries);
          if (thumbnail != null) {
            final fileName = _thumbnailName(id);
            written = File('${(await thumbnailDirectory()).path}/$fileName');
            await written!.writeAsBytes(thumbnail, flush: true);
            await (_db.update(_db.swatches)..where((t) => t.id.equals(id)))
                .write(SwatchesCompanion(thumbnail: Value(fileName)));
          }
          return id;
        })
        .catchError((Object e, StackTrace st) async {
          // The row was rolled back; do not leave its file behind.
          try {
            await written?.delete();
          } on Object {
            // Best effort.
          }
          Error.throwWithStackTrace(e, st);
        });
  }

  /// Renames swatch [id]. Throws [ArgumentError] for a blank [name].
  Future<void> rename(int id, String name) {
    final trimmed = _checkName(name);
    return _db.transaction(() async {
      await (_db.update(_db.swatches)..where((t) => t.id.equals(id))).write(
        SwatchesCompanion(name: Value(trimmed), updatedAt: Value(_now())),
      );
    });
  }

  /// Moves entry [from] to position [to] (both 0-based, in the current
  /// order).
  Future<void> moveEntry(int id, int from, int to) => _editEntries(id, (es) {
    _checkIndex(id, es, from);
    _checkIndex(id, es, to);
    if (from == to) return es;
    final moved = es.removeAt(from);
    es.insert(to, moved);
    return es;
  });

  /// Makes entry [index] the pencil of [candidate] (code, name and hex); its
  /// original colour, note and candidates stay.
  Future<void> swapEntry(int id, int index, SwatchCandidate candidate) =>
      _editEntries(id, (es) {
        _checkIndex(id, es, index);
        es[index] = es[index].copyWith(
          code: candidate.code,
          name: candidate.name,
          hex: candidate.hex,
        );
        return es;
      });

  /// Sets the note of entry [index]; a blank note clears it.
  Future<void> setNote(int id, int index, String? note) {
    final trimmed = note?.trim();
    return _editEntries(id, (es) {
      _checkIndex(id, es, index);
      es[index] = es[index].copyWith(
        note: () => trimmed == null || trimmed.isEmpty ? null : trimmed,
      );
      return es;
    });
  }

  /// Removes entry [index] and returns it, for [restoreEntry].
  Future<SwatchEntry> deleteEntry(int id, int index) async {
    late SwatchEntry removed;
    await _editEntries(id, (es) {
      _checkIndex(id, es, index);
      removed = es.removeAt(index);
      return es;
    });
    return removed;
  }

  /// Puts [entry] back at [index] (clamped to the current length).
  Future<void> restoreEntry(int id, int index, SwatchEntry entry) =>
      _editEntries(id, (es) {
        es.insert(index.clamp(0, es.length), entry);
        return es;
      });

  /// Replaces every entry of swatch [id] with [entries] (re-match and its
  /// undo).
  Future<void> replaceEntries(int id, List<SwatchEntry> entries) =>
      _editEntries(id, (_) => [...entries]);

  /// Copies swatch [id] as a new swatch "`name` (copy)" with the same
  /// entries and its own copy of the thumbnail. Returns the new id.
  Future<int> duplicate(int id) async {
    final source = await get(id);
    if (source == null) throw SwatchEditError('No swatch $id');
    final file = await thumbnailFile(source);
    Uint8List? bytes;
    if (file != null && await file.exists()) bytes = await file.readAsBytes();
    return create(
      name: '${source.name} (copy)',
      systemId: source.systemId,
      source: source.source,
      harmonyType: source.harmonyType,
      entries: source.entries,
      thumbnail: bytes,
    );
  }

  /// Deletes swatch [id] and returns it, so [restore] can put it back. Its
  /// thumbnail file is kept until [purgeThumbnail].
  Future<Swatch?> delete(int id) => _db.transaction(() async {
    final swatch = await get(id);
    if (swatch == null) return null;
    await (_db.delete(
      _db.swatchEntries,
    )..where((t) => t.swatchId.equals(id))).go();
    await (_db.delete(_db.swatches)..where((t) => t.id.equals(id))).go();
    return swatch;
  });

  /// Re-inserts a deleted [swatch] with the same id, fields and entries.
  Future<void> restore(Swatch swatch) => _db.transaction(() async {
    await _db
        .into(_db.swatches)
        .insert(
          SwatchesCompanion.insert(
            id: Value(swatch.id),
            name: swatch.name,
            createdAt: swatch.createdAt,
            updatedAt: swatch.updatedAt,
            systemId: swatch.systemId,
            source: swatch.source,
            harmonyType: Value(swatch.harmonyType),
            thumbnail: Value(swatch.thumbnail),
          ),
        );
    await _insertEntries(swatch.id, swatch.entries);
  });

  /// Removes the thumbnail file of a deleted [swatch]. Does nothing while
  /// the swatch exists (it was restored).
  Future<void> purgeThumbnail(Swatch swatch) async {
    if (await get(swatch.id) != null) return;
    final file = await thumbnailFile(swatch);
    if (file != null && await file.exists()) await file.delete();
  }

  // -------------------------------------------------------------- helpers

  /// Throws [SwatchEditError] when [index] is not an entry of [entries].
  static void _checkIndex(int id, List<SwatchEntry> entries, int index) {
    if (index < 0 || index >= entries.length) {
      throw SwatchEditError('Swatch $id has no entry $index');
    }
  }

  static String _checkName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be blank');
    }
    return trimmed;
  }

  /// Reads the entries of [id], applies [edit] to a mutable copy and writes
  /// the result back, all in one transaction.
  Future<void> _editEntries(
    int id,
    List<SwatchEntry> Function(List<SwatchEntry> entries) edit,
  ) => _db.transaction(() async {
    final swatch = await get(id);
    if (swatch == null) throw SwatchEditError('No swatch $id');
    final next = edit([...swatch.entries]);
    await (_db.delete(
      _db.swatchEntries,
    )..where((t) => t.swatchId.equals(id))).go();
    await _insertEntries(id, next);
    await (_db.update(_db.swatches)..where((t) => t.id.equals(id))).write(
      SwatchesCompanion(updatedAt: Value(_now())),
    );
  });

  Future<void> _insertEntries(int id, List<SwatchEntry> entries) async {
    if (entries.isEmpty) return;
    await _db.batch((b) {
      b.insertAll(_db.swatchEntries, [
        for (final (i, e) in entries.indexed)
          SwatchEntriesCompanion.insert(
            swatchId: id,
            position: i,
            code: e.code,
            name: e.name,
            hex: e.hex,
            originalHex: Value(e.originalHex),
            note: Value(e.note),
            candidates: jsonEncode([for (final c in e.candidates) c.toJson()]),
          ),
      ]);
    });
  }
}

/// Where thumbnails are stored: the app support directory. Tests override
/// it with a temporary one.
final swatchDirectoryProvider = Provider<Future<Directory> Function()>(
  (ref) => getApplicationSupportDirectory,
);

final swatchRepositoryProvider = Provider<SwatchRepository>(
  (ref) => SwatchRepository(
    ref.watch(appDatabaseProvider),
    directory: ref.watch(swatchDirectoryProvider),
  ),
);

/// Every saved swatch, newest first.
final swatchesProvider = StreamProvider<List<Swatch>>(
  (ref) => ref.watch(swatchRepositoryProvider).watchAll(),
);

/// One swatch by id, or null when it does not exist.
final swatchProvider = StreamProvider.family<Swatch?, int>(
  (ref, id) => ref.watch(swatchRepositoryProvider).watch(id),
);

/// The folder holding swatch thumbnails.
final swatchThumbnailDirectoryProvider = FutureProvider<Directory>(
  (ref) => ref.watch(swatchRepositoryProvider).thumbnailDirectory(),
);
