import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/data/systems/color_system_repository.dart';

const _supracolorPath = 'assets/systems/cda_supracolor_soft.json';
const _fixturePath = 'assets/systems/synthetic_test_system.json';

/// Serves an in-memory asset manifest and asset files.
class FakeAssetBundle extends AssetBundle {
  FakeAssetBundle(this.files);

  final Map<String, String> files;
  int loads = 0;

  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      final manifest = {
        for (final path in files.keys)
          path: [
            {'asset': path},
          ],
      };
      return const StandardMessageCodec().encodeMessage(manifest)!;
    }
    final content = files[key];
    if (content == null) throw StateError('Asset not found: $key');
    loads++;
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(content)));
  }

  @override
  void evict(String key) {}
}

/// Fails the first system-file load, then behaves normally.
class FlakyAssetBundle extends FakeAssetBundle {
  FlakyAssetBundle(super.files);

  bool _failed = false;

  @override
  Future<ByteData> load(String key) {
    if (key != 'AssetManifest.bin' && !_failed) {
      _failed = true;
      throw StateError('transient failure');
    }
    return super.load(key);
  }
}

String _read(String path) => File(path).readAsStringSync();

Map<String, dynamic> _fixture() =>
    jsonDecode(_read('test/fixtures/systems/synthetic_test_system.json'))
        as Map<String, dynamic>;

ColorSystemRepository _repoWith(Map<String, dynamic> fixture) =>
    ColorSystemRepository(FakeAssetBundle({_fixturePath: jsonEncode(fixture)}));

Matcher _formatError(List<String> parts) => throwsA(
  isA<FormatException>().having(
    (e) => e.message,
    'message',
    allOf([for (final p in parts) contains(p)]),
  ),
);

void main() {
  late FakeAssetBundle bundle;
  late ColorSystemRepository repo;

  setUp(() {
    bundle = FakeAssetBundle({
      _supracolorPath: _read(_supracolorPath),
      _fixturePath: _read('test/fixtures/systems/synthetic_test_system.json'),
      'assets/systems/README.txt': 'not a system',
      'assets/other/ignored.json': '{}',
    });
    repo = ColorSystemRepository(bundle);
  });

  test('listSystems discovers every system file from the manifest', () async {
    final summaries = await repo.listSystems();
    expect(
      [for (final s in summaries) (s.id, s.brand, s.name)],
      unorderedEquals([
        ('cda-supracolor-soft', "Caran d'Ache", 'Supracolor Soft'),
        ('synthetic-test', 'Testworks', 'Synthetic Test Range'),
      ]),
    );
  });

  test('loads the bundled system with 120 items and its boxes', () async {
    final system = await repo.loadSystem('cda-supracolor-soft');
    expect(system.items, hasLength(120));
    expect([for (final s in system.sets) s.size], [12, 18, 30, 40, 80, 120]);
    for (final set in system.sets) {
      expect(set.codes, hasLength(set.size));
    }
  });

  test('loads the fixture system through the same path', () async {
    final system = await repo.loadSystem('synthetic-test');
    expect(system.items, hasLength(15));
    expect(system.items.first.code, 'S-01');
    expect([for (final s in system.sets) s.size], [6, 15]);
    expect(system.items[4].lightfastness, 'LFI');
    expect(system.items.first.tags, isEmpty);
  });

  test('caches loaded systems', () async {
    await repo.loadSystem('synthetic-test');
    final loadsAfterFirst = bundle.loads;
    await repo.loadSystem('cda-supracolor-soft');
    await repo.listSystems();
    expect(bundle.loads, loadsAfterFirst);
  });

  test('unknown system id throws a not-found error', () async {
    await expectLater(
      repo.loadSystem('nope'),
      throwsA(isA<ColorSystemNotFoundError>()),
    );
    await expectLater(repo.loadSystem('nope'), throwsArgumentError);
  });

  test('a failed load is not cached, so a retry succeeds', () async {
    final repo = ColorSystemRepository(
      FlakyAssetBundle({
        _fixturePath: _read('test/fixtures/systems/synthetic_test_system.json'),
      }),
    );
    await expectLater(repo.loadSystem('synthetic-test'), throwsStateError);
    final system = await repo.loadSystem('synthetic-test');
    expect(system.id, 'synthetic-test');
  });

  group('invalid assets fail with the system id and problem', () {
    test('duplicate code', () {
      final f = _fixture();
      (f['items'] as List)[1]['code'] = 'S-01';
      expect(
        _repoWith(f).loadSystem('synthetic-test'),
        _formatError(['synthetic-test', 'duplicate code S-01']),
      );
    });

    test('bad hex', () {
      final f = _fixture();
      (f['items'] as List)[2]['hex'] = '#12345G';
      expect(
        _repoWith(f).loadSystem('synthetic-test'),
        _formatError(['synthetic-test', 'S-03', 'invalid hex']),
      );
    });

    test('size does not match codes', () {
      final f = _fixture();
      (f['sets'] as List)[0]['size'] = 7;
      expect(
        _repoWith(f).loadSystem('synthetic-test'),
        _formatError(['synthetic-test', 'tin-6', 'size 7']),
      );
    });

    test('set references an unknown code', () {
      final f = _fixture();
      ((f['sets'] as List)[0]['codes'] as List)[0] = 'S-99';
      expect(
        _repoWith(f).loadSystem('synthetic-test'),
        _formatError(['synthetic-test', 'unknown code S-99']),
      );
    });

    test('duplicate set id', () {
      final f = _fixture();
      (f['sets'] as List)[1]['id'] = 'tin-6';
      expect(
        _repoWith(f).listSystems(),
        _formatError(['synthetic-test', 'duplicate set id tin-6']),
      );
    });

    test('duplicate code within one set', () {
      final f = _fixture();
      final codes = (f['sets'] as List)[0]['codes'] as List;
      codes[1] = codes[0];
      expect(
        _repoWith(f).listSystems(),
        _formatError(['synthetic-test', 'tin-6', 'duplicate code S-01']),
      );
    });

    test('empty system id', () {
      final f = _fixture()..['id'] = '';
      expect(_repoWith(f).listSystems(), _formatError(['empty id']));
    });

    test('empty items list', () {
      final f = _fixture()..['items'] = [];
      expect(
        _repoWith(f).listSystems(),
        _formatError(['synthetic-test', 'no items']),
      );
    });

    test('empty item code', () {
      final f = _fixture();
      (f['items'] as List)[0]['code'] = '';
      expect(
        _repoWith(f).listSystems(),
        _formatError(['synthetic-test', 'empty code']),
      );
    });

    test('malformed JSON names the file', () {
      final repo = ColorSystemRepository(
        FakeAssetBundle({_fixturePath: '{"id": "broken"'}),
      );
      expect(repo.listSystems(), _formatError([_fixturePath]));
    });

    test('missing required field names the file', () {
      final f = _fixture()..remove('brand');
      expect(_repoWith(f).listSystems(), _formatError([_fixturePath]));
    });

    test('duplicate system id across files', () {
      final repo = ColorSystemRepository(
        FakeAssetBundle({
          _fixturePath: jsonEncode(_fixture()),
          'assets/systems/copy.json': jsonEncode(_fixture()),
        }),
      );
      expect(
        repo.listSystems(),
        _formatError(['synthetic-test', 'duplicate system id']),
      );
    });
  });

  testWidgets('the real asset bundle registers the bundled system', (
    tester,
  ) async {
    final summaries = await tester.runAsync(
      () => ColorSystemRepository(rootBundle).listSystems(),
    );
    expect([for (final s in summaries!) s.id], contains('cda-supracolor-soft'));
  });
}
