import '../color/srgb.dart';
import '../model/swatch.dart';
import 'swatch_palette_names.dart';

/// [swatch] as a GIMP palette (.gpl), read by GIMP and Krita: the header
/// `GIMP Palette`, `Name:`, `Columns: 0` and `#`, then one line per entry in
/// swatch order, `R G B<TAB><code> <name>`, each channel right-aligned in
/// three characters. LF line ends; encode as UTF-8 without a BOM.
String exportSwatchGpl(Swatch swatch) {
  final out = StringBuffer()
    ..write('GIMP Palette\n')
    ..write('Name: ${paletteName(swatch)}\n')
    ..write('Columns: 0\n')
    ..write('#\n');
  for (final e in swatch.entries) {
    final (r, g, b) = rgbBytes(e.hex);
    String channel(int v) => '$v'.padLeft(3);
    out.write(
      '${channel(r)} ${channel(g)} ${channel(b)}\t${paletteEntryName(e)}\n',
    );
  }
  return out.toString();
}

/// The 0–255 channels of a `#RRGGBB` [hex].
(int, int, int) rgbBytes(String hex) {
  final c = Srgb.fromHex(hex);
  int byte(double v) => (v * 255).round();
  return (byte(c.r), byte(c.g), byte(c.b));
}
