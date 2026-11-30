import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart' show TtfParser;
import 'package:pdf/widgets.dart' as pw;
import 'package:pigmento/core/export/pdf_page_size.dart';
import 'package:pigmento/core/model/color_system.dart';
import 'package:pigmento/core/model/swatch.dart';
import 'package:pigmento/features/export/export_sheet.dart';
import 'package:pigmento/features/export/swatch_pdf.dart';

import '../helpers/palettes.dart';

SwatchPdfFonts _fonts() => SwatchPdfFonts(
  pw.Font.ttf(
    ByteData.sublistView(File(pdfRegularFontAsset).readAsBytesSync()),
  ),
  pw.Font.ttf(ByteData.sublistView(File(pdfBoldFontAsset).readAsBytesSync())),
);

List<SwatchEntry> _entries(int n) => [
  for (var i = 0; i < n; i++)
    SwatchEntry(
      code: '${i + 1}'.padLeft(3, '0'),
      name: i.isEven ? "Payne's grey" : 'Rouge écarlate',
      hex: '#${(i * 6).toRadixString(16).padLeft(2, '0')}4080',
    ),
];

SwatchPdfSpec _spec({
  PdfPageSize size = PdfPageSize.a4,
  int entries = 6,
  Uint8List? photo,
  List<PdfShoppingItem> notOwned = const [],
  List<PdfShoppingItem> better = const [],
}) => SwatchPdfSpec(
  pageSize: size,
  title: 'Town roofs',
  entries: _entries(entries),
  footer: "Caran d'Ache Supracolor Soft, colours approximate",
  photoPng: photo,
  notOwned: notOwned,
  betterMatches: better,
);

Future<SwatchPdfResult> _render(SwatchPdfSpec spec, {bool compress = false}) =>
    renderSwatchPdf(spec, fonts: _fonts(), compress: compress);

/// The raw bytes as Latin-1 text, for searching PDF syntax.
String _raw(Uint8List bytes) => latin1.decode(bytes);

/// The text drawn on each page of an uncompressed [pdf], decoded through
/// each font's ToUnicode CMap. Each shown string is one word as laid out;
/// words are joined with single spaces.
List<String> _pageTexts(Uint8List pdf) {
  final raw = _raw(pdf);
  final objects = <String, String>{
    for (final m in RegExp(
      r'(\d+) 0 obj\s*(.*?)endobj',
      dotAll: true,
    ).allMatches(raw))
      m.group(1)!: m.group(2)!,
  };
  String ref(String body, String key) =>
      RegExp('/$key\\s*(\\d+) 0 R').firstMatch(body)!.group(1)!;

  final cmaps = <String, Map<String, String>>{};
  Map<String, String> cmapOf(String fontId) => cmaps[fontId] ??= {
    for (final m in RegExp(
      r'<([0-9A-Fa-f]{4})>\s*<([0-9A-Fa-f]+)>',
    ).allMatches(objects[ref(objects[fontId]!, 'ToUnicode')]!))
      m.group(1)!.toUpperCase(): String.fromCharCodes([
        for (var i = 0; i < m.group(2)!.length; i += 4)
          int.parse(m.group(2)!.substring(i, i + 4), radix: 16),
      ]),
  };

  final pages = <String>[];
  for (final body in objects.values) {
    if (!RegExp(r'/Type\s*/Page[^s]').hasMatch(body)) continue;
    final fonts = {
      for (final m in RegExp(
        r'/(F\d+)\s*(\d+) 0 R',
      ).allMatches(RegExp(r'/Font\s*<<(.*?)>>').firstMatch(body)!.group(1)!))
        m.group(1)!: m.group(2)!,
    };
    final content = objects[ref(body, 'Contents')]!;
    final words = <String>[];
    String? font;
    for (final m in RegExp(
      r'/(F\d+)\s+[\d.]+\s+Tf|\[([^\]]*)\]\s*TJ|<([0-9A-Fa-f]*)>\s*Tj',
    ).allMatches(content)) {
      if (m.group(1) != null) {
        font = m.group(1);
        continue;
      }
      final hex = (m.group(2) ?? '<${m.group(3)}>');
      final glyphs = RegExp(r'<([0-9A-Fa-f]*)>')
          .allMatches(hex)
          .map((g) => g.group(1)!)
          .join();
      final map = cmapOf(fonts[font]!);
      words.add(
        [
          for (var i = 0; i < glyphs.length; i += 4)
            map[glyphs.substring(i, i + 4).toUpperCase()] ?? '?',
        ].join(),
      );
    }
    pages.add(words.join(' '));
  }
  return pages;
}

/// Whether the raw bytes match [pattern] (kept out of failure messages,
/// which would print the whole file).
bool _has(Uint8List bytes, String pattern) =>
    RegExp(pattern).hasMatch(_raw(bytes));

/// The width and height of every page's MediaBox, in points.
List<(double, double)> _mediaBoxes(Uint8List bytes) => [
  for (final m in RegExp(
    r'/MediaBox\s*\[\s*0\s+0\s+([\d.]+)\s+([\d.]+)\s*\]',
  ).allMatches(_raw(bytes)))
    (double.parse(m.group(1)!), double.parse(m.group(2)!)),
];

Uint8List _png() => img.encodePng(
  img.Image(width: 300, height: 200)..clear(img.ColorRgb8(0x33, 0x66, 0x99)),
);

ColorItem _item(String code) =>
    supracolorSystem.items.firstWhere((i) => i.code == code);

SwatchEntry _entry(String code, {String? original}) {
  final i = _item(code);
  return SwatchEntry(
    code: i.code,
    name: i.name,
    hex: i.hex,
    originalHex: original,
  );
}

Swatch _swatch(List<SwatchEntry> entries, {String? systemId}) => Swatch(
  id: 1,
  name: 'S',
  createdAt: DateTime(2026, 11, 30),
  updatedAt: DateTime(2026, 11, 30),
  systemId: systemId ?? supracolorSystem.id,
  source: SwatchSource.photo,
  entries: entries,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('renderSwatchPdf', () {
    test('A4 with a photo: %PDF, one A4 page, no EXIF, metadata', () async {
      final r = await _render(_spec(photo: _png()));
      expect(_raw(r.bytes.sublist(0, 4)), '%PDF');
      expect(r.pageCount, 1);
      final boxes = _mediaBoxes(r.bytes);
      expect(boxes, hasLength(1));
      expect(boxes.single.$1, closeTo(595.28, 0.01));
      expect(boxes.single.$2, closeTo(841.89, 0.01));
      expect(_has(r.bytes, 'Exif'), isFalse);
      expect(_has(r.bytes, r'/Subtype\s*/Image'), isTrue);
      expect(_has(r.bytes, r'/Creator\s*\(Pigmento\)'), isTrue);
      expect(_has(r.bytes, r'/Title\s*\(Town roofs\)'), isTrue);
      expect(_has(r.bytes, '/Author'), isFalse);
      expect(_has(r.bytes, '/ModDate'), isFalse);
    });

    test('compressed output also starts with %PDF and has no Exif', () async {
      final r = await _render(_spec(photo: _png()), compress: true);
      expect(_raw(r.bytes.sublist(0, 4)), '%PDF');
      expect(_has(r.bytes, 'Exif'), isFalse);
      expect(r.pageCount, 1);
    });

    test('A5: every page is A5', () async {
      final r = await _render(_spec(size: PdfPageSize.a5));
      expect(r.pageCount, 1);
      final box = _mediaBoxes(r.bytes).single;
      expect(box.$1, closeTo(419.53, 0.01));
      expect(box.$2, closeTo(595.28, 0.01));
    });

    test('no photo: no image in the file, no crash', () async {
      final r = await _render(_spec());
      expect(r.pageCount, 1);
      expect(_has(r.bytes, r'/Subtype\s*/Image'), isFalse);
    });

    test('40 entries on A5 flow onto more pages, each A5', () async {
      final r = await _render(_spec(size: PdfPageSize.a5, entries: 40));
      expect(r.pageCount, greaterThanOrEqualTo(2));
      expect(_mediaBoxes(r.bytes), hasLength(r.pageCount));
      final a4 = await _render(_spec(entries: 40));
      expect(a4.pageCount, lessThan(r.pageCount));
    });

    test(
      'shopping items with "→" details and empty lists both render',
      () async {
        final r = await _render(
          _spec(
            notOwned: const [
              PdfShoppingItem(code: '049', name: "Payne's grey"),
            ],
            better: const [
              PdfShoppingItem(
                code: '070',
                name: 'Scarlet',
                detail: 'ΔE 8.2 → 1.4',
              ),
              PdfShoppingItem(
                code: '071',
                name: 'Rouge écarlate',
                detail: 'No match → ΔE 3.0',
              ),
            ],
          ),
        );
        expect(r.pageCount, 1);
      },
    );

    test('content: title, table, footer, empty shopping lists', () async {
      final r = await _render(_spec());
      final text = _pageTexts(r.bytes).single;
      expect(text, contains('Town roofs Colour Code Name HEX L*'));
      expect(text, isNot(contains('Colou r')));
      expect(text, contains("001 Payne's grey"));
      expect(text, contains('002 Rouge écarlate'));
      expect(text, contains('Shopping list'));
      expect(
        text,
        contains('Not owned Nothing to buy Would match better Nothing to buy'),
      );
      expect(
        text,
        contains("Caran d'Ache Supracolor Soft, colours approximate"),
      );
    });

    test('content: shopping items show their codes, names and ΔE', () async {
      final r = await _render(
        _spec(
          notOwned: const [PdfShoppingItem(code: '049', name: "Payne's grey")],
          better: const [
            PdfShoppingItem(
              code: '070',
              name: 'Scarlet',
              detail: 'ΔE 8.2 → 1.4',
            ),
          ],
        ),
      );
      final text = _pageTexts(r.bytes).single;
      expect(
        text,
        contains(
          "Not owned 049 Payne's grey Would match better 070 Scarlet ΔE 8.2 1.4",
        ),
      );
      expect(text, isNot(contains(pdfNothingToBuy)));
    });

    test('40 entries on A5: the footer is on every page', () async {
      final r = await _render(_spec(size: PdfPageSize.a5, entries: 40));
      final pages = _pageTexts(r.bytes);
      expect(pages, hasLength(r.pageCount));
      expect(pages.length, greaterThanOrEqualTo(2));
      for (final p in pages) {
        expect(
          p,
          contains("Caran d'Ache Supracolor Soft, colours approximate"),
        );
      }
      final all = pages.join(' ');
      expect(all, contains('040 '));
      expect(all, contains('Would match better Nothing to buy'));
    });

    test('the bundled fonts load from the asset bundle', () async {
      final fonts = await SwatchPdfFonts.load();
      final r = await renderSwatchPdf(_spec(), fonts: fonts);
      expect(_raw(r.bytes.sublist(0, 4)), '%PDF');
    });

    test('the bundled font covers accented and Greek names', () {
      for (final asset in [pdfRegularFontAsset, pdfBoldFontAsset]) {
        final font = TtfParser(
          ByteData.sublistView(File(asset).readAsBytesSync()),
        );
        for (final c in "Payne's grey Rouge écarlate ΔE äöüßøåç".runes) {
          expect(
            font.charToGlyphIndexMap.containsKey(c),
            isTrue,
            reason: '$asset: ${String.fromCharCode(c)}',
          );
        }
      }
    });
  });

  group('pdfShoppingSections', () {
    final palette = [_item('001'), _item('009')];
    final catalogue = supracolorSystem.items;

    test(
      'lists unowned entries once and unowned pencils that match better',
      () {
        final s = pdfShoppingSections(
          swatch: _swatch([
            _entry('001', original: '#FAFAFA'),
            _entry('070', original: '#DB1F26'),
            _entry('070'),
          ]),
          active: supracolorSystem,
          palette: palette,
          catalogue: catalogue,
        );
        expect(s.notOwned.map((i) => i.code), ['070']);
        expect(s.notOwned.single.name, _item('070').name);
        expect(s.betterMatches, isNotEmpty);
        for (final m in s.betterMatches) {
          expect(palette.map((p) => p.code), isNot(contains(m.code)));
          expect(m.detail, startsWith('ΔE '));
          expect(m.detail, contains(' → '));
        }
      },
    );

    test('everything owned and matched: both lists empty', () {
      final s = pdfShoppingSections(
        swatch: _swatch([_entry('001')]),
        active: supracolorSystem,
        palette: palette,
        catalogue: catalogue,
      );
      expect(s.notOwned, isEmpty);
      expect(s.betterMatches, isEmpty);
    });

    test('swatch of another system: both lists empty', () {
      final s = pdfShoppingSections(
        swatch: _swatch([
          _entry('070', original: '#DB1F26'),
        ], systemId: 'other'),
        active: supracolorSystem,
        palette: palette,
        catalogue: catalogue,
      );
      expect(s.notOwned, isEmpty);
      expect(s.betterMatches, isEmpty);
    });

    test('no active system: both lists empty', () {
      final s = pdfShoppingSections(
        swatch: _swatch([_entry('070', original: '#DB1F26')]),
        active: null,
        palette: const [],
        catalogue: const [],
      );
      expect(s.notOwned, isEmpty);
      expect(s.betterMatches, isEmpty);
    });
  });

  test('pdfSummary', () {
    expect(pdfSummary(PdfPageSize.a4, 1), 'A4 PDF, 1 page');
    expect(pdfSummary(PdfPageSize.a5, 3), 'A5 PDF, 3 pages');
  });
}
