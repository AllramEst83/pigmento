/// The paper the PDF export sheet is laid out for (portrait).
enum PdfPageSize {
  a4('A4'),
  a5('A5');

  const PdfPageSize(this.label);

  final String label;
}

/// The page size before the user picks one.
const PdfPageSize defaultPdfPageSize = PdfPageSize.a4;
