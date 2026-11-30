import '../../core/color/cielab.dart';
import '../../core/color/color_item_color.dart';
import '../../core/harmony/harmony_engine.dart';
import '../../core/matching/match_thresholds.dart' show noClosePencilAbove;
import '../../core/matching/matcher.dart';
import '../../core/model/color_system.dart';
import '../../core/model/swatch.dart';
import '../extract/extract_controller.dart';
import '../wheel/wheel_screen.dart' show harmonyLabel;

/// The note given to a harmony slot no owned pencil is close to.
const String noClosePencilNote = 'No close pencil';

/// How many candidates an entry keeps.
const int swatchCandidateCount = 3;

SwatchCandidate candidateOf(MatchCandidate c) => SwatchCandidate(
  code: c.item.code,
  name: c.item.name,
  hex: c.item.hex,
  deltaE: c.deltaE,
);

List<SwatchCandidate> _top(Matcher matcher, Lab target) => [
  for (final c in matcher.match(target, count: swatchCandidateCount).candidates)
    candidateOf(c),
];

/// The entries of the Extract strip, in strip order: the pencil shown, the
/// (mood-shifted) photo colour it was matched to and its top 3.
List<SwatchEntry> entriesFromExtract(ExtractView view) => [
  for (final s in view.swatches)
    if (s.pencil case final pencil?)
      SwatchEntry(
        code: pencil.item.code,
        name: pencil.item.name,
        hex: pencil.item.hex,
        originalHex: s.colors.first.shifted.toHex(),
        candidates: [for (final c in s.candidates) candidateOf(c)],
      ),
];

/// The entries of a harmony: the base, then each slot. The original colour
/// is the slot's target; slots with no close pencil get [noClosePencilNote].
List<SwatchEntry> entriesFromHarmony(HarmonyResult result, Matcher matcher) => [
  for (final slot in [result.baseSlot, ...result.slots])
    if (slot.candidate case final pencil?)
      SwatchEntry(
        code: pencil.item.code,
        name: pencil.item.name,
        hex: pencil.item.hex,
        originalHex: slot.targetOkLch.toHex(),
        note: slot.noClosePencil ? noClosePencilNote : null,
        candidates: _top(matcher, slot.targetOkLch.toOkLab().toLab()),
      ),
];

/// The entries of picked pencils, in pick order. They have no original
/// colour; the top 3 are matched on each pencil's own colour.
List<SwatchEntry> entriesFromPicks(List<ColorItem> picks, Matcher matcher) => [
  for (final item in picks)
    SwatchEntry(
      code: item.code,
      name: item.name,
      hex: item.hex,
      candidates: _top(matcher, item.lab),
    ),
];

/// [entries] matched again to [palette]: each entry becomes the nearest
/// pencil to its original colour (or its own hex when it has none), with a
/// fresh top 3. Original colours and the user's notes are kept; the
/// automatic [noClosePencilNote] is set or cleared from the new distance.
List<SwatchEntry> rematchEntries(
  List<SwatchEntry> entries,
  List<ColorItem> palette,
) {
  if (palette.isEmpty) return entries;
  final matcher = Matcher(palette);
  return [
    for (final e in entries)
      () {
        final top = _top(matcher, Lab.fromHex(e.matchHex));
        final best = top.first;
        return SwatchEntry(
          code: best.code,
          name: best.name,
          hex: best.hex,
          originalHex: e.originalHex,
          // The automatic note follows the new match; the user's own stays.
          note: e.note == null || e.note == noClosePencilNote
              ? (best.deltaE > noClosePencilAbove ? noClosePencilNote : null)
              : e.note,
          candidates: top,
        );
      }(),
  ];
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _two(int n) => n.toString().padLeft(2, '0');

/// "30 Nov 14:05".
String formatDayTime(DateTime t) =>
    '${t.day} ${_months[t.month - 1]} ${_two(t.hour)}:${_two(t.minute)}';

/// "30 Nov 2026".
String formatDate(DateTime t) => '${t.day} ${_months[t.month - 1]} ${t.year}';

/// User-facing label of a swatch source.
String sourceLabel(SwatchSource source) => switch (source) {
  SwatchSource.photo => 'Photo',
  SwatchSource.harmony => 'Harmony',
  SwatchSource.picks => 'Picks',
};

/// The name the save dialog suggests: "Photo 30 Nov 14:05",
/// "Triadic 30 Nov 14:05" or "Picks 30 Nov 14:05".
String defaultSwatchName(
  SwatchSource source,
  DateTime now, {
  HarmonyType? harmonyType,
}) {
  final prefix = source == SwatchSource.harmony && harmonyType != null
      ? harmonyLabel(harmonyType)
      : sourceLabel(source);
  return '$prefix ${formatDayTime(now)}';
}
