import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/color/cielab.dart';
import '../../core/export/pdf_page_size.dart';
import '../../core/export/swatch_csv.dart' show oneDecimal;
import '../../core/model/swatch.dart';

/// The bundled font the PDF sheet embeds (Noto Sans, OFL).
const String pdfRegularFontAsset = 'assets/fonts/NotoSans-Regular.ttf';
const String pdfBoldFontAsset = 'assets/fonts/NotoSans-Bold.ttf';
const String pdfMonoFontAsset = 'assets/fonts/NotoSansMono-Regular.ttf';

/// The brand wordmark in the footer.
const String pdfWordmark = 'Pigmento';

/// The creator written into the PDF metadata.
const String pdfCreator = 'Pigmento';

/// Margin on every side of a PDF page.
const double pdfMargin = 15 * PdfPageFormat.mm;

const String pdfShoppingTitle = 'Shopping list';
const String pdfNotOwnedTitle = 'Not owned';
const String pdfBetterMatchTitle = 'Would match better';
const String pdfNothingToBuy = 'Nothing to buy';

/// The portrait page of [size] with [pdfMargin] margins.
PdfPageFormat pdfPageFormat(PdfPageSize size) {
  final base = switch (size) {
    PdfPageSize.a4 => PdfPageFormat.a4,
    PdfPageSize.a5 => PdfPageFormat.a5,
  };
  return PdfPageFormat(base.width, base.height, marginAll: pdfMargin);
}

/// One pencil in a shopping list section.
class PdfShoppingItem {
  const PdfShoppingItem({required this.code, required this.name, this.detail});

  final String code;
  final String name;

  /// E.g. "ΔE 8.2 → 1.4"; null for none.
  final String? detail;
}

/// What the PDF sheet shows.
class SwatchPdfSpec {
  const SwatchPdfSpec({
    required this.pageSize,
    required this.title,
    required this.entries,
    required this.footer,
    this.photoPng,
    this.notOwned = const [],
    this.betterMatches = const [],
  });

  final PdfPageSize pageSize;

  /// The swatch name, shown on top and stored as the PDF title.
  final String title;
  final List<SwatchEntry> entries;

  /// `<brand> <system name>, colours approximate`, on every page.
  final String footer;

  /// The swatch photo as PNG (decoded and re-encoded, so without EXIF), or
  /// null for none.
  final Uint8List? photoPng;
  final List<PdfShoppingItem> notOwned;
  final List<PdfShoppingItem> betterMatches;
}

/// The bytes of a built sheet and how many pages it has.
typedef SwatchPdfResult = ({Uint8List bytes, int pageCount});

/// The embedded fonts.
class SwatchPdfFonts {
  const SwatchPdfFonts(this.regular, this.bold, [this.mono]);

  final pw.Font regular;
  final pw.Font bold;

  /// Noto Sans Mono, for pen numbers, hex and L*; [regular] when absent.
  final pw.Font? mono;

  /// Loads the bundled fonts from [bundle] (the root bundle by default).
  static Future<SwatchPdfFonts> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    return SwatchPdfFonts(
      pw.Font.ttf(await b.load(pdfRegularFontAsset)),
      pw.Font.ttf(await b.load(pdfBoldFontAsset)),
      pw.Font.ttf(await b.load(pdfMonoFontAsset)),
    );
  }
}

/// Builds the printable sheet for [spec].
Future<Uint8List> buildSwatchPdf(
  SwatchPdfSpec spec, {
  SwatchPdfFonts? fonts,
}) async => (await renderSwatchPdf(spec, fonts: fonts)).bytes;

/// Builds the printable sheet for [spec] and counts its pages. [compress]
/// is off only for tests that read the raw objects.
Future<SwatchPdfResult> renderSwatchPdf(
  SwatchPdfSpec spec, {
  SwatchPdfFonts? fonts,
  bool compress = true,
}) async {
  final f = fonts ?? await SwatchPdfFonts.load();
  final doc = pw.Document(
    compress: compress,
    title: spec.title,
    creator: pdfCreator,
    theme: pw.ThemeData.withFont(base: f.regular, bold: f.bold),
  );
  final format = pdfPageFormat(spec.pageSize);
  final photo = spec.photoPng;

  doc.addPage(
    pw.MultiPage(
      pageFormat: format,
      maxPages: 1000,
      footer: (_) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 6 * PdfPageFormat.mm),
        padding: const pw.EdgeInsets.only(top: 2 * PdfPageFormat.mm),
        decoration: const pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: _rule, width: 0.5)),
        ),
        child: pw.Row(
          children: [
            pw.Text(
              pdfWordmark,
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: _ink,
              ),
            ),
            pw.Spacer(),
            pw.Text(
              spec.footer,
              style: const pw.TextStyle(fontSize: 8, color: _grey),
            ),
          ],
        ),
      ),
      build: (_) => [
        pw.Text(
          spec.title,
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4 * PdfPageFormat.mm),
        if (photo != null) ...[
          pw.Container(
            alignment: pw.Alignment.centerLeft,
            height: format.availableHeight * 0.35,
            child: pw.Image(pw.MemoryImage(photo), fit: pw.BoxFit.contain),
          ),
          pw.SizedBox(height: 4 * PdfPageFormat.mm),
        ],
        _table(spec.entries, f.mono ?? f.regular),
        pw.SizedBox(height: 6 * PdfPageFormat.mm),
        pw.Text(
          pdfShoppingTitle,
          style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
        ),
        ..._shoppingList(pdfNotOwnedTitle, spec.notOwned),
        ..._shoppingList(pdfBetterMatchTitle, spec.betterMatches),
      ],
    ),
  );

  final bytes = await doc.save();
  return (bytes: bytes, pageCount: doc.document.pdfPageList.pages.length);
}

// The paper inks (on-paper, on-paper-variant), the same in every theme.
const PdfColor _ink = PdfColor.fromInt(0xFF16181B);
const PdfColor _grey = PdfColor.fromInt(0xFF50555C);
const PdfColor _rule = PdfColor.fromInt(0xFFCCCCCC);
const pw.TextStyle _cell = pw.TextStyle(fontSize: 9);

pw.Widget _table(List<SwatchEntry> entries, pw.Font mono) {
  pw.Widget pad(pw.Widget child) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2),
    child: child,
  );
  pw.Widget head(String text) => pad(
    pw.Text(
      text,
      style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
    ),
  );
  pw.Widget cell(String text) => pad(pw.Text(text, style: _cell));
  pw.Widget data(String text) =>
      pad(pw.Text(text, style: _cell.copyWith(font: mono)));

  return pw.Table(
    border: const pw.TableBorder(
      horizontalInside: pw.BorderSide(color: _rule, width: 0.5),
    ),
    defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
    columnWidths: const {
      0: pw.FixedColumnWidth(15 * PdfPageFormat.mm),
      1: pw.FixedColumnWidth(14 * PdfPageFormat.mm),
      2: pw.FlexColumnWidth(),
      3: pw.FixedColumnWidth(18 * PdfPageFormat.mm),
      4: pw.FixedColumnWidth(11 * PdfPageFormat.mm),
    },
    children: [
      pw.TableRow(
        repeat: true,
        children: [
          head('Colour'),
          head('Code'),
          head('Name'),
          head('HEX'),
          head('L*'),
        ],
      ),
      for (final e in entries)
        pw.TableRow(
          children: [
            pad(
              pw.Container(
                height: 7 * PdfPageFormat.mm,
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex(e.hex),
                  border: pw.Border.all(color: _rule, width: 0.5),
                ),
              ),
            ),
            data(e.code),
            cell(e.name),
            data(e.hex.toUpperCase()),
            data(oneDecimal(Lab.fromHex(e.hex).l)),
          ],
        ),
    ],
  );
}

List<pw.Widget> _shoppingList(String title, List<PdfShoppingItem> items) => [
  pw.SizedBox(height: 3 * PdfPageFormat.mm),
  pw.Text(
    title,
    style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
  ),
  pw.SizedBox(height: 1 * PdfPageFormat.mm),
  if (items.isEmpty)
    pw.Text(pdfNothingToBuy, style: _cell)
  else
    for (final i in items)
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 1),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.SizedBox(
              width: 14 * PdfPageFormat.mm,
              child: pw.Text(i.code, style: _cell),
            ),
            pw.Expanded(child: pw.Text(i.name, style: _cell)),
            if (i.detail case final detail?) _withArrows(detail),
          ],
        ),
      ),
];

/// [text] with each "→" drawn as a line, since the bundled font has no
/// arrow glyph.
pw.Widget _withArrows(String text) {
  final parts = text.split('→');
  return pw.Row(
    mainAxisSize: pw.MainAxisSize.min,
    children: [
      for (final (i, part) in parts.indexed) ...[
        if (i > 0) _arrow(),
        if (part.isNotEmpty) pw.Text(part, style: _cell),
      ],
    ],
  );
}

pw.Widget _arrow() => pw.SizedBox(
  width: 9,
  height: 6,
  child: pw.CustomPaint(
    painter: (canvas, size) {
      // PDF y runs up; the shaft sits mid-height.
      final y = size.y / 2;
      canvas
        ..setStrokeColor(PdfColors.black)
        ..setLineWidth(0.6)
        ..moveTo(1, y)
        ..lineTo(size.x - 1, y)
        ..moveTo(size.x - 3.5, y + 2)
        ..lineTo(size.x - 1, y)
        ..lineTo(size.x - 3.5, y - 2)
        ..strokePath();
    },
  ),
);
