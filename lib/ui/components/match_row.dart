import 'package:material_ui/material_ui.dart';

import '../../core/matching/match_thresholds.dart';
import '../context_ext.dart';
import '../tokens/pigmento_text.dart';
import '../tokens/pigmento_tokens.dart';
import 'grade_badge.dart';

/// One photo colour (or two, for a duplicate) matched to a pencil: index,
/// photo-over-pencil pair, pen number and name, grade and prominence, and
/// a lock. Tap opens the alternatives.
class MatchRow extends StatelessWidget {
  const MatchRow({
    super.key,
    required this.index,
    required this.photoColors,
    required this.pencilColor,
    required this.code,
    required this.name,
    required this.grade,
    required this.deltaE,
    this.percent,
    this.detail,
    required this.locked,
    this.onLockChanged,
    this.onTap,
    required this.semanticLabel,
    this.trailing,
  });

  /// "2", or "6+7" for a duplicate.
  final String index;

  /// One photo colour, or two when two photo colours share this pencil.
  final List<Color> photoColors;
  final Color pencilColor;
  final String code;
  final String name;
  final MatchGrade grade;
  final double deltaE;

  /// Prominence in the photo, 0–100.
  final int? percent;

  /// An extra line, e.g. "Matches 2 photo colours · next best 063".
  final String? detail;
  final bool locked;
  final ValueChanged<bool>? onLockChanged;
  final VoidCallback? onTap;

  /// Read for the whole row, e.g. "Colour 2, matched to 493 Granite rose,
  /// close match, delta E 7.6, 22 percent. Unlocked."
  final String semanticLabel;

  /// Replaces the lock button when given.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final p = context.pigmento;
    final variant = scheme.onSurfaceVariant;
    Widget pair(Color photo, double width) => SizedBox(
      width: width,
      height: 44,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: p.swatchWell),
          borderRadius: BorderRadius.circular(Radii.sm),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Radii.sm),
          child: Column(
            children: [
              Expanded(flex: 45, child: ColoredBox(color: photo)),
              SizedBox(height: 1, child: ColoredBox(color: p.swatchDivider)),
              Expanded(flex: 55, child: ColoredBox(color: pencilColor)),
            ],
          ),
        ),
      ),
    );
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.s4, 6, Space.s1, 6),
            child: Row(
              children: [
                Semantics(
                  label: semanticLabel,
                  button: onTap != null,
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 28,
                        child: Text(
                          index,
                          style: PigmentoText.dataSmall.copyWith(
                            color: variant,
                          ),
                        ),
                      ),
                      if (photoColors.length == 1)
                        pair(photoColors.single, 36)
                      else
                        Row(
                          children: [
                            for (final c in photoColors.take(2)) ...[
                              pair(c, 18),
                              const SizedBox(width: 2),
                            ],
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.s3),
                Expanded(
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              code,
                              style: PigmentoText.dataMedium.copyWith(
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(width: Space.s2),
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Space.s1),
                        Wrap(
                          spacing: Space.s2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            GradeBadge(grade: grade, deltaE: deltaE),
                            if (percent != null)
                              Text(
                                '$percent%',
                                style: PigmentoText.dataSmall.copyWith(
                                  color: variant,
                                ),
                              ),
                          ],
                        ),
                        if (detail != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              detail!,
                              style: theme.textTheme.bodySmall!.copyWith(
                                color: variant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                trailing ??
                    IconButton(
                      icon: Icon(locked ? Icons.lock : Icons.lock_open),
                      tooltip: locked ? 'Unlock colour' : 'Lock colour',
                      isSelected: locked,
                      onPressed: onLockChanged == null
                          ? null
                          : () => onLockChanged!(!locked),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
