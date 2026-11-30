import 'dart:math' as math;
import 'dart:ui';

import '../../core/color/oklab.dart' show normalizeHue;
import '../../core/wheel/wheel_layout.dart';

/// Space kept free at the top of the wheel for the fixed pointer, and around
/// the rest of the rim so the wheel stays round.
const double wheelPointerInset = 14;

/// Largest outer dot, as a fraction of the drawn wheel radius.
const double maxOuterDot = 0.09;

/// Largest neutral dot, as a fraction of the drawn wheel radius.
const double maxNeutralDot = 0.075;

/// Smallest touch target around a dot, in logical pixels.
const double minTouchTarget = 48;

/// A dot drawn on the unrotated wheel.
class WheelDot {
  const WheelDot(this.slot, this.centre, this.diameter, {required this.outer});

  final WheelSlot slot;
  final Offset centre;
  final double diameter;

  /// On the outer ring (else in the neutral disc).
  final bool outer;
}

/// Where each dot of a [WheelLayout] sits in a square of [size], before
/// rotation. Shared by the painter, hit-testing and the harmony overlay.
class WheelGeometry {
  WheelGeometry(this.layout, this.size)
    : centre = size.center(Offset.zero),
      radius = size.shortestSide / 2 - wheelPointerInset;

  final WheelLayout layout;
  final Size size;
  final Offset centre;

  /// The drawn wheel radius.
  final double radius;

  /// Radius of the neutral ring of dots.
  double get neutralRadius => neutralRingRadius * radius;

  /// Diameter of every neutral dot.
  double get neutralDotDiameter =>
      dotSize(neutralRadius, layout.neutrals.length, radius, maxNeutralDot);

  /// The outer dot [index].
  WheelDot outerDot(int index) {
    final slot = layout.outer[index];
    final distance = slot.radius * radius;
    final d = dotSize(distance, layout.outer.length, radius, maxOuterDot);
    return WheelDot(
      slot,
      pointAt(centre, slot.angle, distance - d / 2),
      d,
      outer: true,
    );
  }

  /// The neutral dot [index].
  WheelDot neutralDot(int index) {
    final slot = layout.neutrals[index];
    return WheelDot(
      slot,
      pointAt(centre, slot.angle, neutralRadius),
      neutralDotDiameter,
      outer: false,
    );
  }

  /// Every dot, outer ring first.
  Iterable<WheelDot> get dots sync* {
    for (var i = 0; i < layout.outer.length; i++) {
      yield outerDot(i);
    }
    for (var i = 0; i < layout.neutrals.length; i++) {
      yield neutralDot(i);
    }
  }

  /// The dot showing [code]: the outer ring first, then the neutrals.
  WheelDot? dotOf(String code) {
    final i = layout.indexOfCode(code);
    if (i != null) return outerDot(i);
    for (final (j, slot) in layout.neutrals.indexed) {
      if (slot.item.code == code) return neutralDot(j);
    }
    return null;
  }

  /// The dot whose touch target (at least [minTouchTarget] across) holds
  /// [point], nearest first; null when the point is off every dot.
  ///
  /// [point] is in the square's coordinates while the wheel is turned by
  /// [rotation] degrees clockwise.
  WheelDot? hitTest(Offset point, double rotation) {
    final p = rotate(point, -rotation);
    WheelDot? best;
    var bestDistance = double.infinity;
    for (final dot in dots) {
      final reach = math.max(dot.diameter, minTouchTarget) / 2;
      final d = (dot.centre - p).distance;
      if (d <= reach && d < bestDistance) {
        best = dot;
        bestDistance = d;
      }
    }
    return best;
  }

  /// [point] turned [degrees] clockwise about the centre.
  Offset rotate(Offset point, double degrees) {
    final a = degrees * math.pi / 180;
    final v = point - centre;
    final c = math.cos(a);
    final s = math.sin(a);
    return centre + Offset(v.dx * c - v.dy * s, v.dx * s + v.dy * c);
  }

  /// Degrees clockwise from 12 o'clock of [point] about the centre, [0, 360).
  double angleOf(Offset point) {
    final v = point - centre;
    return normalizeHue(math.atan2(v.dy, v.dx) * 180 / math.pi + 90);
  }

  /// About the slot's arc at [distance], capped at [cap] of the radius.
  static double dotSize(double distance, int count, double r, double cap) {
    if (count == 0) return 0;
    final arc = 2 * math.pi * distance / count;
    return math.min(arc * 0.9, cap * r);
  }

  /// The point [distance] from [centre] at [degrees] clockwise from 12.
  static Offset pointAt(Offset centre, double degrees, double distance) {
    final a = (degrees - 90) * math.pi / 180;
    return centre + Offset(math.cos(a), math.sin(a)) * distance;
  }
}
