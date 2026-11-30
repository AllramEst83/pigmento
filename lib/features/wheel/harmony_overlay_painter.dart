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
  });

  final Offset centre;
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
OverlayPlan planOverlay(
  HarmonyResult result,
  String baseCode,
  WheelLayout layout,
  Size size,
) {
  final geometry = WheelGeometry(layout, size);
  final points = <OverlayPoint>[];
  final base = geometry.dotOf(baseCode);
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
    final dot = geometry.dotOf(code);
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
    shape: overlayShapeOf(result.type),
    points: List.unmodifiable(points),
  );
}

/// Draws a harmony over the unrotated wheel; it sits inside the rotating
/// layer, so it turns with the wheel without repainting.
class HarmonyOverlayPainter extends CustomPainter {
  HarmonyOverlayPainter({
    required this.result,
    required this.baseCode,
    required this.layout,
    required this.color,
  });

  final HarmonyResult result;
  final String baseCode;
  final WheelLayout layout;
  final Color color;

  /// How many times [paint] ran. Exposed for tests.
  @visibleForTesting
  int paintCount = 0;

  /// The last plan painted. Exposed for tests.
  @visibleForTesting
  OverlayPlan? lastPlan;

  @override
  void paint(Canvas canvas, Size size) {
    paintCount++;
    final plan = planOverlay(result, baseCode, layout, size);
    lastPlan = plan;
    final points = plan.points;
    if (points.isEmpty) return;

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.85);

    switch (plan.shape) {
      case OverlayShape.spokes:
        for (final p in points) {
          _line(canvas, plan.centre, p.centre, line, dashed: p.noClosePencil);
        }
      case OverlayShape.polygon:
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
    final radius = p.diameter / 2 + (p.isBase ? 4 : 3);
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = const Color(0xFF000000);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFFFFFFFF);
    if (p.noClosePencil) {
      _dashedCircle(canvas, p.centre, radius, outline);
      _dashedCircle(canvas, p.centre, radius, ring);
      // "No close pencil": a cross beside the dot.
      final c = p.centre + Offset(radius, -radius);
      const k = 4.0;
      for (final paint in [outline, ring]) {
        canvas.drawLine(
          c + const Offset(-k, -k),
          c + const Offset(k, k),
          paint,
        );
        canvas.drawLine(
          c + const Offset(-k, k),
          c + const Offset(k, -k),
          paint,
        );
      }
    } else {
      canvas.drawCircle(p.centre, radius, outline);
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

  /// Repaints only when the harmony (or what it is drawn on) changes;
  /// rotation never reaches this painter.
  @override
  bool shouldRepaint(HarmonyOverlayPainter oldDelegate) =>
      !identical(oldDelegate.result, result) ||
      oldDelegate.baseCode != baseCode ||
      !identical(oldDelegate.layout, layout) ||
      oldDelegate.color != color;
}
