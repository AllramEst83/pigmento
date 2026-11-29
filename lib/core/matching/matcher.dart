import '../color/ciede2000.dart';
import '../color/cielab.dart';
import '../color/color_item_color.dart';
import '../model/color_system.dart';
import 'match_thresholds.dart';

/// One owned pencil and its CIEDE2000 distance from a target.
class MatchCandidate {
  const MatchCandidate(this.item, this.deltaE);

  final ColorItem item;
  final double deltaE;

  MatchGrade get grade => gradeFor(deltaE);

  @override
  String toString() => 'MatchCandidate(${item.code}, $deltaE)';
}

/// The nearest pencils to a target, best first.
class MatchResult {
  const MatchResult(this.candidates);

  /// Ordered by ΔE ascending; ties keep palette order. Empty for an empty
  /// palette.
  final List<MatchCandidate> candidates;

  MatchCandidate? get best => candidates.isEmpty ? null : candidates.first;

  /// Grade of [best], or null when there are no candidates.
  MatchGrade? get grade => best?.grade;
}

/// Ranks the pencils of one palette against target colours by CIEDE2000 on
/// unclipped CIELAB. Results only ever contain items from [palette].
class Matcher {
  Matcher(List<ColorItem> palette) : palette = List.unmodifiable(palette);

  final List<ColorItem> palette;

  /// Every pencil in the palette, nearest first. Ties are broken by palette
  /// order, so the result is deterministic.
  List<MatchCandidate> rank(Lab target) {
    final indexed = [
      for (var i = 0; i < palette.length; i++)
        (i, MatchCandidate(palette[i], ciede2000(target, palette[i].lab))),
    ];
    indexed.sort((x, y) {
      final byDelta = x.$2.deltaE.compareTo(y.$2.deltaE);
      return byDelta != 0 ? byDelta : x.$1.compareTo(y.$1);
    });
    return [for (final (_, c) in indexed) c];
  }

  /// The [count] nearest pencils (fewer when the palette is smaller).
  ///
  /// Throws [ArgumentError] when [count] is less than 1.
  MatchResult match(Lab target, {int count = 3}) {
    if (count < 1) {
      throw ArgumentError.value(count, 'count', 'must be at least 1');
    }
    return MatchResult(List.unmodifiable(rank(target).take(count)));
  }
}
