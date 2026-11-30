import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import '../../core/model/color_system.dart';

/// Parses `#RRGGBB` into an opaque [Color].
Color colorFromHex(String hex) =>
    Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));

/// The semantics label of a pencil: code, name and owned state.
String pencilSemanticsLabel(ColorItem item, {required bool owned}) =>
    '${item.code} ${item.name}, ${owned ? 'owned' : 'missing'}';

/// One pencil in the My pencils grid. Missing pencils are dimmed with a
/// dashed outline; owned ones are drawn normally. Tapping never toggles
/// ownership; it calls [onTap] (which opens the detail sheet).
class PencilTile extends StatelessWidget {
  const PencilTile({
    super.key,
    required this.item,
    required this.owned,
    required this.hasOverride,
    required this.onTap,
  });

  /// The item with its display hex (the override hex if one exists).
  final ColorItem item;
  final bool owned;
  final bool hasOverride;
  final VoidCallback onTap;

  static const _radius = 12.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colorFromHex(item.hex),
                    borderRadius: BorderRadius.circular(_radius - 4),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                ),
              ),
              if (hasOverride)
                Positioned(
                  top: 4,
                  right: 4,
                  child: _OverrideBadge(key: const ValueKey('override-badge')),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          item.code,
          style: theme.textTheme.labelLarge,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          item.name,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );

    content = Padding(padding: const EdgeInsets.all(6), child: content);
    if (!owned) {
      content = CustomPaint(
        foregroundPainter: DashedOutlinePainter(
          color: scheme.outline,
          radius: _radius,
        ),
        child: Opacity(opacity: 0.4, child: content),
      );
    }

    return Semantics(
      label: pencilSemanticsLabel(item, owned: owned),
      button: true,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(_radius),
          onTap: onTap,
          child: content,
        ),
      ),
    );
  }
}

class _OverrideBadge extends StatelessWidget {
  const _OverrideBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: 'Measured colour',
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: scheme.surface,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.tune, size: 14, color: scheme.onSurface),
      ),
    );
  }
}

/// Paints a dashed rounded-rectangle outline around its child, marking a
/// missing pencil.
class DashedOutlinePainter extends CustomPainter {
  const DashedOutlinePainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  static const _dash = 6.0;
  static const _gap = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          Radius.circular(radius),
        ),
      );
    for (final PathMetric metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += _dash + _gap) {
        canvas.drawPath(metric.extractPath(d, d + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedOutlinePainter old) =>
      old.color != color || old.radius != radius;
}
