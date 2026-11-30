import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/export/swatch_ase.dart';
import 'package:pigmento/core/model/swatch.dart';

Swatch _swatch(String name, List<SwatchEntry> entries) => Swatch(
  id: 1,
  name: name,
  createdAt: DateTime(2026, 11, 30),
  updatedAt: DateTime(2026, 11, 30),
  systemId: 'sys',
  source: SwatchSource.picks,
  entries: entries,
);

/// Reads the ASE blocks after the 12-byte header as (type, body).
List<(int, Uint8List)> _blocks(Uint8List ase) {
  final d = ByteData.sublistView(ase);
  final blocks = <(int, Uint8List)>[];
  var o = 12;
  while (o < ase.length) {
    final type = d.getUint16(o);
    final len = d.getUint32(o + 2);
    blocks.add((type, Uint8List.sublistView(ase, o + 6, o + 6 + len)));
    o += 6 + len;
  }
  expect(o, ase.length);
  return blocks;
}

/// The UTF-16BE name at the start of a block body.
String _name(Uint8List body) {
  final d = ByteData.sublistView(body);
  final n = d.getUint16(0);
  expect(d.getUint16(2 + (n - 1) * 2), 0, reason: 'null terminator');
  return String.fromCharCodes([
    for (var i = 0; i < n - 1; i++) d.getUint16(2 + i * 2),
  ]);
}

void main() {
  group('exportSwatchAse', () {
    test('one entry: bytes match the hand-computed file', () {
      final ase = exportSwatchAse(
        _swatch('S', const [SwatchEntry(code: '1', name: 'A', hex: '#FF8000')]),
      );
      expect(ase, [
        // ASEF, version 1.0, 3 blocks.
        0x41, 0x53, 0x45, 0x46, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x03,
        // Group start, 6 bytes: name length 2, "S", null.
        0xC0, 0x01, 0x00, 0x00, 0x00, 0x06, 0x00, 0x02, 0x00, 0x53, 0x00, 0x00,
        // Colour, 28 bytes: name length 4, "1 A", null.
        0x00, 0x01, 0x00, 0x00, 0x00, 0x1C, 0x00, 0x04,
        0x00, 0x31, 0x00, 0x20, 0x00, 0x41, 0x00, 0x00,
        // "RGB ", 1.0, 128/255, 0.0 as big-endian float32, global.
        0x52, 0x47, 0x42, 0x20,
        0x3F, 0x80, 0x00, 0x00,
        0x3F, 0x00, 0x80, 0x81,
        0x00, 0x00, 0x00, 0x00,
        0x00, 0x00,
        // Group end, 0 bytes.
        0xC0, 0x02, 0x00, 0x00, 0x00, 0x00,
      ]);
    });

    test('three entries: block count 5, group, colours in order, end', () {
      final ase = exportSwatchAse(
        _swatch('Town roofs', const [
          SwatchEntry(code: '070', name: 'Scarlet', hex: '#336699'),
          SwatchEntry(code: '009', name: 'Black', hex: '#000000'),
          SwatchEntry(code: '001', name: 'White', hex: '#ffffff'),
        ]),
      );
      final d = ByteData.sublistView(ase);
      expect(String.fromCharCodes(ase.sublist(0, 4)), 'ASEF');
      expect(d.getUint16(4), 1);
      expect(d.getUint16(6), 0);
      expect(d.getUint32(8), 5);
      final blocks = _blocks(ase);
      expect(blocks.map((b) => b.$1), [
        aseGroupStart,
        aseColorEntry,
        aseColorEntry,
        aseColorEntry,
        aseGroupEnd,
      ]);
      expect(_name(blocks.first.$2), 'Town roofs');
      expect(blocks.last.$2, isEmpty);
      expect(
        [for (final b in blocks.sublist(1, 4)) _name(b.$2)],
        ['070 Scarlet', '009 Black', '001 White'],
      );
      // #336699 → 0x33/255, 0x66/255, 0x99/255.
      final first = blocks[1].$2;
      final after = 2 + ('070 Scarlet'.length + 1) * 2;
      expect(String.fromCharCodes(first.sublist(after, after + 4)), 'RGB ');
      expect(first.sublist(after + 4, after + 16), [
        0x3E, 0x4C, 0xCC, 0xCD, //
        0x3E, 0xCC, 0xCC, 0xCD,
        0x3F, 0x19, 0x99, 0x9A,
      ]);
      expect(ByteData.sublistView(first).getUint16(after + 16), aseGlobalColor);
      final white = blocks[3].$2;
      final wAfter = 2 + ('001 White'.length + 1) * 2 + 4;
      final wd = ByteData.sublistView(white);
      expect(
        [for (var i = 0; i < 3; i++) wd.getFloat32(wAfter + i * 4)],
        [1.0, 1.0, 1.0],
      );
    });

    test('non-ASCII names are UTF-16BE; astral characters take two units', () {
      final ase = exportSwatchAse(
        _swatch('Ciel 🌅', const [
          SwatchEntry(code: '070', name: 'Rouge écarlate', hex: '#C0392B'),
        ]),
      );
      final blocks = _blocks(ase);
      final group = blocks.first.$2;
      // "Ciel " + surrogate pair + null = 8 units.
      expect(ByteData.sublistView(group).getUint16(0), 8);
      expect(_name(group), 'Ciel 🌅');
      final colour = blocks[1].$2;
      expect(_name(colour), '070 Rouge écarlate');
      // "070 " is 4 units, then R o u g e space, then é.
      final e = 2 + (4 + 6) * 2;
      expect(colour.sublist(e, e + 2), [0x00, 0xE9]);
    });

    test('blank names fall back: swatch to "Swatch", entry to its hex', () {
      final ase = exportSwatchAse(
        _swatch('  ', const [
          SwatchEntry(code: '', name: '', hex: '#FF0000'),
          SwatchEntry(code: '5', name: '', hex: '#00FF00'),
        ]),
      );
      final blocks = _blocks(ase);
      expect(_name(blocks[0].$2), 'Swatch');
      expect(_name(blocks[1].$2), '#FF0000');
      expect(_name(blocks[2].$2), '5');
    });

    test('empty swatch: group start and end only', () {
      final ase = exportSwatchAse(_swatch('S', const []));
      expect(ByteData.sublistView(ase).getUint32(8), 2);
      expect(_blocks(ase).map((b) => b.$1), [aseGroupStart, aseGroupEnd]);
    });

    test('deterministic', () {
      Swatch s() => _swatch('S', const [
        SwatchEntry(code: '1', name: 'A', hex: '#123456'),
        SwatchEntry(code: '2', name: 'B', hex: '#654321'),
      ]);
      expect(exportSwatchAse(s()), exportSwatchAse(s()));
    });
  });
}
