import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;

import '../../core/extraction/normalize.dart';

/// Long side, in pixels, of the decoded photo that is shown and stored.
const int photoMaxLongSide = 1024;

/// JPEG quality of the stored, EXIF-free copy.
const int storedPhotoQuality = 90;

/// The picked bytes could not be decoded as an image.
class PhotoDecodeException implements Exception {
  const PhotoDecodeException(this.cause);

  final Object cause;

  @override
  String toString() => 'PhotoDecodeException: $cause';
}

/// A photo decoded upright at reduced size.
class LoadedPhoto {
  LoadedPhoto({required this.display, required this.normalized, this.stored});

  /// The upright photo, long side ≤ [photoMaxLongSide]. Owned by whoever
  /// holds this; dispose it when done.
  final ui.Image display;

  /// [display]'s pixels normalised for extraction.
  final NormalizedImage normalized;

  /// [display] re-encoded as JPEG without EXIF, or null when not asked for.
  final Uint8List? stored;
}

/// The EXIF orientation (1–8) of [bytes], or 1 when there is none. Only the
/// orientation tag is read.
int readOrientation(Uint8List bytes) {
  final o = img.decodeJpgExif(bytes)?.imageIfd.orientation;
  return o != null && o >= 1 && o <= 8 ? o : 1;
}

/// The size of an image of [width] × [height] scaled down (never up) so its
/// long side is at most [longSide].
(int, int) targetSize(
  int width,
  int height, {
  int longSide = photoMaxLongSide,
}) {
  final long = width > height ? width : height;
  if (long <= longSide) return (width, height);
  return (
    (width * longSide / long).round().clamp(1, longSide),
    (height * longSide / long).round().clamp(1, longSide),
  );
}

/// Applies EXIF [orientation] to RGBA pixels ([width] × [height]) and returns
/// the upright pixels with their size. Orientation 1 returns [rgba] itself.
(Uint8List, int, int) orientRgba(
  Uint8List rgba,
  int width,
  int height,
  int orientation,
) {
  if (orientation < 2 || orientation > 8) return (rgba, width, height);
  final swap = orientation >= 5;
  final ow = swap ? height : width;
  final oh = swap ? width : height;
  final out = Uint8List(rgba.length);
  final w = width, h = height;
  for (var sy = 0; sy < h; sy++) {
    for (var sx = 0; sx < w; sx++) {
      final (dx, dy) = switch (orientation) {
        2 => (w - 1 - sx, sy),
        3 => (w - 1 - sx, h - 1 - sy),
        4 => (sx, h - 1 - sy),
        5 => (sy, sx),
        6 => (h - 1 - sy, sx),
        7 => (h - 1 - sy, w - 1 - sx),
        _ => (sy, w - 1 - sx), // 8
      };
      final s = (sy * w + sx) * 4;
      final d = (dy * ow + dx) * 4;
      out[d] = rgba[s];
      out[d + 1] = rgba[s + 1];
      out[d + 2] = rgba[s + 2];
      out[d + 3] = rgba[s + 3];
    }
  }
  return (out, ow, oh);
}

/// Decodes photos natively at reduced size, bakes in the EXIF orientation,
/// normalises them for extraction and encodes the stored copy, the last two
/// on a background isolate.
class PhotoLoader {
  /// How many photos have been natively decoded.
  int decodeCount = 0;

  static bool? _engineOrients;

  /// Whether the engine's codec already applies EXIF orientation (Skia's
  /// does). Probed once with a tiny 2 × 1 JPEG tagged orientation 6.
  static Future<bool> _engineAppliesOrientation() async {
    if (_engineOrients case final known?) return known;
    final probe = img.Image(width: 2, height: 1)
      ..exif = (img.ExifData()..imageIfd.orientation = 6);
    final buffer = await ui.ImmutableBuffer.fromUint8List(img.encodeJpg(probe));
    final bool orients;
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      orients = descriptor.width == 1 && descriptor.height == 2;
      descriptor.dispose();
    } finally {
      buffer.dispose();
    }
    return _engineOrients = orients;
  }

  /// Decodes [bytes] upright with the long side ≤ [photoMaxLongSide] and
  /// normalises it. With [encodeCopy], also re-encodes the pixels as an
  /// EXIF-free JPEG in [LoadedPhoto.stored].
  ///
  /// Throws [PhotoDecodeException] when [bytes] is not a decodable image.
  Future<LoadedPhoto> load(Uint8List bytes, {bool encodeCopy = true}) async {
    decodeCount++;
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    ui.Image? frame;
    try {
      final orientation = readOrientation(bytes);
      final engineOrients = await _engineAppliesOrientation();
      buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final (tw, th) = targetSize(descriptor.width, descriptor.height);
      codec = await descriptor.instantiateCodec(
        targetWidth: tw,
        targetHeight: th,
      );
      frame = (await codec.getNextFrame()).image;
      final data = await frame.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      if (data == null) throw StateError('No pixels');
      var rgba = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      var width = frame.width;
      var height = frame.height;
      if (orientation != 1 && !engineOrients) {
        (rgba, width, height) = orientRgba(rgba, width, height, orientation);
        final upright = await _imageFromRgba(rgba, width, height);
        frame.dispose();
        frame = upright;
      }
      final (normalized, stored) = await _prepare(
        rgba,
        width,
        height,
        encodeCopy,
      );
      final display = frame;
      frame = null; // Ownership passes to the caller.
      return LoadedPhoto(
        display: display,
        normalized: normalized,
        stored: stored,
      );
    } on Object catch (e) {
      throw PhotoDecodeException(e);
    } finally {
      frame?.dispose();
      codec?.dispose();
      descriptor?.dispose();
      buffer?.dispose();
    }
  }
}

Future<ui.Image> _imageFromRgba(Uint8List rgba, int width, int height) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(rgba);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  try {
    descriptor = ui.ImageDescriptor.raw(
      buffer,
      width: width,
      height: height,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    codec = await descriptor.instantiateCodec();
    return (await codec.getNextFrame()).image;
  } finally {
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}

/// Normalises [rgba] and, with [encode], re-encodes it as JPEG, on an
/// isolate. Top-level so the isolate closure captures only its arguments.
Future<(NormalizedImage, Uint8List?)> _prepare(
  Uint8List rgba,
  int width,
  int height,
  bool encode,
) => Isolate.run(() {
  final normalized = normalizeRgba(width, height, rgba);
  Uint8List? stored;
  if (encode) {
    final image = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: rgba.buffer,
      bytesOffset: rgba.offsetInBytes,
      numChannels: 4,
      order: img.ChannelOrder.rgba,
    );
    stored = img.encodeJpg(image, quality: storedPhotoQuality);
  }
  return (normalized, stored);
});

final photoLoaderProvider = Provider<PhotoLoader>((ref) => PhotoLoader());
