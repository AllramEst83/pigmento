import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/wheel/hue_family.dart';
import '../../core/wheel/wheel_layout.dart';
import '../pencils/pencil_tile.dart' show colorFromHex;
import 'wheel_geometry.dart';

export 'wheel_geometry.dart' show wheelPointerInset, maxOuterDot, maxNeutralDot;

/// Opacity of dimmed dots.
const double dimmedOpacity = 0.28;

/// Theme colours the wheel picture depends on.
@immutable
class WheelStyle {
  const WheelStyle({
    required this.disc,
    required this.neutralDisc,
    required this.outline,
    required this.dash,
  });

  factory WheelStyle.of(ThemeData theme) {
    final s = theme.colorScheme;
    return WheelStyle(
      disc: s.surfaceContainerLow,
      neutralDisc: s.surfaceContainerHigh,
      outline: s.outlineVariant,
      dash: s.onSurfaceVariant,
    );
  }

  final Color disc;
  final Color neutralDisc;
  final Color outline;
  final Color dash;

  @override
  bool operator ==(Object other) =>
      other is WheelStyle &&
      other.disc == disc &&
      other.neutralDisc == neutralDisc &&
      other.outline == outline &&
      other.dash == dash;

  @override
  int get hashCode => Object.hash(disc, neutralDisc, outline, dash);
}

/// Tint of a hue-family sector.
const Map<HueFamily, Color> familyTints = {
  HueFamily.red: Color(0xFFE53935),
  HueFamily.orange: Color(0xFFFB8C00),
  HueFamily.yellow: Color(0xFFFDD835),
  HueFamily.green: Color(0xFF43A047),
  HueFamily.blue: Color(0xFF1E88E5),
  HueFamily.violet: Color(0xFF8E24AA),
  HueFamily.brown: Color(0xFF795548),
  HueFamily.grey: Color(0xFF9E9E9E),
};

/// Tint of a warm/cool half.
const Map<Temperature, Color> temperatureTints = {
  Temperature.warm: Color(0xFFFF7043),
  Temperature.cool: Color(0xFF42A5F5),
};

const double _sectorOpacity = 0.16;

/// Draws a [WheelLayout] unrotated. The geometry is recorded once per size
/// into a [ui.Picture] and replayed; rotation is applied outside, as a
/// transform, so it never reaches this painter.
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

  void _draw(Canvas canvas, WheelGeometry geometry) {
    final centre = geometry.centre;
    final r = geometry.radius;
    canvas.drawCircle(centre, r, Paint()..color = style.disc);

    // Sector tints over the outer ring band.
    final band = (outerRingMax - outerRingMin + maxOuterDot) * r;
    final bandRadius = r - band / 2;
    final bandRect = Rect.fromCircle(center: centre, radius: bandRadius);
    for (final s in layout.sectors) {
      final tint = s.family != null
          ? familyTints[s.family]!
          : temperatureTints[s.temperature]!;
      canvas.drawArc(
        bandRect,
        _rad(s.startAngle - 90),
        _rad(s.sweep),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = band
          ..color = tint.withValues(alpha: _sectorOpacity),
      );
    }

    // Neutral disc.
    canvas.drawCircle(
      centre,
      geometry.neutralRadius + geometry.neutralDotDiameter / 2 + 4,
      Paint()..color = style.neutralDisc,
    );
    for (var i = 0; i < layout.neutrals.length; i++) {
      final dot = geometry.neutralDot(i);
      _drawDot(canvas, dot.centre, dot.diameter, dot.slot);
    }

    for (var i = 0; i < layout.outer.length; i++) {
      final dot = geometry.outerDot(i);
      _drawDot(canvas, dot.centre, dot.diameter, dot.slot);
    }
  }

  void _drawDot(Canvas canvas, Offset at, double diameter, WheelSlot slot) {
    final radius = diameter / 2;
    final opacity = slot.dimmed ? dimmedOpacity : 1.0;
    canvas.drawCircle(
      at,
      radius,
      Paint()..color = colorFromHex(slot.item.hex).withValues(alpha: opacity),
    );
    if (slot.missing) {
      _dashedCircle(canvas, at, radius + 1.5, style.dash);
    } else {
      canvas.drawCircle(
        at,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.75
          ..color = style.outline.withValues(alpha: opacity),
      );
    }
  }

  static void _dashedCircle(
    Canvas canvas,
    Offset centre,
    double radius,
    Color color,
  ) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color;
    final rect = Rect.fromCircle(center: centre, radius: radius);
    final dashes = math.max(6, (2 * math.pi * radius / 4).floor());
    final sweep = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep / 2, false, paint);
    }
  }

  static double _rad(double degrees) => degrees * math.pi / 180;
}
