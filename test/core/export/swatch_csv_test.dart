import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/color/ciede2000.dart';
import 'package:pigmento/core/color/cielab.dart';
import 'package:pigmento/core/export/export_file_name.dart';
import 'package:pigmento/core/export/export_labels.dart';
import 'package:pigmento/core/export/swatch_csv.dart';
import 'package:pigmento/core/model/swatch.dart';

Swatch _swatch(List<SwatchEntry> entries) => Swatch(
  id: 1,
  name: 'S',
  createdAt: DateTime(2026, 11, 30),
  updatedAt: DateTime(2026, 11, 30),
  systemId: 'sys',
  source: SwatchSource.photo,
  entries: entries,
);

void main() {
  group('exportSwatchCsv', () {
    test('header, one row per entry in order, CRLF, quoting, blanks', () {
      final csv = exportSwatchCsv(
        _swatch(const [
          SwatchEntry(
            code: '001',
            name: 'White',
            hex: '#FFFFFF',
            originalHex: '#F0F0F0',
          ),
          SwatchEntry(code: '070', name: 'Red, "scarlet"', hex: '#C0392B'),
          SwatchEntry(code: '009', name: 'Black\nline', hex: '#000000'),
        ]),
      );
      final de = ciede2000(Lab.fromHex('#F0F0F0'), Lab.fromHex('#FFFFFF'));
      final red = Lab.fromHex('#C0392B').l;
      expect(
        csv,
        'code,name,hex,L*,photo hex,delta E\r\n'
        '001,White,#FFFFFF,100.0,#F0F0F0,${de.toStringAsFixed(1)}\r\n'
        '070,"Red, ""scarlet""",#C0392B,${red.toStringAsFixed(1)},,\r\n'
        '009,"Black\nline",#000000,0.0,,\r\n',
      );
    });

    test('an empty swatch is the header only', () {
      expect(
        exportSwatchCsv(_swatch(const [])),
        'code,name,hex,L*,photo hex,'
        'delta E\r\n',
      );
    });

    test('UTF-8 without BOM', () {
      final bytes = utf8.encode(
        exportSwatchCsv(
          _swatch(const [
            SwatchEntry(code: 'é', name: 'Bleu ciel', hex: '#87CEEB'),
          ]),
        ),
      );
      expect(bytes.take(3), isNot([0xEF, 0xBB, 0xBF]));
      expect(utf8.decode(bytes), contains('é,Bleu ciel'));
    });

    test('csvField leaves plain fields alone', () {
      expect(csvField('abc'), 'abc');
      expect(csvField('a"b'), '"a""b"');
      expect(csvField('a\rb'), '"a\rb"');
    });

    test('oneDecimal never gives -0.0', () {
      expect(oneDecimal(-0.00001), '0.0');
      expect(oneDecimal(54.26), '54.3');
    });
  });

  group('exportFileName', () {
    test('sanitises and falls back', () {
      expect(exportFileName('Town roofs', 'png'), 'Town roofs.png');
      expect(
        exportFileName('a/b\\c:d*e?f"g<h>i|j', 'csv'),
        'a_b_c_d_e_f_g_h_i_j.csv',
      );
      expect(exportFileName('  ..hidden.  ', 'json'), 'hidden.json');
      expect(exportFileName('tab\there', 'png'), 'tab_here.png');
      expect(exportFileName('', 'png'), 'swatch.png');
      expect(exportFileName('///', 'png'), 'swatch.png');
      expect(
        exportFileName('x' * 200, 'png'),
        '${'x' * exportFileStemMaxLength}.png',
      );
      // No leading space left after the leading dots go.
      expect(exportFileName('. foo', 'png'), 'foo.png');
      expect(exportFileName('.. . bar', 'png'), 'bar.png');
      // Truncation must not leave trailing dots or spaces.
      expect(exportFileName('${'y' * 77}. . tail', 'csv'), '${'y' * 77}.csv');
    });
  });

  group('export labels', () {
    test('encode and decode round trip; unknown names skipped', () {
      expect(encodeExportLabels(defaultExportLabels), 'number');
      expect(encodeExportLabels({}), '');
      expect(decodeExportLabels(''), isEmpty);
      final all = ExportLabel.values.toSet();
      expect(decodeExportLabels(encodeExportLabels(all)), all);
      expect(decodeExportLabels('hex,bogus,name'), {
        ExportLabel.name,
        ExportLabel.hex,
      });
    });
  });
}
