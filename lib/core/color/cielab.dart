import 'dart:math' as math;

import 'matrix3.dart';
import 'srgb.dart';

/// CIE XYZ relative to the D65 white point, scaled so white has Y = 1.
class Xyz {
  const Xyz(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  /// Linear sRGB → XYZ using the sRGB (IEC 61966-2-1) matrix.
  factory Xyz.fromLinearRgb(LinearRgb c) => Xyz(
    _m[0] * c.r + _m[1] * c.g + _m[2] * c.b,
    _m[3] * c.r + _m[4] * c.g + _m[5] * c.b,
    _m[6] * c.r + _m[7] * c.g + _m[8] * c.b,
  );

  /// XYZ → linear sRGB, using the exact inverse of the forward matrix so
  /// round trips are lossless. Does not clip.
  LinearRgb toLinearRgb() => LinearRgb(
    _mInv[0] * x + _mInv[1] * y + _mInv[2] * z,
    _mInv[3] * x + _mInv[4] * y + _mInv[5] * z,
    _mInv[6] * x + _mInv[7] * y + _mInv[8] * z,
  );

  /// The D65 white point as produced by the sRGB matrix (row sums), so sRGB
  /// white maps to exactly L* = 100, a* = b* = 0.
  static final Xyz d65 = Xyz(
    _m[0] + _m[1] + _m[2],
    _m[3] + _m[4] + _m[5],
    _m[6] + _m[7] + _m[8],
  );

  @override
  String toString() => 'Xyz($x, $y, $z)';
}

// Linear sRGB → XYZ (D65), row-major: the matrix derived at full precision
// from the IEC 61966-2-1 primaries and D65 white point (the standard's
// four-digit rounding is too coarse for the published Lab reference values).
const List<double> _m = [
  0.4124564, 0.3575761, 0.1804375, //
  0.2126729, 0.7151522, 0.0721750, //
  0.0193339, 0.1191920, 0.9503041, //
];

final List<double> _mInv = invert3(_m);

const double _epsilon = 216 / 24389;
const double _kappa = 24389 / 27;

double _f(double t) => t > _epsilon ? _cbrt(t) : (_kappa * t + 16) / 116;

double _fInv(double f) {
  final f3 = f * f * f;
  return f3 > _epsilon ? f3 : (116 * f - 16) / _kappa;
}

double _cbrt(double v) =>
    v < 0 ? -math.pow(-v, 1 / 3).toDouble() : math.pow(v, 1 / 3).toDouble();

/// CIELAB (D65). Conversions never clip, so out-of-gamut colours are kept.
class Lab {
  const Lab(this.l, this.a, this.b);

  final double l;
  final double a;
  final double b;

  /// L*, the perceptual lightness used for value studies (0..100).
  double get lightness => l;

  factory Lab.fromXyz(Xyz xyz) {
    final w = Xyz.d65;
    final fx = _f(xyz.x / w.x);
    final fy = _f(xyz.y / w.y);
    final fz = _f(xyz.z / w.z);
    return Lab(116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz));
  }

  factory Lab.fromSrgb(Srgb c) => Lab.fromXyz(Xyz.fromLinearRgb(c.toLinear()));

  /// Parses `#RRGGBB`; see [Srgb.fromHex].
  factory Lab.fromHex(String hex) => Lab.fromSrgb(Srgb.fromHex(hex));

  Xyz toXyz() {
    final w = Xyz.d65;
    final fy = (l + 16) / 116;
    final fx = fy + a / 500;
    final fz = fy - b / 200;
    final yr = l > _kappa * _epsilon ? fy * fy * fy : l / _kappa;
    return Xyz(_fInv(fx) * w.x, yr * w.y, _fInv(fz) * w.z);
  }

  /// Unclipped sRGB; check [Srgb.isInGamut] before relying on it.
  Srgb toSrgb() => toXyz().toLinearRgb().toSrgb();

  /// Uppercase `#RRGGBB`, clamped to gamut.
  String toHex() => toSrgb().toHex();

  @override
  String toString() => 'Lab($l, $a, $b)';
}
