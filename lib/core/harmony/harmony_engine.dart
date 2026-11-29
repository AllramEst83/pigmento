import '../color/oklab.dart';
import '../color/ryb.dart';
import '../matching/match_thresholds.dart';
import '../matching/matcher.dart';

/// The seven harmonies of `harmonies.md`, in table order.
enum HarmonyType {
  complementary,
  analogous,
  splitComplementary,
  triadic,
  tetradic,
  square,
  monochromatic,
}

/// Which hue wheel the offsets are applied on.
enum WheelModel {
  /// Painter's red-yellow-blue wheel (red ↔ green, yellow ↔ violet).
  ryb,

  /// Perceptual OKLCH hue.
  oklch,
}

/// Allowed analogous spread, in degrees either side of the base.
const double minAnalogousSpread = 15;
const double maxAnalogousSpread = 45;
const double defaultAnalogousSpread = 30;

/// Allowed number of monochromatic lightness steps.
const int minMonoSteps = 3;
const int maxMonoSteps = 5;
const int defaultMonoSteps = 3;

/// OKLCH lightness range the monochromatic steps are spread across.
const double monoMinLightness = 0.25;
const double monoMaxLightness = 0.90;

/// One colour of a harmony: the ideal target and the owned pencil it snapped
/// to.
class HarmonySlot {
  const HarmonySlot({
    required this.targetOkLch,
    required this.offset,
    required this.candidate,
    required this.noClosePencil,
  });

  /// The ideal colour for this slot (possibly out of the sRGB gamut).
  final OkLch targetOkLch;

  /// Hue offset from the base in degrees, on the chosen wheel. 0 for the
  /// base slot and for monochromatic steps (which change lightness only).
  final double offset;

  /// The pencil chosen for this slot. When [noClosePencil] is true this is
  /// still the nearest pencil, for reference. Null only for an empty palette.
  final MatchCandidate? candidate;

  /// True when no owned pencil lies within [noClosePencilAbove] of the
  /// target.
  final bool noClosePencil;
}

/// A harmony built from a base colour and snapped to owned pencils.
class HarmonyResult {
  const HarmonyResult({
    required this.type,
    required this.model,
    required this.base,
    required this.baseSlot,
    required this.slots,
    required this.lowChromaWarning,
  });

  final HarmonyType type;
  final WheelModel model;
  final OkLch base;

  /// The base colour snapped to a pencil (offset 0).
  final HarmonySlot baseSlot;

  /// The target slots, in table order, excluding the base.
  final List<HarmonySlot> slots;

  /// True when the base chroma is below [lowChromaLimit]: hue harmonies of
  /// a near-neutral are unreliable, and value-based schemes suit it better.
  final bool lowChromaWarning;
}

/// Hue offsets for each hue-based harmony, in table order.
List<double> _hueOffsets(HarmonyType type, double spread) => switch (type) {
  HarmonyType.complementary => const [180],
  HarmonyType.analogous => [-spread, spread],
  HarmonyType.splitComplementary => const [150, 210],
  HarmonyType.triadic => const [120, 240],
  HarmonyType.tetradic => const [60, 180, 240],
  HarmonyType.square => const [90, 180, 270],
  HarmonyType.monochromatic => const [],
};

/// [steps] (validated 3..5 by [harmony]) OKLCH lightness values evenly spread across
/// [monoMinLightness]..[monoMaxLightness], ends included. The step nearest
/// the base's lightness is kept like any other.
List<double> _monochromaticLightnesses(int steps) => [
  for (var i = 0; i < steps; i++)
    monoMinLightness + (monoMaxLightness - monoMinLightness) * i / (steps - 1),
];

/// The OKLCH hue [offset] degrees from [baseHue] on [model]'s wheel.
double _offsetHue(double baseHue, double offset, WheelModel model) =>
    switch (model) {
      WheelModel.ryb => rybToOkHue(okHueToRyb(baseHue) + offset),
      WheelModel.oklch => normalizeHue(baseHue + offset),
    };

/// Builds a [type] harmony from [base] and snaps every slot to a pencil of
/// [matcher]'s palette.
///
/// Targets keep the base's OKLCH lightness and chroma and change hue only;
/// monochromatic keeps hue and chroma and steps lightness. Slots are filled
/// base first, then in table order. A slot whose nearest pencil is already
/// used by an earlier matched slot takes the next-best unused pencil within
/// [noClosePencilAbove], or repeats the pencil when there is none.
/// No-close-pencil slots never claim a pencil.
///
/// Throws [ArgumentError] when [analogousSpread] is outside 15..45 or
/// [monoSteps] is outside 3..5.
HarmonyResult harmony(
  OkLch base,
  HarmonyType type,
  Matcher matcher, {
  WheelModel model = WheelModel.ryb,
  double analogousSpread = defaultAnalogousSpread,
  int monoSteps = defaultMonoSteps,
}) {
  if (analogousSpread.isNaN ||
      analogousSpread < minAnalogousSpread ||
      analogousSpread > maxAnalogousSpread) {
    throw ArgumentError.value(
      analogousSpread,
      'analogousSpread',
      'must be between $minAnalogousSpread and $maxAnalogousSpread',
    );
  }
  if (monoSteps < minMonoSteps || monoSteps > maxMonoSteps) {
    throw ArgumentError.value(
      monoSteps,
      'monoSteps',
      'must be between $minMonoSteps and $maxMonoSteps',
    );
  }

  final targets = <(OkLch, double)>[
    if (type == HarmonyType.monochromatic)
      for (final l in _monochromaticLightnesses(monoSteps))
        (OkLch(l, base.c, base.h), 0)
    else
      for (final offset in _hueOffsets(type, analogousSpread))
        (OkLch(base.l, base.c, _offsetHue(base.h, offset, model)), offset),
  ];

  // Identity, not value equality: each palette entry is its own pencil.
  final used = Set<Object>.identity();
  HarmonySlot snap(OkLch target, double offset) {
    final ranked = matcher.rank(target.toOkLab().toLab());
    if (ranked.isEmpty) {
      return HarmonySlot(
        targetOkLch: target,
        offset: offset,
        candidate: null,
        noClosePencil: true,
      );
    }
    var chosen = ranked.first;
    if (used.contains(chosen.item)) {
      for (final c in ranked.skip(1)) {
        if (c.deltaE > noClosePencilAbove) break;
        if (!used.contains(c.item)) {
          chosen = c;
          break;
        }
      }
    }
    final noClose = chosen.deltaE > noClosePencilAbove;
    // A no-close-pencil slot shows its nearest pencil for reference only, so
    // it does not claim that pencil from later slots.
    if (!noClose) used.add(chosen.item);
    return HarmonySlot(
      targetOkLch: target,
      offset: offset,
      candidate: chosen,
      noClosePencil: noClose,
    );
  }

  final baseSlot = snap(base, 0);
  final slots = [for (final (t, o) in targets) snap(t, o)];

  return HarmonyResult(
    type: type,
    model: model,
    base: base,
    baseSlot: baseSlot,
    slots: List.unmodifiable(slots),
    lowChromaWarning: base.c < lowChromaLimit,
  );
}
