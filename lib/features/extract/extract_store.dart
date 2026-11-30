import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// The last extract as stored: the EXIF-free photo copy and the settings.
class StoredExtract {
  const StoredExtract({required this.photo, required this.settings});

  final Uint8List photo;
  final Map<String, Object?> settings;
}

/// Keeps the last extract so it reopens after a restart. Behind an
/// interface so tests can use an in-memory fake.
abstract interface class ExtractStore {
  /// The stored extract, or null when there is none or it cannot be read.
  Future<StoredExtract?> load();

  /// Replaces the stored photo (a new photo replaces the last extract).
  /// Settings name the photo they belong to with [photoIdOf].
  Future<void> savePhoto(Uint8List photo);

  /// Replaces the stored settings.
  Future<void> saveSettings(Map<String, Object?> settings);

  /// Deletes the stored extract, so nothing reopens after a restart.
  Future<void> clear();
}

/// [ExtractStore] in the app support directory, which is app-private: no
/// photo is ever written to the gallery.
class FileExtractStore implements ExtractStore {
  FileExtractStore({Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _directory;

  static const _folder = 'extract';
  static const photoName = 'last_photo.jpg';
  static const settingsName = 'last_settings.json';

  Future<Directory> _dir() async {
    final dir = Directory('${(await _directory()).path}/$_folder');
    await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<StoredExtract?> load() async {
    try {
      final dir = await _dir();
      final photo = File('${dir.path}/$photoName');
      final settings = File('${dir.path}/$settingsName');
      if (!await photo.exists() || !await settings.exists()) return null;
      final json = jsonDecode(await settings.readAsString());
      if (json is! Map<String, Object?>) return null;
      return StoredExtract(photo: await photo.readAsBytes(), settings: json);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> savePhoto(Uint8List photo) async =>
      _write(photoName, (f) => f.writeAsBytes(photo, flush: true));

  @override
  Future<void> saveSettings(Map<String, Object?> settings) async => _write(
    settingsName,
    (f) => f.writeAsString(jsonEncode(settings), flush: true),
  );

  @override
  Future<void> clear() {
    final next = _queue.then((_) async {
      final dir = await _dir();
      for (final name in [photoName, settingsName]) {
        final file = File('${dir.path}/$name');
        if (await file.exists()) await file.delete();
      }
    });
    _queue = next.catchError((Object _) {});
    return next;
  }

  /// Writes are serialised through this chain, so two writes never share a
  /// temporary file and the last one called wins.
  Future<void> _queue = Future.value();

  /// Writes through a temporary file and renames it, so a crash never
  /// leaves a half-written file behind.
  Future<void> _write(String name, Future<File> Function(File) write) {
    final next = _queue.then((_) async {
      final dir = await _dir();
      final tmp = File('${dir.path}/$name.tmp');
      await write(tmp);
      await tmp.rename('${dir.path}/$name');
    });
    _queue = next.catchError((Object _) {});
    return next;
  }
}

/// An id of [photo]'s bytes (32-bit FNV-1a, hex). Stored settings carry the
/// id of their photo, so settings paired with another photo (after a crash
/// between the two writes) are recognised.
String photoIdOf(Uint8List photo) {
  var h = 0x811C9DC5;
  for (final b in photo) {
    h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF;
  }
  return h.toRadixString(16).padLeft(8, '0');
}

final extractStoreProvider = Provider<ExtractStore>(
  (ref) => FileExtractStore(),
);
