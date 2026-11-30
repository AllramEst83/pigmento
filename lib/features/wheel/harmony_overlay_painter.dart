import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/harmony/harmony_engine.dart';
import '../../core/wheel/wheel_layout.dart';
import 'wheel_geometry.dart';

/// One dot the overlay marks.
@immutable
class OverlayPoint {
  const OverlayPoint({
    required this.code,
    required this.centre,
    required this.diameter,
    required this.isBase,
    required this.noClosePencil,
  });

  final String code;
  final Offset centre;
  final double diameter;
  final bool isBase;

  /// The slot had no pencil within ΔE 15; this is the nearest, for
  /// reference.
  final bool noClosePencil;
}

/// How the overlay joins its points.
enum OverlayShape {
  /// A line from the centre to each point.
  spokes,

  /// The points joined in order into a closed polygon.
  polygon,

  /// Rings only.
  rings,
}

/// What the overlay draws, in unrotated wheel coordinates.
@immutable
class OverlayPlan {
  const OverlayPlan({
    required this.centre,
    required this.shape,
    required this.points,
    this.startRadius = 0,
  });

  final Offset centre;

  /// Spokes start at the readout's edge, not the centre.
  final double startRadius;
  final OverlayShape shape;

  /// The base first, then the harmony slots in table order. Slots whose
  /// pencil is not on the wheel are left out.
  final List<OverlayPoint> points;
}

/// The overlay shape of [type].
OverlayShape overlayShapeOf(HarmonyType type) => switch (type) {
  HarmonyType.complementary ||
  HarmonyType.analogous ||
  HarmonyType.splitComplementary => OverlayShape.spokes,
  HarmonyType.triadic ||
  HarmonyType.tetradic ||
  HarmonyType.square => OverlayShape.polygon,
  HarmonyType.monochromatic => OverlayShape.rings,
};

/// Plans the overlay of [result] on [layout] at [size]. Points are found by
/// code: [baseCode] (the selection), then each slot's pencil, looked up on
/// the outer ring and then among the neutrals.
///
/// The overlay is drawn in the rotating frame; neutrals never rotate, so
/// they are placed by [rotation] onto their static arcs.
OverlayPlan planOverlay(
  HarmonyResult result,
  String baseCode,
  WheelLayout layout,
  Size size, {
  double rotation = 0,
}) {
  final geometry = WheelGeometry(layout, size);
  final points = <OverlayPoint>[];
  final base = geometry.dotOf(baseCode, rotation: rotation);
  if (base != null) {
    points.add(
      OverlayPoint(
        code: baseCode,
        centre: base.centre,
        diameter: base.diameter,
        isBase: true,
        noClosePencil: false,
      ),
    );
  }
  for (final slot in result.slots) {
    final code = slot.candidate?.item.code;
    if (code == null) continue;
    final dot = geometry.dotOf(code, rotation: rotation);
    if (dot == null) continue;
    points.add(
      OverlayPoint(
        code: code,
        centre: dot.centre,
        diameter: dot.diameter,
        isBase: false,
        noClosePencil: slot.noClosePencil,
      ),
    );
  }
  return OverlayPlan(
    centre: geometry.centre,
    startRadius: readoutRadius * geometry.radius,
    shape: overlayShapeOf(result.type),
    points: List.unmodifiable(points),
  );
}

/// Colours the overlay draws with, from the theme tokens.
@immutable
class OverlayStyle {
  const OverlayStyle({
    required this.stroke,
    required this.fill,
    required this.ring,
    required this.baseRing,
    required this.noClose,
  });

  /// `overlay-stroke`: lines and polygon edges.
  final Color stroke;

  /// `overlay-fill`: polygon fill.
  final Color fill;

  /// `on-surface`: slot rings.
  final Color ring;

  /// `wheel-pointer`: the base ring.
  final Color baseRing;

  /// `grade-far`: "no close pencil" rings and crosses.
  final Color noClose;

  @override
  bool operator ==(Object other) =>
      other is OverlayStyle &&
      other.stroke == stroke &&
      other.fill == fill &&
      other.ring == ring &&
      other.baseRing == baseRing &&
      other.noClose == noClose;

  @override
  int get hashCode => Object.hash(stroke, fill, ring, baseRing, noClose);
}

/// Draws a harmony over the unrotated wheel; it sits inside the rotating
/// layer, so it turns with the wheel without repainting.
class HarmonyOverlayPainter extends CustomPainter {
  HarmonyOverlayPainter({
    required this.result,
    required this.baseCode,
    required this.layout,
    required this.style,
    this.rotation = 0,
  });

  final HarmonyResult result;
  final String baseCode;
  final WheelLayout layout;
  final OverlayStyle style;

  /// The rotation the overlay is shown at; places neutrals on their static
  /// arcs. The overlay is hidden while the wheel moves.
  final double rotation;

  /// How many times [paint] ran. Exposed for tests.
  @visibleForTesting
  int paintCount = 0;

  /// The last plan painted. Exposed for tests.
  @visibleForTesting
  OverlayPlan? lastPlan;

  @override
  void paint(Canvas canvas, Size size) {
    paintCount++;
    final plan = planOverlay(
      result,
      baseCode,
      layout,
      size,
      rotation: rotation,
    );
    lastPlan = plan;
    final points = plan.points;
    if (points.isEmpty) return;

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = style.stroke;

    switch (plan.shape) {
      case OverlayShape.spokes:
        for (final p in points) {
          final v = p.centre - plan.centre;
          final len = v.distance;
          final from = len == 0
              ? plan.centre
              : plan.centre + v / len * math.min(plan.startRadius, len);
          _line(canvas, from, p.centre, line, dashed: true);
        }
      case OverlayShape.polygon:
        if (points.length >= 3) {
          final path = Path()
            ..moveTo(points.first.centre.dx, points.first.centre.dy);
          for (final p in points.skip(1)) {
            path.lineTo(p.centre.dx, p.centre.dy);
          }
          path.close();
          canvas.drawPath(path, Paint()..color = style.fill);
        }
        if (points.length >= 2) {
          for (var i = 0; i < points.length; i++) {
            final a = points[i];
            final b = points[(i + 1) % points.length];
            if (points.length == 2 && i == 1) break;
            _line(
              canvas,
              a.centre,
              b.centre,
              line,
              dashed: a.noClosePencil || b.noClosePencil,
            );
          }
        }
      case OverlayShape.rings:
        break;
    }

    for (final p in points) {
      _ring(canvas, p);
    }
  }

  void _ring(Canvas canvas, OverlayPoint p) {
    final radius = p.diameter / 2 + (p.isBase ? 5 : 4);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = p.noClosePencil
          ? style.noClose
          : (p.isBase ? style.baseRing : style.ring);
    if (p.noClosePencil) {
      _dashedCircle(canvas, p.centre, radius, ring);
      // "No close pencil": a cross beside the pencil.
      final c = p.centre + Offset(radius, -radius);
      const k = 3.5;
      canvas.drawLine(c + const Offset(-k, -k), c + const Offset(k, k), ring);
      canvas.drawLine(c + const Offset(-k, k), c + const Offset(k, -k), ring);
    } else {
      canvas.drawCircle(p.centre, radius, ring);
    }
  }

  static void _line(
    Canvas canvas,
    Offset a,
    Offset b,
    Paint paint, {
    required bool dashed,
  }) {
    if (!dashed) {
      canvas.drawLine(a, b, paint);
      return;
    }
    const dash = 6.0;
    const gap = 5.0;
    final length = (b - a).distance;
    if (length == 0) return;
    final dir = (b - a) / length;
    for (var t = 0.0; t < length; t += dash + gap) {
      canvas.drawLine(a + dir * t, a + dir * math.min(t + dash, length), paint);
    }
  }

  static void _dashedCircle(
    Canvas canvas,
    Offset centre,
    double radius,
    Paint paint,
  ) {
    final rect = Rect.fromCircle(center: centre, radius: radius);
    final dashes = math.max(6, (2 * math.pi * radius / 5).floor());
    final sweep = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep / 2, false, paint);
    }
  }

  /// Repaints only when the harmony, what it is drawn on, or the rotation
  /// it was shown at changes.
  @override
  bool shouldRepaint(HarmonyOverlayPainter oldDelegate) =>
      !identical(oldDelegate.result, result) ||
      oldDelegate.baseCode != baseCode ||
      !identical(oldDelegate.layout, layout) ||
      oldDelegate.style != style ||
      oldDelegate.rotation != rotation;
}
