import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/model/active_palette.dart';
import 'package:pigmento/core/model/color_system.dart';
import 'package:pigmento/core/model/user_collection.dart';

void main() {
  late ColorSystem system;
  late ColorSet tin6;

  setUpAll(() {
    final json = File('test/fixtures/systems/synthetic_test_system.json')
        .readAsStringSync();
    system = ColorSystem.fromJson(jsonDecode(json) as Map<String, dynamic>);
    tin6 = system.sets.firstWhere((s) => s.id == 'tin-6');
  });

  List<String> codesOf(List<ColorItem> items) => [
    for (final i in items) i.code,
  ];

  UserCollection collection({
    String? baseSetId = 'tin-6',
    List<String> added = const [],
    List<String> removed = const [],
  }) => UserCollection(
    systemId: system.id,
    baseSetId: baseSetId,
    added: added,
    removed: removed,
  );

  List<String> systemOrder(Iterable<String> codes) {
    final wanted = codes.toSet();
    return [
      for (final i in system.items)
        if (wanted.contains(i.code)) i.code,
    ];
  }

  test('set only gives the set in system order', () {
    final palette = activePalette(system, collection(), const []);
    expect(codesOf(palette), systemOrder(tin6.codes));
  });

  test('set + added - removed, in system order', () {
    const x = 'S-02'; // not in the set
    final y = tin6.codes[2]; // in the set
    final palette = activePalette(
      system,
      collection(added: [x], removed: [y]),
      const [],
    );
    final codes = codesOf(palette);

    expect(codes, hasLength(tin6.size - 1 + 1));
    expect(codes, contains(x));
    expect(codes, isNot(contains(y)));
    expect(codes, systemOrder({...tin6.codes, x}.difference({y})));
  });

  test('added already in set and removed not owned are harmless', () {
    final palette = activePalette(
      system,
      collection(
        added: [tin6.codes.first, tin6.codes.first, 'S-03', 'S-03'],
        removed: ['S-10'],
      ),
      const [],
    );
    final codes = codesOf(palette);
    expect(codes.toSet(), hasLength(codes.length));
    expect(codes, systemOrder({...tin6.codes, 'S-03'}));
  });

  test('a code both added and removed counts as removed', () {
    final palette = activePalette(
      system,
      collection(added: ['S-03'], removed: ['S-03']),
      const [],
    );
    expect(codesOf(palette), isNot(contains('S-03')));
  });

  test('no base set gives just the added singles', () {
    final palette = activePalette(
      system,
      collection(baseSetId: null, added: ['S-09', 'S-02']),
      const [],
    );
    expect(codesOf(palette), ['S-02', 'S-09']);
  });

  test('override supersedes the chart hex for that item only', () {
    final target = tin6.codes.first;
    final palette = activePalette(system, collection(), [
      ColorOverride(
        systemId: system.id,
        code: target,
        hex: '#123456',
        source: 'calibration',
      ),
    ]);
    for (final item in palette) {
      final chart = system.items.firstWhere((i) => i.code == item.code);
      if (item.code == target) {
        expect(item.hex, '#123456');
        expect(item.name, chart.name);
      } else {
        expect(item, chart);
      }
    }
  });

  test('the last matching override wins', () {
    final target = tin6.codes.first;
    ColorOverride o(String hex) => ColorOverride(
      systemId: system.id,
      code: target,
      hex: hex,
      source: 'calibration',
    );
    final palette = activePalette(system, collection(), [
      o('#111111'),
      o('#222222'),
    ]);
    expect(palette.firstWhere((i) => i.code == target).hex, '#222222');
  });

  test('overrides for other systems or unowned codes change nothing', () {
    final palette = activePalette(system, collection(), [
      ColorOverride(
        systemId: 'other-system',
        code: tin6.codes.first,
        hex: '#000000',
        source: 'calibration',
      ),
      ColorOverride(
        systemId: system.id,
        code: 'S-02',
        hex: '#000000',
        source: 'calibration',
      ),
    ]);
    expect(palette, activePalette(system, collection(), const []));
  });

  test('unknown codes in the collection or overrides are ignored', () {
    final palette = activePalette(
      system,
      collection(added: ['nope', 'S-99'], removed: ['also-nope']),
      [
        ColorOverride(
          systemId: system.id,
          code: 'nope',
          hex: '#000000',
          source: 'calibration',
        ),
      ],
    );
    expect(codesOf(palette), systemOrder(tin6.codes));
  });

  test('an unknown base set gives no set pencils', () {
    final palette = activePalette(
      system,
      collection(baseSetId: 'tin-99', added: ['S-02']),
      const [],
    );
    expect(codesOf(palette), ['S-02']);
  });

  test('a collection for another system is rejected', () {
    expect(
      () => activePalette(
        system,
        const UserCollection(systemId: 'other-system'),
        const [],
      ),
      throwsArgumentError,
    );
  });

  test('collections and overrides round-trip through JSON', () {
    final c = collection(added: ['S-02'], removed: ['S-04']);
    expect(UserCollection.fromJson(jsonDecode(jsonEncode(c))), c);
    const o = ColorOverride(
      systemId: 'x',
      code: 'S-01',
      hex: '#ABCDEF',
      source: 'calibration',
    );
    expect(ColorOverride.fromJson(jsonDecode(jsonEncode(o))), o);
    expect(ColorSystem.fromJson(jsonDecode(jsonEncode(system))), system);
  });
}
