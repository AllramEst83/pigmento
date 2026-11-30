import 'package:material_ui/material_ui.dart';

import '../context_ext.dart';
import '../tokens/pigmento_text.dart';
import '../tokens/pigmento_tokens.dart';
import 'grade_badge.dart' show formatDeltaE;

/// One harmony result: role overline, ΔE to the ideal target, a swatch bar
/// and the pencil. With [noClose], a dashed `grade-far` outline, a ×, "No
/// close pencil" and the nearest pencil.
class HarmonySlotCard extends StatelessWidget {
  const HarmonySlotCard({
    super.key,
    required this.role,
    required this.color,
    required this.code,
    required this.name,
    this.deltaE,
    this.noClose = false,
    this.onTap,
    this.onLongPress,
  });

  /// BASE, +60°, +180°, L 72 …
  final String role;
  final Color color;
  final String code;
  final String name;

  /// ΔE to the ideal target; null for the base.
  final double? deltaE;
  final bool noClose;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final p = context.pigmento;
    final variant = scheme.onSurfaceVariant;
    final label = noClose
        ? '$role, no close pencil, nearest $code $name'
              '${deltaE == null ? '' : ' at ${formatDeltaE(deltaE!)}'}'
        : '$role, $code $name'
              '${deltaE == null ? '' : ', delta E ${formatDeltaE(deltaE!)}'}';
    final content = Padding(
      padding: const EdgeInsets.all(Space.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  role,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall!.copyWith(color: variant),
                ),
              ),
              if (deltaE != null && !noClose)
                Text(
                  formatDeltaE(deltaE!),
                  style: PigmentoText.dataXsmall.copyWith(color: variant),
                ),
            ],
          ),
          const SizedBox(height: Space.s1),
          if (noClose)
            SizedBox(
              height: 28,
              child: Center(
                child: Icon(Icons.close, size: 18, color: p.gradeFar),
              ),
            )
          else
            SizedBox(
              height: 28,
              width: double.infinity,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border: Border.all(color: p.swatchWell),
                  borderRadius: BorderRadius.circular(Radii.sm),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.sm),
                  child: ColoredBox(color: color),
                ),
              ),
            ),
          const SizedBox(height: Space.s1),
          if (noClose) ...[
            Text(
              'No close pencil',
              style: theme.textTheme.labelMedium!.copyWith(color: p.gradeFar),
            ),
            Text(
              'nearest $code'
              '${deltaE == null ? '' : ' at ${formatDeltaE(deltaE!)}'}',
              style: PigmentoText.dataSmall.copyWith(color: variant),
            ),
          ] else ...[
            Text(code, style: PigmentoText.dataMedium),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall!.copyWith(color: variant),
            ),
          ],
        ],
      ),
    );
    return Semantics(
      label: label,
      button: onTap != null,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 72, minHeight: 48),
        child: Material(
          color: scheme.surfaceContainerLow,
          shape: noClose
              ? _DashedBorder(color: p.gradeFar)
              : RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.md),
                  side: BorderSide(color: scheme.outlineVariant),
                ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            child: content,
          ),
        ),
      ),
    );
  }
}

/// A rounded dashed outline, used for "No close pencil".
class _DashedBorder extends ShapeBorder {
  const _DashedBorder({required this.color});

  final Color color;

  RRect _rrect(Rect rect) =>
      RRect.fromRectAndRadius(rect, const Radius.circular(Radii.md));

  @override
  EdgeInsetsGeometry get dimensions => const EdgeInsets.all(1);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_rrect(rect).deflate(1));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_rrect(rect));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(_rrect(rect).deflate(0.75));
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  ShapeBorder scale(double t) => this;
}
