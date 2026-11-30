import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;

import 'photo_loader.dart' show targetSize;

/// Long side, in pixels, of a swatch thumbnail.
const int thumbnailMaxLongSide = 1080;

/// JPEG quality of a swatch thumbnail.
const int thumbnailQuality = 85;

/// Re-encodes [rgba] ([width] × [height], straight RGBA) as a JPEG with its
/// long side at most [thumbnailMaxLongSide]. The image is built from raw
/// pixels, so the JPEG carries no EXIF.
Uint8List encodeThumbnailRgba(Uint8List rgba, int width, int height) {
  var image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgba.buffer,
    bytesOffset: rgba.offsetInBytes,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  final (tw, th) = targetSize(width, height, longSide: thumbnailMaxLongSide);
  if (tw != width || th != height) {
    image = img.copyResize(
      image,
      width: tw,
      height: th,
      interpolation: img.Interpolation.average,
    );
  }
  return img.encodeJpg(image, quality: thumbnailQuality);
}

/// Encodes a swatch thumbnail of [image] on an isolate, or null when its
/// pixels cannot be read. [image] is cloned first, so the caller may dispose
/// its own handle at any time.
Future<Uint8List?> encodeThumbnail(ui.Image image) async {
  ui.Image? own;
  try {
    own = image.clone();
    final data = await own.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    if (data == null) return null;
    final rgba = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    final width = own.width;
    final height = own.height;
    return await Isolate.run(() => encodeThumbnailRgba(rgba, width, height));
  } on Object {
    return null;
  } finally {
    own?.dispose();
  }
}

/// How thumbnails are encoded; tests can replace it.
final thumbnailEncoderProvider =
    Provider<Future<Uint8List?> Function(ui.Image)>((ref) => encodeThumbnail);
