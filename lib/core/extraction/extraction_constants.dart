/// Every tunable of the photo extraction engine, in one place.
library;

/// Seed for `Random` in k-means++ initialisation. `dart:math`'s `Random` is
/// deterministic for a given seed within the Dart VM.
const int extractionSeed = 42;

/// Long side, in pixels, of the normalised image extraction works on.
const int normalizeLongSide = 256;

/// Pixels whose alpha (0..255) is below this are transparent and ignored.
const int alphaThreshold = 128;

/// Smallest and largest colour count a request may ask for.
const int minColorCount = 3;
const int maxColorCount = 12;

/// k-means runs with K = min(overClusterFactor × count, maxClusters).
const int overClusterFactor = 2;
const int maxClusters = 24;

/// k-means stops after this many iterations even if not converged.
const int kmeansMaxIterations = 30;

/// k-means has converged when no centroid moves more than this squared
/// OKLab distance in an iteration.
const double kmeansConvergenceEpsilon = 1e-8;

/// Clusters closer than this CIEDE2000 distance are merged.
const double dedupeDeltaE = 4.0;

/// Distinct mode only considers clusters with at least this prominence.
const double distinctMinProminence = 0.005;

/// Tap-to-pick and white balance average a (2r + 1)² window around the spot.
const int sampleRadius = 1;

/// Half-size of the window a magnifier pick averages over, in
/// full-resolution display pixels: (2·r + 1)² = 3×3, small enough to hit a
/// thin line, large enough to smooth JPEG noise.
const int fineSampleRadius = 1;

/// White balance leaves the image unchanged when the reference patch has a
/// linear channel below this (it cannot be scaled to neutral sensibly).
const double whiteBalanceMinChannel = 1e-4;

/// Bisection steps used to reduce chroma until a colour is in sRGB gamut.
const int gamutSearchSteps = 32;

// Mood factors (OKLCH, L in 0..1).

/// Pastel: L → L + (pastelTargetL − L) · pastelLightMix, C × pastelChroma.
const double pastelTargetL = 0.92;
const double pastelLightMix = 0.5;
const double pastelChroma = 0.45;

/// Muted: C × mutedChroma.
const double mutedChroma = 0.55;

/// Vivid: C × vividChroma.
const double vividChroma = 1.35;

/// Dark: L × darkLightness, C × darkChroma.
const double darkLightness = 0.7;
const double darkChroma = 0.9;
