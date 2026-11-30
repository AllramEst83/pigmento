import '../color/ciede2000.dart';
import '../color/cielab.dart';
import '../model/swatch.dart';

/// The CSV header row.
const List<String> swatchCsvHeader = [
  'code',
  'name',
  'hex',
  'L*',
  'photo hex',
  'delta E',
];

/// [value] with one decimal, never "-0.0".
String oneDecimal(double value) {
  final s = value.toStringAsFixed(1);
  return s == '-0.0' ? '0.0' : s;
}

/// [field] quoted per RFC 4180 when it holds a comma, quote, CR or LF.
String csvField(String field) {
  if (!field.contains(RegExp('[",\r\n]'))) return field;
  return '"${field.replaceAll('"', '""')}"';
}

/// [swatch] as CSV (RFC 4180, CRLF line ends): the header, then one row per
/// entry in swatch order. L* is the pencil's; ΔE00 is between the original
/// colour and the pencil hex, blank (like the photo hex) when the entry has
/// no original colour. Encode the result as UTF-8 without a BOM.
String exportSwatchCsv(Swatch swatch) {
  final rows = <List<String>>[swatchCsvHeader];
  for (final e in swatch.entries) {
    final lab = Lab.fromHex(e.hex);
    final original = e.originalHex;
    rows.add([
      e.code,
      e.name,
      e.hex,
      oneDecimal(lab.l),
      original ?? '',
      original == null ? '' : oneDecimal(ciede2000(Lab.fromHex(original), lab)),
    ]);
  }
  return rows.map((r) => '${r.map(csvField).join(',')}\r\n').join();
}
