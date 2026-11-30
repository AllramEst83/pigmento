import 'dart:typed_data';

import '../color/srgb.dart';
import '../model/swatch.dart';
import 'swatch_palette_names.dart';

/// ASE block types.
const int aseGroupStart = 0xC001;
const int aseGroupEnd = 0xC002;
const int aseColorEntry = 0x0001;

/// ASE colour type of every entry: global.
const int aseGlobalColor = 0;

/// [swatch] as Adobe Swatch Exchange (.ase) bytes, read by Photoshop,
/// Procreate and Krita: `ASEF`, version 1.0, the block count, then a group
/// named after the swatch holding one global RGB colour per entry in swatch
/// order (named `<code> <name>`), and the group end. Big-endian throughout;
/// names are UTF-16BE with a null terminator their length counts.
Uint8List exportSwatchAse(Swatch swatch) {
  final out = BytesBuilder(copy: false);
  void u16(int v) => out.add([(v >> 8) & 0xFF, v & 0xFF]);
  void u32(int v) =>
      out.add((ByteData(4)..setUint32(0, v)).buffer.asUint8List());
  void f32(double v) =>
      out.add((ByteData(4)..setFloat32(0, v)).buffer.asUint8List());

  /// A name: its length in UTF-16 units with the terminator, the units,
  /// then the terminator.
  Uint8List nameBytes(String name) {
    final units = name.codeUnits;
    final b = ByteData(2 + (units.length + 1) * 2)
      ..setUint16(0, units.length + 1);
    for (final (i, u) in units.indexed) {
      b.setUint16(2 + i * 2, u);
    }
    return b.buffer.asUint8List();
  }

  out.add('ASEF'.codeUnits);
  u16(1);
  u16(0);
  u32(swatch.entries.length + 2);

  final group = nameBytes(paletteName(swatch));
  u16(aseGroupStart);
  u32(group.length);
  out.add(group);

  for (final e in swatch.entries) {
    final name = nameBytes(paletteEntryName(e));
    final c = Srgb.fromHex(e.hex);
    u16(aseColorEntry);
    u32(name.length + 4 + 3 * 4 + 2);
    out.add(name);
    out.add('RGB '.codeUnits);
    f32(c.r);
    f32(c.g);
    f32(c.b);
    u16(aseGlobalColor);
  }

  u16(aseGroupEnd);
  u32(0);
  return out.takeBytes();
}
