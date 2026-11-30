import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../color/oklab.dart';
import '../color/srgb.dart';
import 'extraction_constants.dart';

/// A decoded, upright, downscaled photo ready for extraction.
///
/// Pixels are stored row-major. [linear] holds linear sRGB and [lab] OKLab,
/// both interleaved as three values per pixel; [opaque] is 1 for pixels that
/// take part in extraction and 0 for transparent ones.
class NormalizedImage {
  NormalizedImage({
    required this.width,
    required this.height,
    required this.linear,
    required this.lab,
    required this.opaque,
  }) : assert(linear.length == width * height * 3),
       assert(lab.length == width * height * 3),
       assert(opaque.length == width * height);

  final int width;
  final int height;
  final Float64List linear;
  final Float64List lab;
  final Uint8List opaque;

  int get pixelCount => width * height;

  OkLab labAt(int index) =>
      OkLab(lab[index * 3], lab[index * 3 + 1], lab[index * 3 + 2]);

  /// Pixel index under the normalised spot ([x], [y]) in [0, 1].
  /// Throws [RangeError] outside that range.
  int indexAt(double x, double y) {
    if (!(x >= 0 && x <= 1)) throw RangeError.range(x, 0, 1, 'x');
    if (!(y >= 0 && y <= 1)) throw RangeError.range(y, 0, 1, 'y');
    final px = (x * width).floor().clamp(0, width - 1);
    final py = (y * height).floor().clamp(0, height - 1);
    return py * width + px;
  }

  /// Normalised centre of the pixel at [index].
  (double, double) centerOf(int index) =>
      (((index % width) + 0.5) / width, ((index ~/ width) + 0.5) / height);
}

final Float64List _srgbByteToLinear = Float64List.fromList([
  for (var i = 0; i < 256; i++) srgbToLinear(i / 255),
]);

/// Decodes [bytes], bakes in the EXIF orientation and area-downscales so the
/// long side is at most [longSide]. Each output pixel averages, in linear
/// light, only the source pixels of its block with alpha ≥ [alphaThreshold];
/// it is opaque when at least half of the block's pixels are.
///
/// Throws [FormatException] when [bytes] is not a decodable image.
NormalizedImage normalizeImage(
  Uint8List bytes, {
  int longSide = normalizeLongSide,
}) {
  if (longSide < 1) throw ArgumentError.value(longSide, 'longSide');
  img.Image? decoded;
  try {
    decoded = img.decodeImage(bytes);
  } on Object catch (e) {
    throw FormatException('Could not decode image: $e');
  }
  if (decoded == null || decoded.width == 0 || decoded.height == 0) {
    throw const FormatException('Not a supported image');
  }
  final upright = img.bakeOrientation(decoded);
  final rgba = upright
      .convert(format: img.Format.uint8, numChannels: 4)
      .getBytes(order: img.ChannelOrder.rgba);
  return normalizeRgba(upright.width, upright.height, rgba, longSide: longSide);
}

/// Area-downscales already upright, straight-alpha RGBA pixels ([width] ×
/// [height], row-major, 4 bytes per pixel) so the long side is at most
/// [longSide]; see [normalizeImage] for how blocks are averaged.
///
/// Throws [ArgumentError] when the size is empty or does not match
/// [rgba]'s length, or when [longSide] is less than 1.
NormalizedImage normalizeRgba(
  int width,
  int height,
  Uint8List rgba, {
  int longSide = normalizeLongSide,
}) {
  if (longSide < 1) throw ArgumentError.value(longSide, 'longSide');
  if (width < 1) throw ArgumentError.value(width, 'width');
  if (height < 1) throw ArgumentError.value(height, 'height');
  if (rgba.length != width * height * 4) {
    throw ArgumentError.value(
      rgba.length,
      'rgba.length',
      'must be width × height × 4 (${width * height * 4})',
    );
  }
  final sw = width;
  final sh = height;

  final srcLong = sw > sh ? sw : sh;
  final int dw;
  final int dh;
  if (srcLong <= longSide) {
    dw = sw;
    dh = sh;
  } else {
    dw = (sw * longSide / srcLong).round().clamp(1, longSide);
    dh = (sh * longSide / srcLong).round().clamp(1, longSide);
  }

  final n = dw * dh;
  final linear = Float64List(n * 3);
  final lab = Float64List(n * 3);
  final opaque = Uint8List(n);
  for (var oy = 0; oy < dh; oy++) {
    final y0 = oy * sh ~/ dh;
    final y1 = ((oy + 1) * sh ~/ dh).clamp(y0 + 1, sh);
    for (var ox = 0; ox < dw; ox++) {
      final x0 = ox * sw ~/ dw;
      final x1 = ((ox + 1) * sw ~/ dw).clamp(x0 + 1, sw);
      var r = 0.0, g = 0.0, b = 0.0, opaqueSum = 0;
      for (var y = y0; y < y1; y++) {
        var p = (y * sw + x0) * 4;
        for (var x = x0; x < x1; x++, p += 4) {
          if (rgba[p + 3] < alphaThreshold) continue;
          opaqueSum++;
          r += _srgbByteToLinear[rgba[p]];
          g += _srgbByteToLinear[rgba[p + 1]];
          b += _srgbByteToLinear[rgba[p + 2]];
        }
      }
      final o = oy * dw + ox;
      final area = (x1 - x0) * (y1 - y0);
      if (opaqueSum == 0 || opaqueSum * 2 < area) continue;
      opaque[o] = 1;
      _store(linear, lab, o, r / opaqueSum, g / opaqueSum, b / opaqueSum);
    }
  }
  return NormalizedImage(
    width: dw,
    height: dh,
    linear: linear,
    lab: lab,
    opaque: opaque,
  );
}

void _store(
  Float64List linear,
  Float64List lab,
  int i,
  double r,
  double g,
  double b,
) {
  linear[i * 3] = r;
  linear[i * 3 + 1] = g;
  linear[i * 3 + 2] = b;
  final c = OkLab.fromLinearRgb(LinearRgb(r, g, b));
  lab[i * 3] = c.l;
  lab[i * 3 + 1] = c.a;
  lab[i * 3 + 2] = c.b;
}

/// Indices of the opaque pixels in the (2·[sampleRadius] + 1)² window
/// around ([x], [y]).
List<int> _window(NormalizedImage image, double x, double y) {
  final centre = image.indexAt(x, y);
  final cx = centre % image.width;
  final cy = centre ~/ image.width;
  return [
    for (var dy = -sampleRadius; dy <= sampleRadius; dy++)
      for (var dx = -sampleRadius; dx <= sampleRadius; dx++)
        if (cx + dx >= 0 &&
            cx + dx < image.width &&
            cy + dy >= 0 &&
            cy + dy < image.height &&
            image.opaque[(cy + dy) * image.width + cx + dx] == 1)
          (cy + dy) * image.width + cx + dx,
  ];
}

/// Mean OKLab of the opaque pixels in the (2·[sampleRadius] + 1)² window at
/// ([x], [y]), or null
/// when all of them are transparent. Throws [RangeError] when [x] or [y] is
/// outside [0, 1].
OkLab? sampleAt(NormalizedImage image, double x, double y) {
  final idx = _window(image, x, y);
  if (idx.isEmpty) return null;
  var l = 0.0, a = 0.0, b = 0.0;
  for (final i in idx) {
    l += image.lab[i * 3];
    a += image.lab[i * 3 + 1];
    b += image.lab[i * 3 + 2];
  }
  return OkLab(l / idx.length, a / idx.length, b / idx.length);
}

/// The von Kries channel gains (red, green, blue) that make the mean of the
/// (2·[sampleRadius] + 1)² window at ([x], [y]) a neutral grey of the same
/// luminance, or null when the window is fully transparent or has a channel
/// below [whiteBalanceMinChannel]. Throws [RangeError] when [x] or [y] is
/// outside [0, 1].
(double, double, double)? whiteBalanceGains(
  NormalizedImage image,
  double x,
  double y,
) {
  final idx = _window(image, x, y);
  if (idx.isEmpty) return null;
  var r = 0.0, g = 0.0, b = 0.0;
  for (final i in idx) {
    r += image.linear[i * 3];
    g += image.linear[i * 3 + 1];
    b += image.linear[i * 3 + 2];
  }
  r /= idx.length;
  g /= idx.length;
  b /= idx.length;
  if (r < whiteBalanceMinChannel ||
      g < whiteBalanceMinChannel ||
      b < whiteBalanceMinChannel) {
    return null;
  }
  // Rec. 709 / sRGB luminance of the reference.
  final lum = 0.2126 * r + 0.7152 * g + 0.0722 * b;
  return (lum / r, lum / g, lum / b);
}

/// Von Kries white balance on linear RGB: scales each channel so the mean of
/// the (2·[sampleRadius] + 1)² window at ([x], [y]) becomes a neutral grey of the same luminance.
/// Scaled channels are clipped to 0..1.
///
/// Returns [image] unchanged when the window is fully transparent or has a
/// channel below [whiteBalanceMinChannel]. Throws [RangeError] when [x] or
/// [y] is outside [0, 1].
NormalizedImage whiteBalance(NormalizedImage image, double x, double y) {
  final gains = whiteBalanceGains(image, x, y);
  if (gains == null) return image;
  final (gr, gg, gb) = gains;

  final n = image.pixelCount;
  final linear = Float64List(n * 3);
  final lab = Float64List(n * 3);
  for (var i = 0; i < n; i++) {
    if (image.opaque[i] == 0) continue;
    _store(
      linear,
      lab,
      i,
      (image.linear[i * 3] * gr).clamp(0.0, 1.0),
      (image.linear[i * 3 + 1] * gg).clamp(0.0, 1.0),
      (image.linear[i * 3 + 2] * gb).clamp(0.0, 1.0),
    );
  }
  return NormalizedImage(
    width: image.width,
    height: image.height,
    linear: linear,
    lab: lab,
    opaque: Uint8List.fromList(image.opaque),
  );
}

/// Full-resolution RGBA pixels (row-major, 4 bytes per pixel, straight
/// alpha) of the displayed photo, for picks finer than [NormalizedImage]'s
/// grid (aiming with the magnifier).
class RgbaPixels {
  RgbaPixels({required this.width, required this.height, required this.rgba})
    : assert(rgba.length == width * height * 4);

  final int width;
  final int height;
  final Uint8List rgba;

  /// Pixel column and row under the normalised spot ([x], [y]) in [0, 1].
  /// Throws [RangeError] outside that range.
  (int, int) pixelAt(double x, double y) {
    if (!(x >= 0 && x <= 1)) throw RangeError.range(x, 0, 1, 'x');
    if (!(y >= 0 && y <= 1)) throw RangeError.range(y, 0, 1, 'y');
    return (
      (x * width).floor().clamp(0, width - 1),
      (y * height).floor().clamp(0, height - 1),
    );
  }

  /// Mean OKLab, in linear light, of the pixels with alpha ≥
  /// [alphaThreshold] in the (2·[fineSampleRadius] + 1)² window at ([x],
  /// [y]), with the white-balance [gains] applied (clipped to 0..1) when
  /// given; null when the whole window is transparent. Throws [RangeError]
  /// when [x] or [y] is outside [0, 1].
  OkLab? sample(double x, double y, {(double, double, double)? gains}) {
    final (cx, cy) = pixelAt(x, y);
    var r = 0.0, g = 0.0, b = 0.0;
    var n = 0;
    for (var dy = -fineSampleRadius; dy <= fineSampleRadius; dy++) {
      for (var dx = -fineSampleRadius; dx <= fineSampleRadius; dx++) {
        final px = cx + dx, py = cy + dy;
        if (px < 0 || px >= width || py < 0 || py >= height) continue;
        final o = (py * width + px) * 4;
        if (rgba[o + 3] < alphaThreshold) continue;
        r += _srgbByteToLinear[rgba[o]];
        g += _srgbByteToLinear[rgba[o + 1]];
        b += _srgbByteToLinear[rgba[o + 2]];
        n++;
      }
    }
    if (n == 0) return null;
    r /= n;
    g /= n;
    b /= n;
    if (gains != null) {
      r = (r * gains.$1).clamp(0.0, 1.0);
      g = (g * gains.$2).clamp(0.0, 1.0);
      b = (b * gains.$3).clamp(0.0, 1.0);
    }
    return OkLab.fromLinearRgb(LinearRgb(r, g, b));
  }
}
