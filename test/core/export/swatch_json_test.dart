import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/export/swatch_json.dart';
import 'package:pigmento/core/harmony/harmony_engine.dart' show HarmonyType;
import 'package:pigmento/core/model/swatch.dart';

final _swatch = Swatch(
  id: 42,
  name: 'Sea, "cliffs" & ünïcode',
  createdAt: DateTime(2026, 11, 30, 14, 5, 7),
  updatedAt: DateTime(2026, 12, 1, 9, 0, 0, 123),
  systemId: 'cda-supracolor-soft',
  source: SwatchSource.harmony,
  harmonyType: HarmonyType.triadic,
  thumbnail: '42.jpg',
  entries: const [
    SwatchEntry(
      code: '160',
      name: 'Cobalt Blue',
      hex: '#1E5AA8',
      originalHex: '#2060B0',
      note: 'for shadows',
      candidates: [
        SwatchCandidate(
          code: '160',
          name: 'Cobalt Blue',
          hex: '#1E5AA8',
          deltaE: 0,
        ),
        SwatchCandidate(
          code: '140',
          name: 'Ultramarine',
          hex: '#2A3F9A',
          deltaE: 3.25,
        ),
        SwatchCandidate(code: '170', name: 'Blue', hex: '#3070C0', deltaE: 4.1),
      ],
    ),
    SwatchEntry(code: '001', name: 'White', hex: '#FFFFFF'),
  ],
);

Swatch _withoutLocal(Swatch s) => Swatch(
  id: 0,
  name: s.name,
  createdAt: s.createdAt,
  updatedAt: s.updatedAt,
  systemId: s.systemId,
  source: s.source,
  harmonyType: s.harmonyType,
  entries: s.entries,
);

void main() {
  test('round trip is identical apart from id and thumbnail', () {
    final parsed = parseSwatchJson(exportSwatchJson(_swatch));
    expect(parsed, _withoutLocal(_swatch));
    expect(parsed.id, 0);
    expect(parsed.thumbnail, isNull);
    expect(parsed.entries.first.candidates, _swatch.entries.first.candidates);
  });

  test('round trips every source and no harmony', () {
    for (final source in SwatchSource.values) {
      final s = Swatch(
        id: 1,
        name: 'n',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        systemId: 'x',
        source: source,
      );
      expect(parseSwatchJson(exportSwatchJson(s)), _withoutLocal(s));
    }
  });

  test('the document has the format envelope and no local fields', () {
    final doc = jsonDecode(exportSwatchJson(_swatch)) as Map<String, Object?>;
    expect(doc['format'], 'pigmento-swatch');
    expect(doc['version'], 1);
    final s = doc['swatch'] as Map<String, Object?>;
    expect(s.containsKey('id'), isFalse);
    expect(s.containsKey('thumbnail'), isFalse);
    expect(
      s.keys,
      containsAll([
        'name',
        'createdAt',
        'updatedAt',
        'systemId',
        'source',
        'harmonyType',
        'entries',
      ]),
    );
    final e = (s['entries'] as List).first as Map<String, Object?>;
    expect(
      e.keys,
      containsAll(['code', 'name', 'hex', 'originalHex', 'note', 'candidates']),
    );
    expect((e['candidates'] as List), hasLength(3));
  });

  group('rejects with FormatException', () {
    final good = jsonDecode(exportSwatchJson(_swatch)) as Map<String, Object?>;
    String mutate(void Function(Map<String, dynamic> doc) f) {
      final copy = jsonDecode(jsonEncode(good)) as Map<String, dynamic>;
      f(copy);
      return jsonEncode(copy);
    }

    final cases = <String, String>{
      'malformed JSON': '{"format":',
      'not an object': '[1, 2]',
      'other format': mutate((d) => d['format'] = 'something-else'),
      'other version': mutate((d) => d['version'] = 2),
      'missing swatch': mutate((d) => d.remove('swatch')),
      'missing name': mutate((d) => (d['swatch'] as Map).remove('name')),
      'bad date': mutate((d) => d['swatch']['createdAt'] = 'yesterday'),
      'unknown source': mutate((d) => d['swatch']['source'] = 'magic'),
      'unknown harmony': mutate((d) => d['swatch']['harmonyType'] = 'weird'),
      'entries not a list': mutate((d) => d['swatch']['entries'] = 'x'),
      'bad hex': mutate((d) => d['swatch']['entries'][0]['hex'] = 'blue'),
      'bad candidate': mutate(
        (d) => d['swatch']['entries'][0]['candidates'] = [
          {'code': 1},
        ],
      ),
    };
    for (final MapEntry(:key, :value) in cases.entries) {
      test(key, () {
        expect(() => parseSwatchJson(value), throwsFormatException);
      });
    }
  });
}
