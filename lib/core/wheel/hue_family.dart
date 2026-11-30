// Every neutral and hue-family limit of the colour wheel lives here. Change
// these to retune how pencils are grouped; nothing else holds the literals.

import '../color/color_item_color.dart';
import '../color/oklab.dart';
import '../color/ryb.dart';
import '../harmony/harmony_engine.dart';
import '../matching/match_thresholds.dart';
import '../model/color_system.dart';

/// The eight families a pencil can belong to. The six chromatic families sit
/// on the outer ring; [brown] and [grey] are neutrals for the inner disc.
enum HueFamily { red, orange, yellow, green, blue, violet, brown, grey }

/// Which half of the wheel a family belongs to in the warm/cool grouping.
enum Temperature { warm, cool }

/// OKLCH chroma below which a pencil is grey (shared with the harmony
/// engine's near-neutral limit).
const double greyChromaLimit = lowChromaLimit;

/// RYB hue range `[brownRybHueMin, brownRybHueMax)` a brown can have.
const double brownRybHueMin = 15;
const double brownRybHueMax = 105;

/// A pencil in the brown hue range is brown only below this OKLCH
/// lightness...
const double brownMaxLightness = 0.6;

/// ...and below this OKLCH chroma.
const double brownMaxChroma = 0.12;

/// Start of the red band in RYB degrees; red is `[redRybStart, +60)`,
/// wrapping through 0. Every following family takes the next
/// [familyBandWidth] degrees, in [HueFamily] order.
const double redRybStart = 330;

/// Width of each chromatic family band, in RYB degrees.
const double familyBandWidth = 60;

/// The chromatic families in band order, starting at [redRybStart].
const List<HueFamily> chromaticFamilies = [
  HueFamily.red,
  HueFamily.orange,
  HueFamily.yellow,
  HueFamily.green,
  HueFamily.blue,
  HueFamily.violet,
];

extension HueFamilyInfo on HueFamily {
  /// Greys and browns.
  bool get isNeutral => this == HueFamily.brown || this == HueFamily.grey;

  /// Warm: red, orange, yellow and browns. Cool: green, blue, violet. Greys
  /// have no temperature.
  Temperature? get temperature => switch (this) {
    HueFamily.red ||
    HueFamily.orange ||
    HueFamily.yellow ||
    HueFamily.brown => Temperature.warm,
    HueFamily.green || HueFamily.blue || HueFamily.violet => Temperature.cool,
    HueFamily.grey => null,
  };
}

/// The pencil's hue on [model]'s wheel, in degrees [0, 360).
double wheelHue(ColorItem item, WheelModel model) {
  final h = item.okLab.toOkLch().h;
  return switch (model) {
    WheelModel.ryb => okHueToRyb(h),
    WheelModel.oklch => h,
  };
}

/// The family of [item]. Bands are always taken on the RYB wheel, so a
/// pencil's family does not depend on [model]; the parameter is kept so
/// callers state which wheel they lay out on.
HueFamily classify(ColorItem item, WheelModel model) {
  final lch = item.okLab.toOkLch();
  if (lch.c < greyChromaLimit) return HueFamily.grey;
  final ryb = okHueToRyb(lch.h);
  if (ryb >= brownRybHueMin &&
      ryb < brownRybHueMax &&
      lch.l < brownMaxLightness &&
      lch.c < brownMaxChroma) {
    return HueFamily.brown;
  }
  final band = normalizeHue(ryb - redRybStart) ~/ familyBandWidth;
  return chromaticFamilies[band.clamp(0, chromaticFamilies.length - 1)];
}
