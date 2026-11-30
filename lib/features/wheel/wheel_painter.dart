import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/wheel/wheel_layout.dart';
import '../../ui/context_ext.dart';
import '../../ui/tokens/pigmento_text.dart';
import '../../ui/tokens/pigmento_tokens.dart';
import '../pencils/pencil_tile.dart' show colorFromHex;
import 'wheel_geometry.dart';

export 'wheel_geometry.dart' show wheelPointerInset, maxOuterDot, maxNeutralDot;

/// Opacity of dimmed and missing pencils.
const double dimmedOpacity = Opacities.missing;

/// Below this side the ring scale labels hide.
const double minSideForRingLabels = 300;

/// Theme colours the wheel pictures depend on.
@immutable
class WheelStyle {
  const WheelStyle({
    required this.surface,
    required this.grid,
    required this.tick,
    required this.pointer,
    required this.readout,
    required this.readoutEdge,
  });

  factory WheelStyle.of(ThemeData theme) {
    final s = theme.colorScheme;
    final p = pigmentoColorsOf(theme);
    return WheelStyle(
      surface: s.surface,
      grid: p.wheelGrid,
      tick: p.wheelTick,
      pointer: p.wheelPointer,
      readout: s.surfaceContainerLow,
      readoutEdge: s.outlineVariant,
    );
  }

  /// Knock-out around each bar, so neighbours never blend.
  final Color surface;

  /// Rings (decorative, below 3:1 on purpose).
  final Color grid;

  /// Rim ticks, spokes and scale labels.
  final Color tick;

  /// The pointer and selection rings.
  final Color pointer;
  final Color readout;
  final Color readoutEdge;

  @override
  bool operator ==(Object other) =>
      other is WheelStyle &&
      other.surface == surface &&
      other.grid == grid &&
      other.tick == tick &&
      other.pointer == pointer &&
      other.readout == readout &&
      other.readoutEdge == readoutEdge;

  @override
  int get hashCode =>
      Object.hash(surface, grid, tick, pointer, readout, readoutEdge);
}

/// Draws the rotating part of a [WheelLayout], unrotated: family spokes,
/// rim ticks and one radial bar per pencil. Recorded once per size into a
/// [ui.Picture] and replayed; rotation is applied outside, as a transform.
class WheelPainter extends CustomPainter {
  WheelPainter({required this.layout, required this.style});

  final WheelLayout layout;
  final WheelStyle style;

  ui.Picture? _picture;
  Size? _pictureSize;

  /// How many times [paint] ran. Exposed for tests.
  int paintCount = 0;

  /// How many times the picture was recorded. Exposed for tests.
  int recordCount = 0;

  @override
  void paint(Canvas canvas, Size size) {
    paintCount++;
    if (_picture == null || _pictureSize != size) {
      _picture?.dispose();
      _picture = _record(size);
      _pictureSize = size;
      recordCount++;
    }
    canvas.drawPicture(_picture!);
  }

  /// Releases the cached picture.
  void dispose() {
    _picture?.dispose();
    _picture = null;
    _pictureSize = null;
  }

  @override
  bool shouldRepaint(WheelPainter oldDelegate) =>
      !identical(oldDelegate.layout, layout) || oldDelegate.style != style;

  ui.Picture _record(Size size) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final geometry = WheelGeometry(layout, size);
    if (geometry.radius > 0) _draw(canvas, geometry);
    return recorder.endRecording();
  }

  void _draw(Canvas canvas, WheelGeometry g) {
    final c = g.centre;
    final r = g.radius;
    final n = layout.outer.length;

    // A spoke at every hue-family boundary; a dashed one at the warm/cool
    // split. They replace the old tinted sectors: the chrome stays grey.
    final spoke = Paint()
      ..color = style.tick.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    for (final s in layout.sectors) {
      if (layout.sectors.length < 2) break;
      final from = WheelGeometry.pointAt(c, s.startAngle, 0.53 * r);
      final to = WheelGeometry.pointAt(c, s.startAngle, 0.98 * r);
      if (s.temperature != null) {
        _dashedLine(canvas, from, to, spoke);
      } else {
        canvas.drawLine(from, to, spoke);
      }
    }

    // One rim tick per slot: one step is one pencil.
    final tick = Paint()
      ..color = style.tick
      ..strokeWidth = 1;
    for (var i = 0; i < n; i++) {
      final a = layout.outer[i].angle;
      canvas.drawLine(
        WheelGeometry.pointAt(c, a, tickInner * r),
        WheelGeometry.pointAt(c, a, tickOuter * r),
        tick,
      );
    }

    for (var i = 0; i < n; i++) {
      _drawBar(canvas, g, g.outerDot(i));
    }
  }

  void _drawBar(Canvas canvas, WheelGeometry g, WheelDot dot) {
    final slot = dot.slot;
    final half = dot.diameter / 2;
    final a = WheelGeometry.pointAt(
      g.centre,
      slot.angle,
      (dot.centre - g.centre).distance - half,
    );
    final b = WheelGeometry.pointAt(
      g.centre,
      slot.angle,
      (dot.centre - g.centre).distance + half,
    );
    final colour = colorFromHex(slot.item.hex);
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = style.surface
        ..strokeWidth = dot.width + 2.4
        ..strokeCap = StrokeCap.round,
    );
    if (slot.missing) {
      // Hollow, dashed outline in the pencil colour.
      final rect = Rect.fromCenter(
        center: dot.centre,
        width: dot.width,
        height: dot.diameter + dot.width,
      );
      canvas.save();
      canvas.translate(dot.centre.dx, dot.centre.dy);
      canvas.rotate(slot.angle * math.pi / 180);
      canvas.translate(-dot.centre.dx, -dot.centre.dy);
      final path = Path()
        ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(dot.width)));
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = colour;
      for (final m in path.computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 4) {
          canvas.drawPath(m.extractPath(d, d + 2.5), paint);
        }
      }
      canvas.restore();
      return;
    }
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = colour.withValues(alpha: slot.dimmed ? dimmedOpacity : 1)
        ..strokeWidth = dot.width
        ..strokeCap = StrokeCap.round,
    );
  }

  static void _dashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    final length = (b - a).distance;
    if (length == 0) return;
    final dir = (b - a) / length;
    for (var t = 0.0; t < length; t += 9) {
      canvas.drawLine(a + dir * t, a + dir * math.min(t + 5, length), paint);
    }
  }
}

/// The upright, non-rotating part of the wheel: rings with scale labels,
/// the static neutral arcs, the pointer and the selection ring.
class WheelChromePainter extends CustomPainter {
  WheelChromePainter({
    required this.layout,
    required this.style,
    required this.ringMode,
    this.selectedOuter,
    this.selectedNeutral,
    this.rotation = 0,
    this.foreground = false,
  });

  final WheelLayout layout;
  final WheelStyle style;
  final RingMode ringMode;

  /// Paints the layer over the bars (pointer, selection ring) instead of
  /// the one under them (rings, labels, neutral arcs, readout disc).
  final bool foreground;

  /// The outer slot under the pointer, ringed when the wheel is still.
  final int? selectedOuter;

  /// The tapped neutral, ringed.
  final int? selectedNeutral;

  /// The current rotation, used to place the selection ring.
  final double rotation;

  @override
  void paint(Canvas canvas, Size size) {
    final g = WheelGeometry(layout, size);
    final c = g.centre;
    final r = g.radius;
    if (r <= 0) return;
    if (foreground) {
      _paintForeground(canvas, size, g);
      return;
    }

    // Five rings across the bar band, labelled at 7 o'clock.
    final grid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = style.grid;
    final showLabels = size.shortestSide >= minSideForRingLabels;
    for (var k = 0; k <= 4; k++) {
      final t = k / 4;
      final d = g.barDistance(outerRingMin + (outerRingMax - outerRingMin) * t);
      canvas.drawCircle(c, d, grid);
      if (showLabels) {
        final prefix = ringMode == RingMode.hue ? 'C' : 'L';
        final label = switch (k) {
          0 => '$prefix 0',
          4 => ringMode == RingMode.hue ? '$prefix max' : '$prefix 1',
          _ => '.${(t * 100).round()}',
        };
        _text(canvas, label, WheelGeometry.pointAt(c, 212, d));
      }
    }

    // Static neutral arcs, dark at 8 o'clock to light at 4 o'clock.
    final m = layout.neutrals.length;
    if (m > 0) {
      final rect = Rect.fromCircle(center: c, radius: g.neutralRadius);
      for (var i = 0; i < m; i++) {
        final slot = layout.neutrals[i];
        final (start, sweep) = g.neutralArc(i);
        canvas.drawArc(
          rect,
          _rad(start - 90),
          _rad(sweep),
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = g.neutralDotDiameter
            ..color = colorFromHex(slot.item.hex)
                .withValues(alpha: slot.dimmed ? dimmedOpacity : 1),
        );
      }
      if (showLabels) {
        _text(canvas, 'N', WheelGeometry.pointAt(c, 180, g.neutralRadius));
      }
    }

    // The readout disc behind the centre.
    canvas.drawCircle(c, readoutRadius * r, Paint()..color = style.readout);
    canvas.drawCircle(
      c,
      readoutRadius * r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = style.readoutEdge,
    );
  }

  void _paintForeground(Canvas canvas, Size size, WheelGeometry g) {
    final c = g.centre;
    final r = g.radius;
    final m = layout.neutrals.length;

    // Pointer at 12 o'clock.
    final x = size.width / 2;
    final top = c.dy - r - wheelPointerInset;
    canvas.drawPath(
      Path()
        ..moveTo(x - wheelPointerInset * 0.6, top)
        ..lineTo(x + wheelPointerInset * 0.6, top)
        ..lineTo(x, top + wheelPointerInset)
        ..close(),
      Paint()..color = style.pointer,
    );

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = style.pointer;
    if (selectedNeutral case final i? when i < m) {
      final (start, sweep) = g.neutralArc(i);
      final half = g.neutralDotDiameter / 2 + 3;
      final path = Path()
        ..addArc(
          Rect.fromCircle(center: c, radius: g.neutralRadius + half),
          _rad(start - 90),
          _rad(sweep),
        )
        ..arcTo(
          Rect.fromCircle(center: c, radius: g.neutralRadius - half),
          _rad(start + sweep - 90),
          -_rad(sweep),
          false,
        )
        ..close();
      canvas.drawPath(path, ring);
    } else if (selectedOuter case final i? when i < layout.outer.length) {
      final dot = g.outerDot(i);
      final at = g.rotate(dot.centre, rotation);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: at,
            width: dot.width + 8,
            height: dot.diameter + dot.width + 8,
          ),
          Radius.circular(dot.width / 2 + 4),
        ),
        ring,
      );
    }
  }

  void _text(Canvas canvas, String text, Offset at) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: PigmentoText.dataXsmall.copyWith(color: style.tick, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
    tp.dispose();
  }

  static double _rad(double degrees) => degrees * math.pi / 180;

  @override
  bool shouldRepaint(WheelChromePainter old) =>
      !identical(old.layout, layout) ||
      old.style != style ||
      old.ringMode != ringMode ||
      old.selectedOuter != selectedOuter ||
      old.selectedNeutral != selectedNeutral ||
      old.rotation != rotation ||
      old.foreground != foreground;
}
