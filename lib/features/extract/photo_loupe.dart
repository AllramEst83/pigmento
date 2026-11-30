import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/extraction/extraction_constants.dart';
import '../../core/extraction/normalize.dart';

/// Diameter of the magnifier, in logical pixels.
const double loupeSize = 128;

/// How much the magnifier enlarges the photo as shown on screen.
const double loupeMagnification = 5;

/// The least the magnifier shows a display pixel at, in logical pixels, so
/// single pixels stay visible on a photo shown smaller than its pixels.
const double loupeMinPixelSize = 4;

/// Gap between the finger and the magnifier's edge, so the finger never
/// covers it.
const double loupeFingerGap = 40;

/// Width of the ring that shows the colour a release adds.
const double loupeRingWidth = 8;

/// Reads the full-resolution RGBA pixels of [image] for magnifier picks.
Future<RgbaPixels?> readPixels(ui.Image image) async {
  final data = await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  );
  if (data == null) return null;
  return RgbaPixels(
    width: image.width,
    height: image.height,
    rgba: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
  );
}

/// Where the magnifier's centre goes for a finger at [finger], inside
/// [bounds] (the screen, less its system insets): above the finger, or below
/// it when there is no room above; always fully inside [bounds]
/// horizontally.
Offset loupeCenterFor(Offset finger, Rect bounds) {
  const half = loupeSize / 2;
  const lift = half + loupeFingerGap;
  var y = finger.dy - lift;
  if (y - half < bounds.top) y = finger.dy + lift;
  final x = finger.dx.clamp(bounds.left + half, bounds.right - half);
  y = y.clamp(
    bounds.top + half,
    math.max(bounds.top + half, bounds.bottom - half),
  );
  return Offset(x, y);
}

/// A round magnifier over [image] centred on the image point [center] (in
/// image pixels), [pixelSize] logical pixels per image pixel. A crosshair
/// and a box mark the pixels a release samples; the ring shows [ringColor],
/// the colour that release adds (or a neutral ring when null).
class PhotoLoupe extends StatelessWidget {
  const PhotoLoupe({
    super.key,
    required this.image,
    required this.center,
    required this.pixelSize,
    required this.ringColor,
    this.greyscale,
  });

  final ui.Image image;
  final Offset center;
  final double pixelSize;
  final Color? ringColor;

  /// Applied to the magnified photo (the value check's greyscale).
  final ColorFilter? greyscale;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: SizedBox.square(
          key: const ValueKey('photo-loupe'),
          dimension: loupeSize,
          child: CustomPaint(
            painter: LoupePainter(
              image: image,
              center: center,
              pixelSize: pixelSize,
              ringColor: ringColor ?? Theme.of(context).colorScheme.surface,
              greyscale: greyscale,
            ),
          ),
        ),
      ),
    );
  }
}

class LoupePainter extends CustomPainter {
  LoupePainter({
    required this.image,
    required this.center,
    required this.pixelSize,
    required this.ringColor,
    this.greyscale,
  });

  final ui.Image image;
  final Offset center;
  final double pixelSize;
  final Color ringColor;
  final ColorFilter? greyscale;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final inner = radius - loupeRingWidth;

    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: inner)));
    canvas.drawColor(Colors.black, BlendMode.src);
    final src = Rect.fromCenter(
      center: center,
      width: size.width / pixelSize,
      height: size.height / pixelSize,
    );
    canvas.drawImageRect(
      image,
      src,
      Offset.zero & size,
      Paint()
        ..filterQuality = FilterQuality.none
        ..colorFilter = greyscale,
    );

    // The sampled pixels: a box, and a crosshair whose arms stop short of
    // it so the picked pixels stay visible. Each stroke is drawn dark then
    // light, so it reads on any colour.
    final box = Rect.fromCenter(
      center: c,
      width: (2 * fineSampleRadius + 1) * pixelSize,
      height: (2 * fineSampleRadius + 1) * pixelSize,
    );
    final gap = box.width / 2 + 3;
    final arms = [
      (Offset(c.dx, c.dy - inner), Offset(c.dx, c.dy - gap)),
      (Offset(c.dx, c.dy + gap), Offset(c.dx, c.dy + inner)),
      (Offset(c.dx - inner, c.dy), Offset(c.dx - gap, c.dy)),
      (Offset(c.dx + gap, c.dy), Offset(c.dx + inner, c.dy)),
    ];
    for (final (width, color) in [(3.0, Colors.black54), (1.0, Colors.white)]) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = color;
      for (final (a, b) in arms) {
        canvas.drawLine(a, b, paint);
      }
      canvas.drawRect(box, paint);
    }
    canvas.restore();

    // The ring in the colour a release adds, with dark and light edges.
    canvas.drawCircle(
      c,
      radius - loupeRingWidth / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = loupeRingWidth
        ..color = ringColor,
    );
    for (final (r, color) in [
      (radius - 0.5, Colors.black54),
      (inner, Colors.white),
    ]) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(LoupePainter old) =>
      old.image != image ||
      old.center != center ||
      old.pixelSize != pixelSize ||
      old.ringColor != ringColor ||
      old.greyscale != greyscale;
}
