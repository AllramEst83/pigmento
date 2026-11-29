import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pigmento/core/model/active_palette.dart';
import 'package:pigmento/core/model/user_collection.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/data/systems/color_system_repository.dart';

import '../../helpers/collection_harness.dart';

void main() {
  late AppDatabase db;
  late ColorSystemRepository systems;
  late CollectionRepository repo;

  setUp(() {
    db = memoryDatabase();
    systems = testSystems();
    repo = CollectionRepository(db, systems);
  });

  tearDown(() => db.close());

  Future<List<String>> paletteCodes([String systemId = supracolorId]) async {
    final system = await systems.loadSystem(systemId);
    final collection = await repo.collection(systemId);
    final overrides = await repo.watchOverrides(systemId).first;
    return [
      for (final i in activePalette(system, collection!, overrides)) i.code,
    ];
  }

  Future<List<CollectionChangeRow>> changes() =>
      db.select(db.collectionChanges).get();

  test('empty database has no active system or collection', () async {
    expect(await repo.activeSystemId(), isNull);
    expect(await repo.collection(supracolorId), isNull);
  });

  test('setBase creates and activates the collection', () async {
    await repo.setBase(supracolorId, 'box-80');
    expect(await repo.activeSystemId(), supracolorId);
    expect(
      await repo.collection(supracolorId),
      const UserCollection(systemId: supracolorId, baseSetId: 'box-80'),
    );
    expect(await paletteCodes(), hasLength(80));
  });

  test('setBase rejects unknown systems and sets', () async {
    await expectLater(
      repo.setBase('nope', 'box-80'),
      throwsA(isA<ColorSystemNotFoundError>()),
    );
    await expectLater(repo.setBase(supracolorId, 'box-7'), throwsArgumentError);
    expect(await repo.activeSystemId(), isNull);
  });

  test('removing an owned pencil shrinks the palette', () async {
    await repo.setBase(supracolorId, 'box-80');
    await repo.setOwned('010', false);
    final codes = await paletteCodes();
    expect(codes, hasLength(79));
    expect(codes, isNot(contains('010')));
    expect((await repo.collection(supracolorId))!.removed, ['010']);
  });

  test('adding a single grows the palette', () async {
    await repo.setBase(supracolorId, 'box-12');
    final system = await systems.loadSystem(supracolorId);
    final box = system.sets.firstWhere((s) => s.id == 'box-12').codes.toSet();
    final missing = system.items.firstWhere((i) => !box.contains(i.code)).code;

    await repo.setOwned(missing, true);
    expect(await paletteCodes(), hasLength(13));
    expect((await repo.collection(supracolorId))!.added, [missing]);
  });

  test('toggling back leaves no stored changes', () async {
    await repo.setBase(supracolorId, 'box-12');
    final system = await systems.loadSystem(supracolorId);
    final box = system.sets.firstWhere((s) => s.id == 'box-12').codes;
    final missing = system.items.firstWhere((i) => !box.contains(i.code)).code;

    await repo.setOwned(box.first, false);
    await repo.setOwned(missing, true);
    expect(await changes(), hasLength(2));

    await repo.setOwned(box.first, true);
    await repo.setOwned(missing, false);
    expect(await changes(), isEmpty);
    expect(await paletteCodes(), hasLength(12));

    // Setting the baseline state again is also a no-op.
    await repo.setOwned(box.first, true);
    await repo.setOwned(missing, false);
    expect(await changes(), isEmpty);
  });

  test('setOwned without a collection or for an unknown code throws', () async {
    await expectLater(repo.setOwned('010', true), throwsStateError);
    await repo.setBase(supracolorId, 'box-12');
    await expectLater(repo.setOwned('S-01', true), throwsArgumentError);
  });

  test('changing the box keeps changes and drops new no-ops', () async {
    await repo.setBase(supracolorId, 'box-80');
    final system = await systems.loadSystem(supracolorId);
    final box40 = system.sets.firstWhere((s) => s.id == 'box-40').codes;
    final box80 = system.sets.firstWhere((s) => s.id == 'box-80').codes;
    final in80Only = box80.firstWhere((c) => !box40.contains(c));
    final in40 = box40.first;
    final outside80 = system.items
        .map((i) => i.code)
        .firstWhere((c) => !box80.contains(c));

    await repo.setOwned(in80Only, false); // becomes a no-op in the 40 box
    await repo.setOwned(in40, false); // still a change in the 40 box
    await repo.setOwned(outside80, true); // still a change in the 40 box

    await repo.setBase(supracolorId, 'box-40');
    final c = (await repo.collection(supracolorId))!;
    expect(c.baseSetId, 'box-40');
    expect(c.removed, [in40]);
    expect(c.added, [outside80]);
    expect(await paletteCodes(), hasLength(40));
  });

  test('changing the box drops added codes that are now in the box', () async {
    await repo.setBase(supracolorId, 'box-40');
    final system = await systems.loadSystem(supracolorId);
    final box40 = system.sets.firstWhere((s) => s.id == 'box-40').codes;
    final box80 = system.sets.firstWhere((s) => s.id == 'box-80').codes;
    final in80Only = box80.firstWhere((c) => !box40.contains(c));

    await repo.setOwned(in80Only, true);
    await repo.setBase(supracolorId, 'box-80');
    expect(await changes(), isEmpty);
    expect(await paletteCodes(), hasLength(80));
  });

  test('changing the system keeps the earlier collection stored', () async {
    await repo.setBase(supracolorId, 'box-80');
    await repo.setOwned('010', false);

    await repo.setBase(syntheticId, 'tin-6');
    expect(await repo.activeSystemId(), syntheticId);
    expect(await paletteCodes(syntheticId), hasLength(6));

    final earlier = (await repo.collection(supracolorId))!;
    expect(earlier.baseSetId, 'box-80');
    expect(earlier.removed, ['010']);

    // Switching back restores it unchanged.
    await repo.setBase(supracolorId, 'box-80');
    expect(await paletteCodes(), hasLength(79));
  });

  test('state persists across database reopen', () async {
    final dir = await Directory.systemTemp.createTemp('pigmento_db');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    final first = AppDatabase(NativeDatabase(file));
    final repo1 = CollectionRepository(first, systems);
    await repo1.setBase(supracolorId, 'box-80');
    await repo1.setOwned('010', false);
    await first.close();

    final second = AppDatabase(NativeDatabase(file));
    addTearDown(second.close);
    final repo2 = CollectionRepository(second, systems);
    expect(await repo2.activeSystemId(), supracolorId);
    final c = (await repo2.collection(supracolorId))!;
    expect(c.baseSetId, 'box-80');
    expect(c.removed, ['010']);
  });

  test('watchCollection emits on every change', () async {
    await repo.setBase(supracolorId, 'box-80');
    final emitted = <UserCollection?>[];
    final sub = repo.watchCollection(supracolorId).listen(emitted.add);
    addTearDown(sub.cancel);
    await pumpEventQueue();
    await repo.setOwned('010', false);
    await pumpEventQueue();
    expect(emitted.last!.removed, ['010']);
  });

  test('overrides are read per system', () async {
    await db
        .into(db.colorOverrides)
        .insert(
          ColorOverridesCompanion.insert(
            systemId: supracolorId,
            code: '010',
            hex: '#123456',
            source: 'calibration',
          ),
        );
    expect(await repo.watchOverrides(supracolorId).first, [
      const ColorOverride(
        systemId: supracolorId,
        code: '010',
        hex: '#123456',
        source: 'calibration',
      ),
    ]);
    expect(await repo.watchOverrides(syntheticId).first, isEmpty);
  });
}
