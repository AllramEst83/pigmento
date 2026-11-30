import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// The user did not allow saving to the gallery.
class GalleryPermissionDenied implements Exception {
  const GalleryPermissionDenied();

  @override
  String toString() => 'GalleryPermissionDenied';
}

/// Hands exported files to the platform: the share sheet and the gallery.
abstract interface class Exporter {
  /// Opens the share sheet for [file] ([mimeType], e.g. `image/png`).
  /// Completes once the sheet is done with the file.
  Future<void> shareFile(File file, {required String mimeType});

  /// Saves [png] to the gallery as [name] (without extension).
  ///
  /// Throws [GalleryPermissionDenied] when access is refused, and any other
  /// error when saving fails.
  Future<void> saveToGallery(Uint8List png, {required String name});
}

/// [Exporter] over share_plus and gal.
class PlatformExporter implements Exporter {
  const PlatformExporter();

  @override
  Future<void> shareFile(File file, {required String mimeType}) async {
    // share_plus copies the file into its own cache before sharing, so the
    // caller may delete it once this completes.
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: mimeType)]),
    );
  }

  @override
  Future<void> saveToGallery(Uint8List png, {required String name}) async {
    if (!await Gal.hasPermission() && !await Gal.requestPermission()) {
      throw const GalleryPermissionDenied();
    }
    try {
      // The bytes are written as they are: no metadata is added.
      await Gal.putImageBytes(png, name: name);
    } on GalException catch (e) {
      if (e.type == GalExceptionType.permissionDenied) {
        throw const GalleryPermissionDenied();
      }
      rethrow;
    }
  }
}

final exporterProvider = Provider<Exporter>((ref) => const PlatformExporter());

/// Where export files are written before sharing: the temporary directory.
/// Tests override it.
final exportTempDirectoryProvider = Provider<Future<Directory> Function()>(
  (ref) => getTemporaryDirectory,
);
