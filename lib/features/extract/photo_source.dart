import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show MethodChannel, PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart' show Colors;

/// Where a photo comes from.
enum PhotoOrigin { camera, gallery }

/// Thrown by [PhotoSource.pick] when Android denies the camera or photos.
class PhotoAccessDenied implements Exception {
  const PhotoAccessDenied(this.origin);

  final PhotoOrigin origin;

  @override
  String toString() => 'PhotoAccessDenied(${origin.name})';
}

/// Opens this app's page in Android settings; false when it could not.
Future<bool> openAppSettings() async {
  try {
    return await const MethodChannel('pigmento/settings')
            .invokeMethod<bool>('openAppSettings') ??
        false;
  } on Object {
    return false;
  }
}

/// Picks and crops photos. Behind an interface so tests can serve fixtures.
abstract interface class PhotoSource {
  /// Lets the user pick a photo; returns its path, or null when cancelled.
  /// Throws [PhotoAccessDenied] when the permission is denied.
  Future<String?> pick(PhotoOrigin origin);

  /// Lets the user crop the photo at [path]; returns the cropped photo's
  /// path, or null when the crop is cancelled.
  Future<String?> crop(String path);

  /// The bytes of the photo at [path].
  Future<Uint8List> read(String path);

  /// The path of a photo picked just before Android killed the activity
  /// (e.g. a camera shot), or null when there is none.
  Future<String?> retrieveLost();
}

/// [PhotoSource] over `image_picker` and `image_cropper` (uCrop on Android).
/// Both keep their files in the app's cache; nothing goes to the gallery.
class PlatformPhotoSource implements PhotoSource {
  PlatformPhotoSource({ImagePicker? picker, ImageCropper? cropper})
    : _picker = picker ?? ImagePicker(),
      _cropper = cropper ?? ImageCropper();

  final ImagePicker _picker;
  final ImageCropper _cropper;

  @override
  Future<String?> pick(PhotoOrigin origin) async {
    try {
      final file = await _picker.pickImage(
        source: switch (origin) {
          PhotoOrigin.camera => ImageSource.camera,
          PhotoOrigin.gallery => ImageSource.gallery,
        },
        requestFullMetadata: false,
      );
      return file?.path;
    } on PlatformException catch (e) {
      // image_picker reports camera_access_denied / photo_access_denied.
      if (e.code.contains('access_denied')) throw PhotoAccessDenied(origin);
      rethrow;
    }
  }

  @override
  Future<String?> crop(String path) async {
    final cropped = await _cropper.cropImage(
      sourcePath: path,
      compressQuality: 95,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop',
          toolbarColor: Colors.black,
          toolbarWidgetColor: Colors.white,
          backgroundColor: Colors.black,
          dimmedLayerColor: Colors.black.withValues(alpha: 0.7),
          activeControlsWidgetColor: Colors.white,
          statusBarLight: false,
          navBarLight: false,
          lockAspectRatio: false,
        ),
      ],
    );
    return cropped?.path;
  }

  @override
  Future<Uint8List> read(String path) => File(path).readAsBytes();

  @override
  Future<String?> retrieveLost() async {
    if (!Platform.isAndroid) return null;
    final lost = await _picker.retrieveLostData();
    if (lost.isEmpty) return null;
    return lost.file?.path ?? lost.files?.firstOrNull?.path;
  }
}

final photoSourceProvider = Provider<PhotoSource>(
  (ref) => PlatformPhotoSource(),
);
