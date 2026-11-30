import 'dart:math' as math;
import 'dart:ui';

import '../../core/color/oklab.dart' show normalizeHue;
import '../../core/wheel/wheel_layout.dart';

/// Space kept free at the top of the wheel for the fixed pointer, and around
/// the rest of the rim so the wheel stays round.
const double wheelPointerInset = 14;

/// Largest outer bar length, as a fraction of the drawn wheel radius.
const double maxOuterDot = 0.075;

/// Thickness of the neutral arc ring, as a fraction of the drawn radius.
const double maxNeutralDot = 0.07;

/// Smallest touch target around a pencil, in logical pixels.
const double minTouchTarget = 48;

/// Radius of the upright readout disc, as a fraction of the drawn radius.
const double readoutRadius = 0.36;

/// Where the outer bars' centres sit: a layout radius of [outerRingMin] maps
/// to [barBandInner], [outerRingMax] to [barBandOuter] (fractions of the
/// drawn radius). The layout itself is unchanged.
const double barBandInner = 0.58;
const double barBandOuter = 0.88;

/// The static neutral arc ring (fractions of the drawn radius).
const double neutralBandInner = 0.40;
const double neutralBandOuter = 0.47;

/// The neutral arcs run clockwise from 8 o'clock over the top to 4 o'clock,
/// dark to light, leaving a gap at 6 o'clock.
const double neutralArcStart = 240;
const double neutralArcSweep = 240;

/// Rim ticks, one per outer slot (fractions of the drawn radius).
const double tickInner = 0.955;
const double tickOuter = 0.975;

/// A pencil drawn on the wheel: an outer bar (in the rotating frame) or a
/// neutral arc (static).
class WheelDot {
  const WheelDot(
    this.slot,
    this.centre,
    this.diameter, {
    required this.outer,
    this.width = 0,
  });

  final WheelSlot slot;

  /// For an outer bar, its centre before rotation; for a neutral, its arc
  /// centre on screen (neutrals never rotate).
  final Offset centre;

  /// Bar length or neutral ring thickness.
  final double diameter;

  /// Bar thickness (outer bars only).
  final double width;

  /// On the outer ring (else a neutral arc).
  final bool outer;
}

/// Where each pencil of a [WheelLayout] sits in a square of [size]. Shared
/// by the painters, hit-testing and the harmony overlay.
class WheelGeometry {
  WheelGeometry(this.layout, this.size)
    : centre = size.center(Offset.zero),
      radius = size.shortestSide / 2 - wheelPointerInset;

  final WheelLayout layout;
  final Size size;
  final Offset centre;

  /// The drawn wheel radius.
  final double radius;

  /// Radius of the neutral arcs' centre line.
  double get neutralRadius =>
      (neutralBandInner + neutralBandOuter) / 2 * radius;

  /// Thickness of the neutral arc ring.
  double get neutralDotDiameter =>
      (neutralBandOuter - neutralBandInner) * radius;

  /// The drawn distance from the centre of a slot at layout [radiusFraction].
  double barDistance(double radiusFraction) {
    final t = (radiusFraction - outerRingMin) / (outerRingMax - outerRingMin);
    return (barBandInner + (barBandOuter - barBandInner) * t.clamp(0.0, 1.0)) *
        radius;
  }

  /// Bar length (radial).
  double get barLength => maxOuterDot * radius;

  /// Bar thickness: about 0.04 R, narrower when bars would touch.
  double get barWidth {
    final n = layout.outer.length;
    if (n == 0) return 0;
    final arc = 2 * math.pi * (barBandInner * radius - barLength / 2) / n;
    return math.max(1.5, math.min(0.04 * radius, arc * 0.7));
  }

  /// The outer bar [index], unrotated.
  WheelDot outerDot(int index) {
    final slot = layout.outer[index];
    return WheelDot(
      slot,
      pointAt(centre, slot.angle, barDistance(slot.radius)),
      barLength,
      width: barWidth,
      outer: true,
    );
  }

  /// The static arc of neutral [index]: its start and sweep in degrees
  /// clockwise from 12 o'clock.
  (double start, double sweep) neutralArc(int index) {
    final m = layout.neutrals.length;
    final each = neutralArcSweep / m;
    final gap = math.min(2.0, each * 0.2);
    return (neutralArcStart + index * each + gap / 2, each - gap);
  }

  /// The neutral [index] at its arc centre, on screen (never rotated).
  WheelDot neutralDot(int index) {
    final slot = layout.neutrals[index];
    final (start, sweep) = neutralArc(index);
    return WheelDot(
      slot,
      pointAt(centre, start + sweep / 2, neutralRadius),
      neutralDotDiameter,
      outer: false,
    );
  }

  /// Every pencil, outer ring first.
  Iterable<WheelDot> get dots sync* {
    for (var i = 0; i < layout.outer.length; i++) {
      yield outerDot(i);
    }
    for (var i = 0; i < layout.neutrals.length; i++) {
      yield neutralDot(i);
    }
  }

  /// The pencil showing [code] in the rotating frame, for drawing inside
  /// the rotating layer: an outer bar as is, a neutral counter-rotated by
  /// [rotation] so it lands on its static arc.
  WheelDot? dotOf(String code, {double rotation = 0}) {
    final i = layout.indexOfCode(code);
    if (i != null) return outerDot(i);
    for (final (j, slot) in layout.neutrals.indexed) {
      if (slot.item.code == code) {
        final d = neutralDot(j);
        return WheelDot(
          d.slot,
          rotate(d.centre, -rotation),
          d.diameter,
          outer: false,
        );
      }
    }
    return null;
  }

  /// The pencil whose touch target (at least [minTouchTarget] across)
  /// holds [point], nearest first; null when the point is off every pencil.
  ///
  /// [point] is in the square's coordinates while the wheel is turned by
  /// [rotation] degrees clockwise. Outer bars turn with the wheel; neutral
  /// arcs do not.
  WheelDot? hitTest(Offset point, double rotation) {
    final p = rotate(point, -rotation);
    WheelDot? best;
    var bestDistance = double.infinity;
    for (final dot in dots) {
      final reach = math.max(dot.diameter, minTouchTarget) / 2;
      final d = ((dot.outer ? p : point) - dot.centre).distance;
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

  /// The point [distance] from [centre] at [degrees] clockwise from 12.
  static Offset pointAt(Offset centre, double degrees, double distance) {
    final a = (degrees - 90) * math.pi / 180;
    return centre + Offset(math.cos(a), math.sin(a)) * distance;
  }
}
