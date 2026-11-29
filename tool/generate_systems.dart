// Generates the bundled colour-system assets from their sources.
//
// Usage: dart run tool/generate_systems.dart
//
// Reads docs/supracolor.json (120 `{code, name, hex, boxes[]}` entries in
// pen-number order) and writes assets/systems/cda_supracolor_soft.json with
// system metadata and one ColorSet per box size. The output is deterministic,
// so re-running it on an unchanged source leaves the asset unchanged.
import 'dart:convert';
import 'dart:io';

import 'package:pigmento/core/model/color_system.dart';
import 'package:pigmento/core/model/color_system_validation.dart';

const supracolorSourcePath = 'docs/supracolor.json';
const supracolorAssetPath = 'assets/systems/cda_supracolor_soft.json';

void main() {
  final source = File(supracolorSourcePath).readAsStringSync();
  final output = encodeSystem(buildSupracolorSystem(jsonDecode(source)));
  File(supracolorAssetPath).writeAsStringSync(output);
  stdout.writeln('Wrote $supracolorAssetPath');
}

/// Builds the asset JSON for Caran d'Ache Supracolor Soft from the decoded
/// source list. Throws [FormatException] on a duplicate source code, if any
/// box's derived member count differs from its size, or if the result fails
/// [validateColorSystem].
Map<String, Object?> buildSupracolorSystem(Object? source) {
  final entries = (source as List).cast<Map<String, dynamic>>();

  final items = <Map<String, Object?>>[];
  final codesBySize = <int, List<String>>{};
  final seenCodes = <String>{};
  for (final entry in entries) {
    final code = entry['code'] as String;
    if (!seenCodes.add(code)) {
      throw FormatException('Duplicate code $code in $supracolorSourcePath');
    }
    items.add({
      'code': code,
      'name': entry['name'] as String,
      'hex': entry['hex'] as String,
      'tags': <String>[],
    });
    for (final size in (entry['boxes'] as List).cast<int>().toSet()) {
      codesBySize.putIfAbsent(size, () => []).add(code);
    }
  }

  final sizes = codesBySize.keys.toList()..sort();
  final sets = <Map<String, Object?>>[];
  for (final size in sizes) {
    final codes = codesBySize[size]!;
    if (codes.length != size) {
      throw FormatException(
        'Box of $size has ${codes.length} members in $supracolorSourcePath',
      );
    }
    sets.add({
      'id': 'box-$size',
      'label': 'Box of $size',
      'size': size,
      'codes': codes,
    });
  }

  final system = <String, Object?>{
    'id': 'cda-supracolor-soft',
    'brand': "Caran d'Ache",
    'name': 'Supracolor Soft',
    'medium': 'watercolour pencil',
    'version': '2008-chart',
    'attribution':
        "Colour names, pen numbers and box contents from the Caran d'Ache "
        'Supracolor Soft colour chart (2008). Hex values are approximations '
        'of the printed chart.',
    'items': items,
    'sets': sets,
  };
  validateColorSystem(ColorSystem.fromJson(system));
  return system;
}

/// Encodes a system map as stable, human-diffable JSON with a trailing newline.
String encodeSystem(Map<String, Object?> system) =>
    '${const JsonEncoder.withIndent('  ').convert(system)}\n';
