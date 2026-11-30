import '../model/swatch.dart';

/// The palette name used when a swatch name is blank.
const String paletteFallbackName = 'Swatch';

final RegExp _breaks = RegExp(r'[\x00-\x1F\x7F]+');
final RegExp _spaces = RegExp(r' {2,}');

/// [s] on one line: control characters (tabs, line breaks) become spaces,
/// runs of spaces collapse and the ends are trimmed.
String _oneLine(String s) =>
    s.replaceAll(_breaks, ' ').replaceAll(_spaces, ' ').trim();

/// The name a palette file gives [swatch], or [paletteFallbackName] when
/// it is blank.
String paletteName(Swatch swatch) {
  final name = _oneLine(swatch.name);
  return name.isEmpty ? paletteFallbackName : name;
}

/// The name a palette file gives [entry]: `<code> <name>`, or whichever
/// part is not blank, or the pencil hex when both are.
String paletteEntryName(SwatchEntry entry) {
  final label = _oneLine('${_oneLine(entry.code)} ${_oneLine(entry.name)}');
  return label.isEmpty ? entry.hex : label;
}
