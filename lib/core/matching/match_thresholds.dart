// Every matching and harmony threshold lives here. Nothing else in the app
// may hold a literal ΔE or chroma threshold; change these to retune.

/// How close the best pencil is to a target colour.
enum MatchGrade { great, close, far }

/// Largest CIEDE2000 ΔE graded [MatchGrade.great].
const double greatMax = 5;

/// Largest CIEDE2000 ΔE graded [MatchGrade.close]; anything above is
/// [MatchGrade.far].
const double closeMax = 10;

/// A harmony slot whose best pencil is further than this ΔE is marked
/// "no close pencil". Also bounds duplicate avoidance: a slot only swaps a
/// repeated pencil for an unused one within this ΔE.
const double noClosePencilAbove = 15;

/// OKLCH chroma below which a harmony base counts as near-neutral and its
/// harmonies are flagged as unreliable.
const double lowChromaLimit = 0.04;

/// The grade for a CIEDE2000 [deltaE].
MatchGrade gradeFor(double deltaE) {
  if (deltaE <= greatMax) return MatchGrade.great;
  if (deltaE <= closeMax) return MatchGrade.close;
  return MatchGrade.far;
}
