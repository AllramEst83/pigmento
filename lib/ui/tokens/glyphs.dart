import 'package:material_ui/material_ui.dart';

/// The six custom glyphs of the design system. Each carries meaning in the
/// "never colour alone" state matrix, so none may be swapped for a
/// look-alike icon.
enum PigmentoGlyphType {
  /// The Wheel destination.
  wheel,

  /// Match grade Great: circle with a check.
  gradeGreat,

  /// Match grade Close: circle with a double wave.
  gradeClose,

  /// Match grade Far: triangle with an exclamation mark.
  gradeFar,

  /// Not owned / lost: circle with a slash.
  notOwned,

  /// The wheel's index pointer: a filled triangle pointing down.
  pointer,
}

/// Draws a [PigmentoGlyphType] like an icon: [size] square, coloured from
/// [color] or the ambient [IconTheme].
class PigmentoGlyph extends StatelessWidget {
  const PigmentoGlyph(
    this.type, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  });

  final PigmentoGlyphType type;
  final double? size;
  final Color? color;

  /// Read by screen readers; null hides the glyph from semantics (use when
  /// a word beside it already says the same).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final s = size ?? iconTheme.size ?? 24;
    final c = color ?? iconTheme.color ?? const Color(0xFF000000);
    final glyph = SizedBox.square(
      dimension: s,
      child: CustomPaint(painter: PigmentoGlyphPainter(type, c)),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: glyph);
    return Semantics(label: semanticLabel, image: true, child: glyph);
  }
}

/// Paints a glyph on a 24-unit grid scaled to the canvas size.
class PigmentoGlyphPainter extends CustomPainter {
  const PigmentoGlyphPainter(this.type, this.color);

  final PigmentoGlyphType type;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.shortestSide / 24;
    canvas.save();
    canvas.scale(k);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    const c = Offset(12, 12);
    switch (type) {
      case PigmentoGlyphType.wheel:
        canvas.drawCircle(c, 9, stroke);
        canvas.drawCircle(c, 2.2, fill);
        for (var i = 0; i < 6; i++) {
          final a = Offset.fromDirection(i * 3.14159265 / 3);
          canvas.drawLine(c + a * 4.5, c + a * 9, stroke);
        }
      case PigmentoGlyphType.gradeGreat:
        canvas.drawCircle(c, 9, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(7.8, 12.3)
            ..lineTo(10.6, 15.1)
            ..lineTo(16.3, 9.2),
          stroke,
        );
      case PigmentoGlyphType.gradeClose:
        canvas.drawCircle(c, 9, stroke);
        for (final y in [10.0, 14.2]) {
          canvas.drawPath(
            Path()
              ..moveTo(7.2, y)
              ..quadraticBezierTo(9.6, y - 2.2, 12, y)
              ..quadraticBezierTo(14.4, y + 2.2, 16.8, y),
            stroke,
          );
        }
      case PigmentoGlyphType.gradeFar:
        canvas.drawPath(
          Path()
            ..moveTo(12, 3.5)
            ..lineTo(21.2, 19.8)
            ..lineTo(2.8, 19.8)
            ..close(),
          stroke,
        );
        canvas.drawLine(const Offset(12, 9.4), const Offset(12, 13.8), stroke);
        canvas.drawCircle(const Offset(12, 16.9), 1.1, fill);
      case PigmentoGlyphType.notOwned:
        canvas.drawCircle(c, 9, stroke);
        canvas.drawLine(
          const Offset(5.6, 5.6),
          const Offset(18.4, 18.4),
          stroke,
        );
      case PigmentoGlyphType.pointer:
        canvas.drawPath(
          Path()
            ..moveTo(5.5, 6)
            ..lineTo(18.5, 6)
            ..lineTo(12, 17)
            ..close(),
          fill,
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PigmentoGlyphPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.color != color;
}
