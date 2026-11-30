/// A label a chip on an exported card or strip can show.
enum ExportLabel { number, name, hex, rgb, lightness }

/// The labels shown before the user changes them: the pen number only.
const Set<ExportLabel> defaultExportLabels = {ExportLabel.number};

/// [labels] as stored: their names in [ExportLabel] order, comma separated.
/// No labels is the empty string.
String encodeExportLabels(Set<ExportLabel> labels) => [
  for (final l in ExportLabel.values)
    if (labels.contains(l)) l.name,
].join(',');

/// The labels in [stored]; unknown names are skipped.
Set<ExportLabel> decodeExportLabels(String stored) {
  final names = stored.split(',').map((s) => s.trim()).toSet();
  return {
    for (final l in ExportLabel.values)
      if (names.contains(l.name)) l,
  };
}
