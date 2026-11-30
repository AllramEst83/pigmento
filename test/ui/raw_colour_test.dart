import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Widgets read semantic tokens only: no raw `Color(0x…)` outside the theme
/// files. Pencil colours are data, parsed from hex by `colorFromHex`, the one
/// allowed literal.
const _allowed = {
  // Parses a pencil's `#RRGGBB` into a Color: data, not chrome.
  'lib/features/pencils/pencil_tile.dart':
      'Color(0xFF000000 | int.parse(hex.substring(1), radix: 16))',
};

void main() {
  test('no raw colour literals outside lib/ui/themes', () {
    final offenders = <String>[];
    final literal = RegExp(r'Color\(\s*0x[0-9A-Fa-f]+');
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final path = f.path.replaceAll(r'\', '/');
      if (path.startsWith('lib/ui/themes/') || path.endsWith('.g.dart')) {
        continue;
      }
      for (final (i, line) in f.readAsLinesSync().indexed) {
        if (!literal.hasMatch(line)) continue;
        final allowed = _allowed[path];
        if (allowed != null && line.contains(allowed)) continue;
        offenders.add('$path:${i + 1}: ${line.trim()}');
      }
    }
    expect(offenders, isEmpty, reason: 'Use a token from lib/ui/themes');
  });
}
