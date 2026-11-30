import 'dart:math' as math;

import 'cielab.dart';
import 'matrix3.dart';
import 'srgb.dart';

/// Chroma below which a colour counts as grey and its hue is defined as 0.
const double greyChromaThreshold = 1e-4;

/// Normalises a hue angle in degrees to [0, 360).
double normalizeHue(double degrees) {
  final h = degrees % 360;
  return h >= 360 ? 0 : h;
}

// Ottosson's published forward matrices (linear sRGB → LMS, LMS' → OKLab).
// The inverses are computed from them rather than taken from his rounded
// published inverses, so float round trips are exact to ~1e-12.
const List<double> _rgbToLms = [
  0.4122214708, 0.5363325363, 0.0514459929, //
  0.2119034982, 0.6806995451, 0.1073969566, //
  0.0883024619, 0.2817188376, 0.6299787005, //
];
const List<double> _lmsToLab = [
  0.2104542553, 0.7936177850, -0.0040720468, //
  1.9779984951, -2.4285922050, 0.4505937099, //
  0.0259040371, 0.7827717662, -0.8086757660, //
];
final List<double> _lmsToRgb = invert3(_rgbToLms);
final List<double> _labToLms = invert3(_lmsToLab);

double _cbrt(double v) =>
    v < 0 ? -math.pow(-v, 1 / 3).toDouble() : math.pow(v, 1 / 3).toDouble();

/// Björn Ottosson's OKLab. Conversions never clip.
class OkLab {
  const OkLab(this.l, this.a, this.b);

  final double l;
  final double a;
  final double b;

  factory OkLab.fromLinearRgb(LinearRgb c) {
    final (l, m, s) = mul3(_rgbToLms, c.r, c.g, c.b);
    final (ol, oa, ob) = mul3(_lmsToLab, _cbrt(l), _cbrt(m), _cbrt(s));
    return OkLab(ol, oa, ob);
  }

  /// XYZ (D65, Y = 1 for white) → OKLab. Goes through linear sRGB so it is
  /// the exact inverse of [toXyz]; Ottosson's sRGB matrices are derived from
  /// his XYZ M1, so this agrees with his published XYZ test values.
  factory OkLab.fromXyz(Xyz c) => OkLab.fromLinearRgb(c.toLinearRgb());

  factory OkLab.fromSrgb(Srgb c) => OkLab.fromLinearRgb(c.toLinear());

  /// Parses `#RRGGBB`; see [Srgb.fromHex].
  factory OkLab.fromHex(String hex) => OkLab.fromSrgb(Srgb.fromHex(hex));

  LinearRgb toLinearRgb() {
    final (l_, m_, s_) = mul3(_labToLms, l, a, b);
    final (r, g, bl) = mul3(
      _lmsToRgb,
      l_ * l_ * l_,
      m_ * m_ * m_,
      s_ * s_ * s_,
    );
    return LinearRgb(r, g, bl);
  }

  /// Unclipped sRGB; check [Srgb.isInGamut] before relying on it.
  Srgb toSrgb() => toLinearRgb().toSrgb();

  /// Uppercase `#RRGGBB`, clamped to gamut.
  String toHex() => toSrgb().toHex();

  bool get isInGamut => toSrgb().isInGamut();

  Xyz toXyz() => Xyz.fromLinearRgb(toLinearRgb());

  /// CIELAB bridge through XYZ (D65). Does not clip.
  Lab toLab() => Lab.fromXyz(toXyz());

  OkLch toOkLch() {
    final c = math.sqrt(a * a + b * b);
    final h = c < greyChromaThreshold
        ? 0.0
        : normalizeHue(math.atan2(b, a) * 180 / math.pi);
    return OkLch(l, c, h);
  }

  @override
  String toString() => 'OkLab($l, $a, $b)';
}

/// Polar OKLab: lightness, chroma and hue in degrees [0, 360).
class OkLch {
  /// [h] is normalised to [0, 360).
  OkLch(this.l, this.c, double h) : h = normalizeHue(h);

  final double l;
  final double c;
  final double h;

  factory OkLch.fromHex(String hex) => OkLab.fromHex(hex).toOkLch();

  OkLab toOkLab() {
    final rad = h * math.pi / 180;
    return OkLab(l, c * math.cos(rad), c * math.sin(rad));
  }

  Srgb toSrgb() => toOkLab().toSrgb();

  /// Uppercase `#RRGGBB`, clamped to gamut.
  String toHex() => toOkLab().toHex();

  bool get isInGamut => toOkLab().isInGamut;

  @override
  String toString() => 'OkLch($l, $c, $h)';
}
