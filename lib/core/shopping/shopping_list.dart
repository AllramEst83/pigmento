import '../color/cielab.dart';
import '../matching/matcher.dart';
import '../model/color_system.dart';

/// The smallest ΔE00 drop that makes an unowned pencil worth buying for a
/// target: it qualifies only when `current − new ≥ minShoppingGain`.
const double minShoppingGain = 2.0;

/// Slack for float noise when comparing a gain with [minShoppingGain], so a
/// gain of exactly 2.0 qualifies.
const double _gainEpsilon = 1e-9;

/// A colour the user wants to match: an Extract photo colour or the
/// original colour of a saved swatch entry.
class ShoppingTarget {
  const ShoppingTarget({required this.hex, required this.lab});

  /// Builds a target from a `#RRGGBB` (or `RRGGBB`) hex.
  factory ShoppingTarget.fromHex(String hex) =>
      ShoppingTarget(hex: normalizeHex(hex), lab: Lab.fromHex(hex));

  /// `#RRGGBB`, upper case.
  final String hex;

  /// The colour matched against (may be more precise than [hex]).
  final Lab lab;

  @override
  String toString() => 'ShoppingTarget($hex)';
}

/// [hex] as `#RRGGBB` in upper case, the key targets are deduplicated by.
String normalizeHex(String hex) {
  final h = hex.startsWith('#') ? hex.substring(1) : hex;
  return '#${h.toUpperCase()}';
}

/// [targets] without repeats of a hex (6-digit, case-insensitive); the
/// first occurrence wins and order is kept.
List<ShoppingTarget> dedupeTargets(Iterable<ShoppingTarget> targets) {
  final seen = <String>{};
  return [
    for (final t in targets)
      if (seen.add(normalizeHex(t.hex))) t,
  ];
}

/// How a suggested pencil improves one target.
class ShoppingImprovement {
  const ShoppingImprovement({
    required this.target,
    required this.currentDeltaE,
    required this.newDeltaE,
  });

  final ShoppingTarget target;

  /// ΔE00 of the best owned pencil, or null when nothing is owned.
  final double? currentDeltaE;

  /// ΔE00 of the suggested pencil.
  final double newDeltaE;

  /// How much the ΔE drops; infinite for a target with no current match.
  double get gain =>
      currentDeltaE == null ? double.infinity : currentDeltaE! - newDeltaE;

  @override
  String toString() =>
      'ShoppingImprovement(${target.hex}, $currentDeltaE → $newDeltaE)';
}

/// One unowned pencil worth buying and the targets it improves.
class Suggestion {
  const Suggestion({required this.item, required this.improvements});

  final ColorItem item;

  /// In target order; never empty.
  final List<ShoppingImprovement> improvements;

  /// The improvement with the largest gain (the first one on a tie).
  ShoppingImprovement get best {
    var best = improvements.first;
    for (final i in improvements.skip(1)) {
      if (i.gain > best.gain) best = i;
    }
    return best;
  }

  @override
  String toString() =>
      'Suggestion(${item.code}, ${improvements.length} improvements)';
}

/// Whether a pencil at [newDeltaE] is worth buying for a target whose best
/// owned match is at [currentDeltaE] (null: nothing owned).
bool improvesEnough(double? currentDeltaE, double newDeltaE) =>
    currentDeltaE == null ||
    currentDeltaE - newDeltaE >= minShoppingGain - _gainEpsilon;

/// The unowned pencils of [catalogue] that would clearly improve a match.
///
/// For each target only the single closest unowned pencil is considered
/// (ties in catalogue order), and only when [improvesEnough] against the
/// closest pencil of [palette]. A pencil is unowned when its code is not in
/// [palette]. One [Suggestion] per pencil, sorted by the largest gain
/// (descending), then catalogue order. Deterministic.
List<Suggestion> buildShoppingList({
  required List<ShoppingTarget> targets,
  required List<ColorItem> palette,
  required List<ColorItem> catalogue,
}) {
  final owned = {for (final p in palette) p.code};
  final unowned = [
    for (final item in catalogue)
      if (!owned.contains(item.code)) item,
  ];
  if (targets.isEmpty || unowned.isEmpty) return const [];

  final ownedMatcher = Matcher(palette);
  final unownedMatcher = Matcher(unowned);
  final catalogueIndex = <String, int>{
    for (final (i, item) in catalogue.indexed) item.code: i,
  };

  final byCode = <String, List<ShoppingImprovement>>{};
  final itemByCode = <String, ColorItem>{};
  for (final target in targets) {
    final current = palette.isEmpty
        ? null
        : ownedMatcher.rank(target.lab).first.deltaE;
    final candidate = unownedMatcher.rank(target.lab).first;
    if (!improvesEnough(current, candidate.deltaE)) continue;
    final code = candidate.item.code;
    itemByCode[code] = candidate.item;
    (byCode[code] ??= []).add(
      ShoppingImprovement(
        target: target,
        currentDeltaE: current,
        newDeltaE: candidate.deltaE,
      ),
    );
  }

  final suggestions = [
    for (final MapEntry(:key, :value) in byCode.entries)
      Suggestion(
        item: itemByCode[key]!,
        improvements: List.unmodifiable(value),
      ),
  ];
  suggestions.sort((a, b) {
    final byGain = b.best.gain.compareTo(a.best.gain);
    if (byGain != 0) return byGain;
    return catalogueIndex[a.item.code]!.compareTo(catalogueIndex[b.item.code]!);
  });
  return List.unmodifiable(suggestions);
}
