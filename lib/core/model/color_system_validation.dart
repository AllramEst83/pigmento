import 'dart:convert';

import 'color_system.dart';

final _hexPattern = RegExp(r'^#[0-9A-Fa-f]{6}$');

/// Decodes and validates one colour-system JSON document. [source] names the
/// file in error messages when the system id cannot be read.
ColorSystem parseColorSystem(String json, {required String source}) {
  final ColorSystem system;
  try {
    system = ColorSystem.fromJson(jsonDecode(json) as Map<String, dynamic>);
  } catch (e) {
    throw FormatException('Colour system in $source is malformed: $e');
  }
  validateColorSystem(system);
  return system;
}

/// Checks that [system] is internally consistent. Throws [FormatException]
/// naming the system id and the first problem found.
void validateColorSystem(ColorSystem system) {
  Never fail(String problem) =>
      throw FormatException('Colour system ${system.id}: $problem');

  if (system.id.isEmpty) fail('empty id');
  if (system.items.isEmpty) fail('no items');

  final codes = <String>{};
  for (final item in system.items) {
    if (item.code.isEmpty) fail('item with empty code');
    if (!codes.add(item.code)) fail('duplicate code ${item.code}');
    if (!_hexPattern.hasMatch(item.hex)) {
      fail('code ${item.code} has invalid hex "${item.hex}"');
    }
  }

  final setIds = <String>{};
  for (final set in system.sets) {
    if (!setIds.add(set.id)) fail('duplicate set id ${set.id}');
    if (set.size != set.codes.length) {
      fail('set ${set.id} has size ${set.size} but ${set.codes.length} codes');
    }
    final seen = <String>{};
    for (final code in set.codes) {
      if (!codes.contains(code)) fail('set ${set.id} has unknown code $code');
      if (!seen.add(code)) fail('set ${set.id} has duplicate code $code');
    }
  }
}
