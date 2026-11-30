import 'oklab.dart';

// Painter's RYB wheel anchors. Each is an sRGB colour pinned to a RYB hue;
// its OKLCH hue is computed once. Green and violet are deliberately not pure
// primaries: they sit nearer the greens and violets a pencil range has.
// Tuning these moves harmonies only through this file.
const String rybRedHex = '#FF0000'; // RYB 0
const String rybOrangeHex = '#FF8000'; // RYB 60
const String rybYellowHex = '#FFFF00'; // RYB 120
const String rybGreenHex = '#00A000'; // RYB 180
const String rybBlueHex = '#0000FF'; // RYB 240
const String rybVioletHex = '#8000C0'; // RYB 300

/// The anchors in RYB order; anchor `i` sits at RYB hue `i * 60`.
const List<String> rybAnchorHexes = [
  rybRedHex,
  rybOrangeHex,
  rybYellowHex,
  rybGreenHex,
  rybBlueHex,
  rybVioletHex,
];

const double _rybStep = 60;

/// OKLCH hue of each anchor, normalised to [0, 360).
final List<double> rybAnchorOkHues = List.unmodifiable(
  rybAnchorHexes.map((hex) => OkLch.fromHex(hex).h),
);

/// Anchor OKLCH hues unwrapped to be strictly increasing, with the first
/// anchor repeated at +360 to close the wheel.
final List<double> _unwrapped = _unwrap(rybAnchorOkHues);

List<double> _unwrap(List<double> hues) {
  final out = <double>[hues.first];
  for (var i = 1; i < hues.length; i++) {
    var h = hues[i];
    while (h <= out.last) {
      h += 360;
    }
    out.add(h);
  }
  out.add(hues.first + 360);
  if (out[out.length - 2] >= out.last) {
    throw StateError('RYB anchors are not monotonic in OKLCH hue');
  }
  return out;
}

/// Maps an OKLCH hue (degrees) to a painter's RYB hue (degrees), piecewise
/// linear between anchors, wrapping around. Result in [0, 360).
double okHueToRyb(double okHue) {
  final u = _unwrapped;
  var x = normalizeHue(okHue);
  if (x < u.first) x += 360;
  for (var i = 0; i < u.length - 1; i++) {
    if (x < u[i + 1] || i == u.length - 2) {
      final t = (x - u[i]) / (u[i + 1] - u[i]);
      return normalizeHue(_rybStep * (i + t));
    }
  }
  throw StateError('unreachable');
}

/// Inverse of [okHueToRyb]: painter's RYB hue → OKLCH hue, in [0, 360).
double rybToOkHue(double rybHue) {
  final u = _unwrapped;
  final r = normalizeHue(rybHue);
  final i = (r ~/ _rybStep).clamp(0, u.length - 2);
  final t = (r - i * _rybStep) / _rybStep;
  return normalizeHue(u[i] + t * (u[i + 1] - u[i]));
}
