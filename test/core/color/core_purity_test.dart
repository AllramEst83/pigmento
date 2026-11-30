import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final RegExp _anyImport = RegExp(
  r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

bool _isForbidden(String uri) =>
    uri.startsWith('package:flutter') ||
    uri.startsWith('package:material_ui') ||
    uri.startsWith('dart:ui');

bool _isGenerated(String path) =>
    path.endsWith('.g.dart') || path.endsWith('.freezed.dart');

List<File> _dartFiles(String dir) =>
    Directory(dir)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !_isGenerated(f.path))
        .toList();

Iterable<String> _imports(File f) =>
    _anyImport.allMatches(f.readAsStringSync()).map((m) => m.group(1)!);

void main() {
  test('lib/core has no Flutter or dart:ui imports', () {
    final files = _dartFiles('lib/core');
    expect(files, isNotEmpty);
    final offenders = [
      for (final f in files)
        for (final uri in _imports(f))
          if (_isForbidden(uri)) '${f.path} imports $uri',
    ];
    expect(offenders, isEmpty);
  });

  test('lib/core/color imports only dart:math and files under lib/core', () {
    final files = _dartFiles('lib/core/color');
    expect(files, isNotEmpty);
    final coreDir = Directory('lib/core').absolute.uri;
    for (final f in files) {
      for (final uri in _imports(f)) {
        if (uri == 'dart:math') continue;
        expect(
          uri.contains(':') || uri.startsWith('/'),
          isFalse,
          reason: '${f.path} imports $uri',
        );
        final resolved = f.absolute.uri.resolve(uri);
        expect(
          resolved.path.startsWith(coreDir.path),
          isTrue,
          reason: '${f.path} imports $uri, which leaves lib/core',
        );
      }
    }
  });

  test(
    'lib/core/extraction imports only dart:, package:image and lib/core',
    () {
      final files = _dartFiles('lib/core/extraction');
      expect(files, isNotEmpty);
      final coreDir = Directory('lib/core').absolute.uri;
      for (final f in files) {
        for (final uri in _imports(f)) {
          if (uri.startsWith('dart:') || uri.startsWith('package:image/')) {
            continue;
          }
          expect(uri.contains(':'), isFalse, reason: '${f.path} imports $uri');
          expect(
            f.absolute.uri.resolve(uri).path.startsWith(coreDir.path),
            isTrue,
            reason: '${f.path} imports $uri, which leaves lib/core',
          );
        }
      }
    },
  );
}
