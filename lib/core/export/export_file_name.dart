/// The longest file name stem an export gets, in characters.
const int exportFileStemMaxLength = 80;

/// The stem used when a swatch name has nothing usable left.
const String exportFallbackStem = 'swatch';

final RegExp _unsafe = RegExp(r'[\\/:*?"<>|\x00-\x1F\x7F]');
final RegExp _spaces = RegExp(r'\s+');

/// A safe file name for exporting [swatchName] as [extension] (without the
/// dot): path separators, reserved and control characters become `_`,
/// whitespace collapses, leading dots and trailing dots or spaces go.
String exportFileName(String swatchName, String extension) {
  var stem = _trimEnds(
    swatchName.replaceAll(_unsafe, '_').replaceAll(_spaces, ' '),
  );
  if (stem.runes.length > exportFileStemMaxLength) {
    // Cut by code point so a surrogate pair is never split.
    stem = _trimEnds(
      String.fromCharCodes(stem.runes.take(exportFileStemMaxLength)),
    );
  }
  if (stem.isEmpty || RegExp(r'^_+$').hasMatch(stem)) {
    stem = exportFallbackStem;
  }
  return '$stem.$extension';
}

/// [s] without leading spaces and dots, nor trailing dots and spaces.
String _trimEnds(String s) =>
    s.replaceFirst(RegExp(r'^[. ]+'), '').replaceFirst(RegExp(r'[. ]+$'), '');
