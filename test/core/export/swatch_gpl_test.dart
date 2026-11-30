import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/export/swatch_gpl.dart';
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

void main() {
  group('exportSwatchGpl', () {
    test('header, one right-aligned line per entry in order, LF', () {
      final gpl = exportSwatchGpl(
        _swatch('Town roofs', const [
          SwatchEntry(code: '070', name: 'Scarlet', hex: '#C0392B'),
          SwatchEntry(code: '009', name: 'Black', hex: '#050a00'),
          SwatchEntry(code: '001', name: 'White', hex: '#FFFFFF'),
        ]),
      );
      expect(
        gpl,
        'GIMP Palette\n'
        'Name: Town roofs\n'
        'Columns: 0\n'
        '#\n'
        '192  57  43\t070 Scarlet\n'
        '  5  10   0\t009 Black\n'
        '255 255 255\t001 White\n',
      );
      expect(gpl, isNot(contains('\r')));
    });

    test('non-ASCII names stay as they are, encoded as UTF-8', () {
      final gpl = exportSwatchGpl(
        _swatch('Côte', const [
          SwatchEntry(code: '070', name: 'Rouge écarlate', hex: '#C0392B'),
          SwatchEntry(code: '508', name: "Payne's grey", hex: '#4B5360'),
        ]),
      );
      expect(gpl.split('\n')[1], 'Name: Côte');
      expect(gpl, contains('192  57  43\t070 Rouge écarlate\n'));
      expect(gpl, contains(" 75  83  96\t508 Payne's grey\n"));
      final bytes = utf8.encode(gpl);
      expect(bytes.take(3), isNot([0xEF, 0xBB, 0xBF]));
      // "Côte": ô as the UTF-8 pair C3 B4.
      expect(bytes.sublist(19, 24), [0x43, 0xC3, 0xB4, 0x74, 0x65]);
    });

    test('blank names fall back; line breaks and tabs become spaces', () {
      final gpl = exportSwatchGpl(
        _swatch(' \n ', const [
          SwatchEntry(code: '', name: '', hex: '#000000'),
          SwatchEntry(code: '7', name: 'Two\nlines\tand tab', hex: '#010203'),
        ]),
      );
      expect(
        gpl,
        'GIMP Palette\n'
        'Name: Swatch\n'
        'Columns: 0\n'
        '#\n'
        '  0   0   0\t#000000\n'
        '  1   2   3\t7 Two lines and tab\n',
      );
    });

    test('empty swatch: header only', () {
      expect(
        exportSwatchGpl(_swatch('S', const [])),
        'GIMP Palette\nName: S\nColumns: 0\n#\n',
      );
    });

    test('deterministic', () {
      Swatch s() => _swatch('S', const [
        SwatchEntry(code: '1', name: 'A', hex: '#123456'),
      ]);
      expect(exportSwatchGpl(s()), exportSwatchGpl(s()));
    });
  });
}
