import 'dart:math' as math;
import 'dart:typed_data';

import 'extraction_constants.dart';

/// Result of [kmeans]. Index i of every list describes cluster i; the first
/// clusters are the fixed centroids, in the order given.
class KMeansResult {
  const KMeansResult({
    required this.centroids,
    required this.counts,
    required this.representatives,
  });

  /// Centroids as `[l, a, b]` triples.
  final List<Float64List> centroids;

  /// Number of points assigned to each cluster.
  final List<int> counts;

  /// Index of the point nearest each centroid among its members, or among
  /// all points when the cluster is empty; -1 only when there are no points.
  final List<int> representatives;
}

double _dist2(Float64List p, int i, Float64List c) {
  final dl = p[i] - c[0];
  final da = p[i + 1] - c[1];
  final db = p[i + 2] - c[2];
  return dl * dl + da * da + db * db;
}

/// Seeded k-means++ on interleaved 3-D [points] (OKLab), with [k] clusters
/// in total of which the first [fixed] never move.
///
/// Initialisation draws the remaining centroids by D² sampling from
/// `Random(seed)`; it stops early when every point already coincides with a
/// centroid, so fewer than [k] clusters can come back (a uniform image gives
/// one). Ties in assignment go to the lowest cluster index. Iterates until no
/// free centroid moves more than [epsilon] (squared) or [maxIterations].
/// Empty free clusters keep their previous position.
KMeansResult kmeans(
  Float64List points, {
  required int k,
  List<List<double>> fixed = const [],
  int seed = extractionSeed,
  int maxIterations = kmeansMaxIterations,
  double epsilon = kmeansConvergenceEpsilon,
}) {
  if (points.length % 3 != 0) {
    throw ArgumentError.value(points.length, 'points', 'not a multiple of 3');
  }
  if (k < fixed.length) throw ArgumentError.value(k, 'k', '< fixed centroids');
  final n = points.length ~/ 3;
  final centroids = <Float64List>[
    for (final f in fixed) Float64List.fromList(f),
  ];
  if (n == 0) {
    return KMeansResult(
      centroids: centroids,
      counts: List.filled(centroids.length, 0),
      representatives: List.filled(centroids.length, -1),
    );
  }

  // k-means++ initialisation.
  final random = math.Random(seed);
  final d2 = Float64List(n)..fillRange(0, n, double.infinity);
  void relax(Float64List c) {
    for (var i = 0; i < n; i++) {
      final d = _dist2(points, i * 3, c);
      if (d < d2[i]) d2[i] = d;
    }
  }

  for (final c in centroids) {
    relax(c);
  }
  if (centroids.isEmpty && k > 0) {
    final i = random.nextInt(n);
    centroids.add(Float64List.fromList(points.sublist(i * 3, i * 3 + 3)));
    relax(centroids.last);
  }
  while (centroids.length < k) {
    var total = 0.0;
    for (var i = 0; i < n; i++) {
      total += d2[i];
    }
    if (total <= 0) break;
    final target = random.nextDouble() * total;
    var acc = 0.0;
    var pick = -1;
    var lastPositive = -1;
    for (var i = 0; i < n; i++) {
      if (d2[i] <= 0) continue;
      lastPositive = i;
      acc += d2[i];
      if (acc > target) {
        pick = i;
        break;
      }
    }
    if (pick < 0) pick = lastPositive; // Floating-point shortfall.
    centroids.add(Float64List.fromList(points.sublist(pick * 3, pick * 3 + 3)));
    relax(centroids.last);
  }

  final kk = centroids.length;
  final assignment = Int32List(n);
  void assign() {
    for (var i = 0; i < n; i++) {
      var best = 0;
      var bestD = _dist2(points, i * 3, centroids[0]);
      for (var c = 1; c < kk; c++) {
        final d = _dist2(points, i * 3, centroids[c]);
        if (d < bestD) {
          bestD = d;
          best = c;
        }
      }
      assignment[i] = best;
    }
  }

  final sums = Float64List(kk * 3);
  final counts = List<int>.filled(kk, 0);
  for (var iter = 0; iter < maxIterations; iter++) {
    assign();
    sums.fillRange(0, sums.length, 0);
    counts.fillRange(0, kk, 0);
    for (var i = 0; i < n; i++) {
      final c = assignment[i];
      counts[c]++;
      sums[c * 3] += points[i * 3];
      sums[c * 3 + 1] += points[i * 3 + 1];
      sums[c * 3 + 2] += points[i * 3 + 2];
    }
    var maxShift = 0.0;
    for (var c = fixed.length; c < kk; c++) {
      if (counts[c] == 0) continue;
      final next = Float64List.fromList([
        sums[c * 3] / counts[c],
        sums[c * 3 + 1] / counts[c],
        sums[c * 3 + 2] / counts[c],
      ]);
      final shift = _dist2(next, 0, centroids[c]);
      if (shift > maxShift) maxShift = shift;
      centroids[c] = next;
    }
    if (maxShift <= epsilon) break;
  }

  // Final assignment so counts and members match the returned centroids.
  assign();
  counts.fillRange(0, kk, 0);
  final repr = List<int>.filled(kk, -1);
  final reprD = Float64List(kk)..fillRange(0, kk, double.infinity);
  for (var i = 0; i < n; i++) {
    final c = assignment[i];
    counts[c]++;
    final d = _dist2(points, i * 3, centroids[c]);
    if (d < reprD[c]) {
      reprD[c] = d;
      repr[c] = i;
    }
  }
  for (var c = 0; c < kk; c++) {
    if (repr[c] >= 0) continue;
    for (var i = 0; i < n; i++) {
      final d = _dist2(points, i * 3, centroids[c]);
      if (d < reprD[c]) {
        reprD[c] = d;
        repr[c] = i;
      }
    }
  }
  return KMeansResult(
    centroids: centroids,
    counts: counts,
    representatives: repr,
  );
}
