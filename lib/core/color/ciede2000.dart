import 'dart:math' as math;

import 'cielab.dart';

const double _deg = math.pi / 180;
final double _pow25to7 = math.pow(25, 7).toDouble();

/// CIEDE2000 colour difference ΔE00 between two CIELAB colours, following
/// Sharma, Wu & Dalal (2005), including the hue-difference and mean-hue
/// edge cases when either chroma is zero.
double ciede2000(Lab x, Lab y, {double kL = 1, double kC = 1, double kH = 1}) {
  final c1 = math.sqrt(x.a * x.a + x.b * x.b);
  final c2 = math.sqrt(y.a * y.a + y.b * y.b);
  final cBar = (c1 + c2) / 2;
  final cBar7 = math.pow(cBar, 7).toDouble();
  final g = 0.5 * (1 - math.sqrt(cBar7 / (cBar7 + _pow25to7)));

  final a1p = (1 + g) * x.a;
  final a2p = (1 + g) * y.a;
  final c1p = math.sqrt(a1p * a1p + x.b * x.b);
  final c2p = math.sqrt(a2p * a2p + y.b * y.b);
  final h1p = _hueDeg(x.b, a1p);
  final h2p = _hueDeg(y.b, a2p);

  final dLp = y.l - x.l;
  final dCp = c2p - c1p;

  final chromaProduct = c1p * c2p;
  double dhp;
  if (chromaProduct == 0) {
    dhp = 0;
  } else {
    dhp = h2p - h1p;
    if (dhp > 180) {
      dhp -= 360;
    } else if (dhp < -180) {
      dhp += 360;
    }
  }
  final dHp = 2 * math.sqrt(chromaProduct) * math.sin(dhp / 2 * _deg);

  final lBarP = (x.l + y.l) / 2;
  final cBarP = (c1p + c2p) / 2;
  double hBarP;
  if (chromaProduct == 0) {
    hBarP = h1p + h2p;
  } else if ((h1p - h2p).abs() <= 180) {
    hBarP = (h1p + h2p) / 2;
  } else if (h1p + h2p < 360) {
    hBarP = (h1p + h2p + 360) / 2;
  } else {
    hBarP = (h1p + h2p - 360) / 2;
  }

  final t =
      1 -
      0.17 * math.cos((hBarP - 30) * _deg) +
      0.24 * math.cos(2 * hBarP * _deg) +
      0.32 * math.cos((3 * hBarP + 6) * _deg) -
      0.20 * math.cos((4 * hBarP - 63) * _deg);
  final dTheta = 30 * math.exp(-math.pow((hBarP - 275) / 25, 2));
  final cBarP7 = math.pow(cBarP, 7).toDouble();
  final rC = 2 * math.sqrt(cBarP7 / (cBarP7 + _pow25to7));
  final lBarP50sq = (lBarP - 50) * (lBarP - 50);
  final sL = 1 + 0.015 * lBarP50sq / math.sqrt(20 + lBarP50sq);
  final sC = 1 + 0.045 * cBarP;
  final sH = 1 + 0.015 * cBarP * t;
  final rT = -math.sin(2 * dTheta * _deg) * rC;

  final lTerm = dLp / (kL * sL);
  final cTerm = dCp / (kC * sC);
  final hTerm = dHp / (kH * sH);
  return math.sqrt(
    lTerm * lTerm + cTerm * cTerm + hTerm * hTerm + rT * cTerm * hTerm,
  );
}

double _hueDeg(double b, double ap) {
  if (b == 0 && ap == 0) return 0;
  final h = math.atan2(b, ap) / _deg;
  return h < 0 ? h + 360 : h;
}
