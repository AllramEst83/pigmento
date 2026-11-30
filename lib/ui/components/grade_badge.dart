import 'package:material_ui/material_ui.dart';

import '../../core/matching/match_thresholds.dart';
import '../context_ext.dart';
import '../tokens/glyphs.dart';
import '../tokens/pigmento_text.dart';
import '../tokens/pigmento_tokens.dart';

/// The word for [grade]: Great, Close or Far.
String gradeWord(MatchGrade grade) => switch (grade) {
  MatchGrade.great => 'Great',
  MatchGrade.close => 'Close',
  MatchGrade.far => 'Far',
};

/// The glyph for [grade] (circle + check, circle + waves, triangle + !).
PigmentoGlyphType gradeGlyph(MatchGrade grade) => switch (grade) {
  MatchGrade.great => PigmentoGlyphType.gradeGreat,
  MatchGrade.close => PigmentoGlyphType.gradeClose,
  MatchGrade.far => PigmentoGlyphType.gradeFar,
};

/// The colour role for [grade]. Never `error`: grades are not failures.
Color gradeColor(BuildContext context, MatchGrade grade) {
  final p = context.pigmento;
  return switch (grade) {
    MatchGrade.great => p.gradeGreat,
    MatchGrade.close => p.gradeClose,
    MatchGrade.far => p.gradeFar,
  };
}

/// ΔE to one decimal, as every screen shows it.
String formatDeltaE(double deltaE) => deltaE.toStringAsFixed(1);

enum GradeBadgeVariant { tag, inline }

/// How well a pencil matches a colour: glyph, word and ΔE, so the grade
/// never depends on colour alone.
class GradeBadge extends StatelessWidget {
  const GradeBadge({
    super.key,
    required this.grade,
    required this.deltaE,
    this.variant = GradeBadgeVariant.tag,
  });

  final MatchGrade grade;
  final double deltaE;
  final GradeBadgeVariant variant;

  @override
  Widget build(BuildContext context) {
    final color = gradeColor(context, grade);
    final text = Theme.of(context).textTheme;
    final tag = variant == GradeBadgeVariant.tag;
    final word = gradeWord(grade);
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PigmentoGlyph(gradeGlyph(grade), size: tag ? 14 : 16, color: color),
        const SizedBox(width: Space.s1),
        Text(
          tag ? word.toUpperCase() : word,
          style: (tag ? text.labelSmall : text.labelMedium)!.copyWith(
            color: color,
          ),
        ),
        const SizedBox(width: Space.s1),
        Text(
          formatDeltaE(deltaE),
          style: PigmentoText.dataXsmall.copyWith(color: color),
        ),
      ],
    );
    final badge = Semantics(
      label: '$word match, delta E ${formatDeltaE(deltaE)}',
      excludeSemantics: true,
      child: tag
          ? DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: color),
                borderRadius: BorderRadius.circular(Radii.sm),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: row,
              ),
            )
          : row,
    );
    // Shrinks rather than overflowing in a narrow card.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: badge,
    );
  }
}
