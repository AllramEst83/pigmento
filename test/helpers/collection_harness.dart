import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show SizedBox, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/data/systems/color_system_repository.dart';

const supracolorId = 'cda-supracolor-soft';
const syntheticId = 'synthetic-test';

/// Serves an in-memory asset manifest and asset files.
class MemoryAssetBundle extends AssetBundle {
  MemoryAssetBundle(this.files);

  final Map<String, String> files;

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
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(content)));
  }

  @override
  void evict(String key) {}
}

/// A system repository over the real Supracolor asset and, optionally, the
/// synthetic fixture system.
ColorSystemRepository testSystems({
  bool supracolor = true,
  bool synthetic = true,
}) {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return ColorSystemRepository(
    MemoryAssetBundle({
      if (supracolor)
        'assets/systems/cda_supracolor_soft.json': File(
          'assets/systems/cda_supracolor_soft.json',
        ).readAsStringSync(),
      if (synthetic)
        'assets/systems/synthetic_test_system.json': File(
          'test/fixtures/systems/synthetic_test_system.json',
        ).readAsStringSync(),
    }),
  );
}

AppDatabase memoryDatabase() => AppDatabase(NativeDatabase.memory());

/// Provider overrides wiring [db] and [systems] into the app.
List<Override> collectionOverrides(
  AppDatabase db,
  ColorSystemRepository systems,
) => [
  appDatabaseProvider.overrideWithValue(db),
  colorSystemRepositoryProvider.overrideWithValue(systems),
];

/// Sets a test view of [width] × [height] logical pixels, reset on teardown.
void setTestView(WidgetTester tester, double width, {double height = 3200}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.reset);
}

/// Unmounts the widget tree (disposing providers and drift streams) and
/// closes [db], so no stream timers outlive the test.
Future<void> tearDownApp(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 10));
  await db.close();
}
