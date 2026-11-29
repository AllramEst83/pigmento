/// Row-major 3×3 matrix helpers for the colour conversions.
library;

/// Exact (to floating point) inverse of a row-major 3×3 matrix.
List<double> invert3(List<double> m) {
  final a = m[0], b = m[1], c = m[2];
  final d = m[3], e = m[4], f = m[5];
  final g = m[6], h = m[7], i = m[8];
  final cofA = e * i - f * h;
  final cofB = -(d * i - f * g);
  final cofC = d * h - e * g;
  final det = a * cofA + b * cofB + c * cofC;
  return List.unmodifiable([
    cofA / det, -(b * i - c * h) / det, (b * f - c * e) / det, //
    cofB / det, (a * i - c * g) / det, -(a * f - c * d) / det, //
    cofC / det, -(a * h - b * g) / det, (a * e - b * d) / det, //
  ]);
}

/// `m · (x, y, z)` for a row-major 3×3 matrix.
(double, double, double) mul3(List<double> m, double x, double y, double z) => (
  m[0] * x + m[1] * y + m[2] * z,
  m[3] * x + m[4] * y + m[5] * z,
  m[6] * x + m[7] * y + m[8] * z,
);
