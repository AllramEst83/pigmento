import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/model/color_system_validation.dart';

import '../../../tool/generate_systems.dart';

void main() {
  test('committed asset equals fresh generator output', () {
    final source = jsonDecode(File(supracolorSourcePath).readAsStringSync());
    final fresh = encodeSystem(buildSupracolorSystem(source));
    expect(File(supracolorAssetPath).readAsStringSync(), fresh);
  });

  test('asset is valid with 120 items and the expected boxes', () {
    final system = parseColorSystem(
      File(supracolorAssetPath).readAsStringSync(),
      source: supracolorAssetPath,
    );
    final source = (jsonDecode(
      File(supracolorSourcePath).readAsStringSync(),
    ) as List).cast<Map<String, dynamic>>();

    expect(system.id, 'cda-supracolor-soft');
    expect(system.items, hasLength(120));
    expect(
      [for (final i in system.items) i.code],
      [for (final e in source) e['code']],
    );
    expect([for (final s in system.sets) s.size], [12, 18, 30, 40, 80, 120]);
    for (final set in system.sets) {
      expect(set.codes, hasLength(set.size));
      expect(set.id, 'box-${set.size}');
      expect(set.label, 'Box of ${set.size}');
    }
  });

  test('generator fails when a box count does not match its size', () {
    final source = (jsonDecode(
      File(supracolorSourcePath).readAsStringSync(),
    ) as List).cast<Map<String, dynamic>>();
    final broken = [
      for (final (i, e) in source.indexed)
        if (i == 0)
          {...e, 'boxes': (e['boxes'] as List).where((b) => b != 12).toList()}
        else
          e,
    ];
    expect(() => buildSupracolorSystem(broken), throwsFormatException);
  });

  test('generator rejects a source with a duplicate code', () {
    final source = (jsonDecode(
      File(supracolorSourcePath).readAsStringSync(),
    ) as List).cast<Map<String, dynamic>>();
    final broken = [
      ...source,
      {...source.first, 'boxes': <int>[]},
    ];
    expect(() => buildSupracolorSystem(broken), throwsFormatException);
  });
}
