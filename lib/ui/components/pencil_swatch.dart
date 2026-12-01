import 'package:material_ui/material_ui.dart';

import '../context_ext.dart';
import '../tokens/glyphs.dart';
import '../tokens/pigmento_tokens.dart';

/// How a [PencilSwatch] shows its pencil's collection state.
enum PencilSwatchState {
  /// Solid fill.
  normal,

  /// Not in the collection ("Show all"): hollow, dashed outline in the
  /// pencil colour.
  missing,

  /// In a saved swatch but no longer owned: dimmed fill and a slashed
  /// badge.
  notOwned,
}

/// One pencil colour: a rounded fill with an inset hairline so white, black
/// and near-surface pencils keep an edge. Pass [photoColor] for a
/// photo-over-pencil pair (photo top 45 %, pencil bottom 55 %).
///
/// A swatch is information, not a control: its tap target is the row or
/// tile around it. It is excluded from semantics unless [semanticLabel] is
/// given (use that only where no text label sits beside it).
class PencilSwatch extends StatelessWidget {
  const PencilSwatch({
    super.key,
    required this.color,
    this.size = Sizes.swatchMd,
    this.width,
    this.height,
    this.state = PencilSwatchState.normal,
    this.photoColor,
    this.selected = false,
    this.semanticLabel,
  });

  final Color color;

  /// Square size; [width] / [height] override either side.
  final double size;
  final double? width;
  final double? height;
  final PencilSwatchState state;
  final Color? photoColor;

  /// Draws the selection ring outside the swatch (never a fill change).
  final bool selected;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.pigmento;
    final w = width ?? size;
    final h = height ?? size;
    final radius = BorderRadius.circular(Radii.sm);
    Widget swatch = switch (state) {
      PencilSwatchState.missing => CustomPaint(
        size: Size(w, h),
        painter: _DashedOutline(color: color, radius: Radii.sm),
      ),
      _ => SizedBox(
        width: w,
        height: h,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: p.swatchWell),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Opacity(
              opacity: state == PencilSwatchState.notOwned
                  ? Opacities.notOwned
                  : 1,
              child: photoColor == null
                  ? ColoredBox(color: color)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 45,
                          child: ColoredBox(color: photoColor!),
                        ),
                        SizedBox(
                          height: 1,
                          child: ColoredBox(color: p.swatchDivider),
                        ),
                        Expanded(flex: 55, child: ColoredBox(color: color)),
                      ],
                    ),
            ),
          ),
        ),
      ),
    };
    if (state == PencilSwatchState.notOwned) {
      final badge = (w < 24 ? w : 24) * 0.6;
      swatch = Stack(
        clipBehavior: Clip.none,
        children: [
          swatch,
          Positioned(
            right: -badge / 4,
            top: -badge / 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(1),
                child: PigmentoGlyph(
                  PigmentoGlyphType.notOwned,
                  size: badge,
                  color: p.gradeFar,
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (selected) {
      swatch = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.sm + 3),
          border: Border.all(color: p.wheelPointer, width: 1.6),
        ),
        child: Padding(padding: const EdgeInsets.all(3), child: swatch),
      );
    }
    if (semanticLabel == null) return ExcludeSemantics(child: swatch);
    return Semantics(label: semanticLabel, image: true, child: swatch);
  }
}

class _DashedOutline extends CustomPainter {
  const _DashedOutline({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.75),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 7) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline old) =>
      old.color != color || old.radius != radius;
}
