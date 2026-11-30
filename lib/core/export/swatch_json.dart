import 'dart:convert';

import '../color/srgb.dart';
import '../harmony/harmony_engine.dart' show HarmonyType;
import '../model/swatch.dart';

/// The `format` of a swatch JSON file.
const String swatchJsonFormat = 'pigmento-swatch';

/// The `version` of the swatch JSON this app writes and reads.
const int swatchJsonVersion = 1;

/// [swatch] as a pretty-printed JSON document:
/// `{"format":"pigmento-swatch","version":1,"swatch":{…}}` with every field
/// of the swatch and its entries (candidates included) except the local id
/// and thumbnail. Dates are UTC ISO 8601.
String exportSwatchJson(Swatch swatch) =>
    const JsonEncoder.withIndent('  ').convert({
      'format': swatchJsonFormat,
      'version': swatchJsonVersion,
      'swatch': {
        'name': swatch.name,
        'createdAt': swatch.createdAt.toUtc().toIso8601String(),
        'updatedAt': swatch.updatedAt.toUtc().toIso8601String(),
        'systemId': swatch.systemId,
        'source': swatch.source.name,
        'harmonyType': swatch.harmonyType?.name,
        'entries': [
          for (final e in swatch.entries)
            {
              'code': e.code,
              'name': e.name,
              'hex': e.hex,
              'originalHex': e.originalHex,
              'note': e.note,
              'candidates': [for (final c in e.candidates) c.toJson()],
            },
        ],
      },
    });

/// The swatch in [json], as written by [exportSwatchJson]. It has id 0, no
/// thumbnail and local dates.
///
/// Throws [FormatException] when [json] is malformed, is another format or
/// version, or has a missing or invalid field.
Swatch parseSwatchJson(String json) {
  final Object? root;
  try {
    root = jsonDecode(json);
  } on FormatException catch (e) {
    throw FormatException('Not JSON: ${e.message}');
  }
  final doc = _map(root, 'document');
  if (doc['format'] != swatchJsonFormat) {
    throw FormatException('Not a $swatchJsonFormat file');
  }
  if (doc['version'] != swatchJsonVersion) {
    throw FormatException('Unsupported version ${doc['version']}');
  }
  final s = _map(doc['swatch'], 'swatch');
  final harmony = _optString(s, 'harmonyType');
  return Swatch(
    id: 0,
    name: _string(s, 'name'),
    createdAt: _date(s, 'createdAt'),
    updatedAt: _date(s, 'updatedAt'),
    systemId: _string(s, 'systemId'),
    source: _enum(SwatchSource.values, _string(s, 'source'), 'source'),
    harmonyType: harmony == null
        ? null
        : _enum(HarmonyType.values, harmony, 'harmonyType'),
    entries: [
      for (final e in _list(s['entries'], 'entries')) _entry(_map(e, 'entry')),
    ],
  );
}

SwatchEntry _entry(Map<String, Object?> e) => SwatchEntry(
  code: _string(e, 'code'),
  name: _string(e, 'name'),
  hex: _hex(_string(e, 'hex')),
  originalHex: switch (_optString(e, 'originalHex')) {
    final h? => _hex(h),
    null => null,
  },
  note: _optString(e, 'note'),
  candidates: [
    for (final c in _list(e['candidates'], 'candidates'))
      () {
        final candidate = SwatchCandidate.fromJson(c);
        _hex(candidate.hex);
        return candidate;
      }(),
  ],
);

Map<String, Object?> _map(Object? v, String what) {
  if (v is Map<String, Object?>) return v;
  throw FormatException('Expected $what to be an object');
}

List<Object?> _list(Object? v, String what) {
  if (v is List<Object?>) return v;
  throw FormatException('Expected $what to be a list');
}

String _string(Map<String, Object?> m, String key) {
  final v = m[key];
  if (v is String) return v;
  throw FormatException('Expected "$key" to be a string');
}

String? _optString(Map<String, Object?> m, String key) {
  final v = m[key];
  if (v == null || v is String) return v as String?;
  throw FormatException('Expected "$key" to be a string or null');
}

DateTime _date(Map<String, Object?> m, String key) {
  final v = _string(m, key);
  final parsed = DateTime.tryParse(v);
  if (parsed == null) throw FormatException('Bad date in "$key"', v);
  return parsed.toLocal();
}

T _enum<T extends Enum>(List<T> values, String name, String key) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  throw FormatException('Unknown "$key"', name);
}

/// [hex] when it is `#RRGGBB`; throws [FormatException] otherwise.
String _hex(String hex) {
  if (!hex.startsWith('#')) throw FormatException('Bad colour', hex);
  Srgb.fromHex(hex);
  return hex;
}
