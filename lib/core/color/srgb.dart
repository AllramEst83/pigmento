import 'dart:math' as math;

/// A colour in gamma-encoded sRGB, components nominally in 0..1.
///
/// Components may lie outside 0..1 when the colour came from a conversion of
/// an out-of-gamut target; nothing clips except [toHex].
class Srgb {
  const Srgb(this.r, this.g, this.b);

  final double r;
  final double g;
  final double b;

  static final RegExp _hexPattern = RegExp(r'^#?([0-9a-fA-F]{6})$');

  /// Parses `#RRGGBB` or `RRGGBB` (any case). Anything else, including the
  /// three-digit shorthand, throws a [FormatException].
  factory Srgb.fromHex(String hex) {
    final match = _hexPattern.firstMatch(hex.trim());
    if (match == null) {
      throw FormatException('Expected a colour as #RRGGBB', hex);
    }
    final value = int.parse(match.group(1)!, radix: 16);
    return Srgb(
      ((value >> 16) & 0xFF) / 255,
      ((value >> 8) & 0xFF) / 255,
      (value & 0xFF) / 255,
    );
  }

  /// Uppercase `#RRGGBB`, clamped to the sRGB gamut. Use [isInGamut] first
  /// when the caller needs to know whether clamping happened.
  String toHex() {
    String channel(double v) {
      final byte = (v.clamp(0.0, 1.0) * 255).round();
      return byte.toRadixString(16).padLeft(2, '0');
    }

    return '#${channel(r)}${channel(g)}${channel(b)}'.toUpperCase();
  }

  /// True when every component lies within 0..1, allowing [tolerance] for
  /// floating-point noise from conversions.
  bool isInGamut({double tolerance = 1e-4}) =>
      _inUnit(r, tolerance) && _inUnit(g, tolerance) && _inUnit(b, tolerance);

  LinearRgb toLinear() =>
      LinearRgb(srgbToLinear(r), srgbToLinear(g), srgbToLinear(b));

  @override
  String toString() => 'Srgb($r, $g, $b)';
}

/// Linear-light sRGB (no transfer curve), components nominally in 0..1.
class LinearRgb {
  const LinearRgb(this.r, this.g, this.b);

  final double r;
  final double g;
  final double b;

  Srgb toSrgb() => Srgb(linearToSrgb(r), linearToSrgb(g), linearToSrgb(b));

  bool isInGamut({double tolerance = 1e-4}) =>
      toSrgb().isInGamut(tolerance: tolerance);

  @override
  String toString() => 'LinearRgb($r, $g, $b)';
}

bool _inUnit(double v, double tolerance) =>
    v >= -tolerance && v <= 1 + tolerance;

/// sRGB transfer function (IEC 61966-2-1), extended to negative values by
/// symmetry so out-of-gamut colours survive the round trip.
double srgbToLinear(double c) {
  final a = c.abs();
  final linear = a <= 0.04045 ? a / 12.92 : math.pow((a + 0.055) / 1.055, 2.4);
  return c < 0 ? -linear.toDouble() : linear.toDouble();
}

/// Inverse of [srgbToLinear].
double linearToSrgb(double c) {
  final a = c.abs();
  final encoded = a <= 0.0031308
      ? a * 12.92
      : 1.055 * math.pow(a, 1 / 2.4) - 0.055;
  return c < 0 ? -encoded.toDouble() : encoded.toDouble();
}
