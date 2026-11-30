import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/app/routes.dart';
import 'package:pigmento/core/extraction/extractor.dart';
import 'package:pigmento/core/extraction/normalize.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/features/extract/extract_controller.dart';
import 'package:pigmento/features/extract/extract_screen.dart';
import 'package:pigmento/features/extract/extract_store.dart';
import 'package:pigmento/features/extract/photo_loader.dart';
import 'package:pigmento/features/extract/photo_source.dart';
import 'package:pigmento/ui/theme.dart';
import 'package:pigmento/ui/themes/graphite_dark.dart';

import 'collection_harness.dart';

/// Bytes of a fixture photo in `test/fixtures/photos/`.
Uint8List fixtureBytes(String name) =>
    File('test/fixtures/photos/$name.jpg').readAsBytesSync();

/// [jpeg] with an EXIF APP1 segment holding only orientation [o], spliced in
/// after SOI (the pixels are not re-encoded).
Uint8List withOrientation(Uint8List jpeg, int o) {
  final tiff = [
    0x4D, 0x4D, 0x00, 0x2A, 0x00, 0x00, 0x00, 0x08, // big-endian, IFD at 8
    0x00, 0x01, // one entry
    0x01, 0x12, 0x00, 0x03, 0x00, 0x00, 0x00, 0x01, 0x00, o, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, // no next IFD
  ];
  final payload = [...'Exif'.codeUnits, 0, 0, ...tiff];
  final length = payload.length + 2;
  return Uint8List.fromList([
    0xFF, 0xD8, 0xFF, 0xE1, length >> 8, length & 0xFF, //
    ...payload,
    ...jpeg.sublist(2),
  ]);
}

/// Serves photos from memory. [nextPick] is the path the next pick returns
/// (null: the picker is cancelled); [nextCrop] the path the crop returns
/// (null: the crop is cancelled).
class FakePhotoSource implements PhotoSource {
  FakePhotoSource(this.files);

  final Map<String, Uint8List> files;
  String? nextPick;
  String? nextCrop;

  /// Thrown by the next crop, when set.
  Object? cropError;

  /// What [retrieveLost] returns (a photo recovered after the activity was
  /// killed).
  String? lost;
  final List<String> calls = [];

  /// Reads of these paths wait until their completer completes.
  final Map<String, Completer<void>> readGates = {};

  @override
  Future<String?> pick(PhotoOrigin origin) async {
    calls.add('pick:${origin.name}');
    if (denyNext) {
      denyNext = false;
      throw PhotoAccessDenied(origin);
    }
    return nextPick;
  }

  /// The next pick throws [PhotoAccessDenied], once.
  bool denyNext = false;

  @override
  Future<String?> crop(String path) async {
    calls.add('crop:$path');
    if (cropError case final e?) throw e;
    return nextCrop;
  }

  @override
  Future<String?> retrieveLost() async {
    calls.add('lost');
    return lost;
  }

  @override
  Future<Uint8List> read(String path) async {
    calls.add('read:$path');
    await readGates[path]?.future;
    return files[path]!;
  }
}

/// In-memory [ExtractStore].
class MemoryExtractStore implements ExtractStore {
  Uint8List? photo;
  Map<String, Object?>? settings;
  int settingsWrites = 0;

  @override
  Future<StoredExtract?> load() async {
    final p = photo, s = settings;
    if (p == null || s == null) return null;
    return StoredExtract(photo: p, settings: s);
  }

  @override
  Future<void> savePhoto(Uint8List photo) async => this.photo = photo;

  @override
  Future<void> clear() async {
    photo = null;
    settings = null;
  }

  @override
  Future<void> saveSettings(Map<String, Object?> settings) async {
    settingsWrites++;
    this.settings = settings;
  }
}

/// The overrides an extract test needs, plus the fakes it can drive.
class ExtractFakes {
  ExtractFakes({Map<String, Uint8List>? files, MemoryExtractStore? store})
    : source = FakePhotoSource(files ?? {}),
      store = store ?? MemoryExtractStore();

  final FakePhotoSource source;
  final MemoryExtractStore store;
  final PhotoLoader loader = PhotoLoader();

  /// When set, replaces the background extraction (e.g. to make it fail).
  Future<ExtractionResult> Function(NormalizedImage, ExtractionRequest)?
  extraction;

  /// More overrides (e.g. the swatch thumbnail directory).
  List<Override> extra = [];

  List<Override> overrides(AppDatabase db) => [
    ...extra,
    if (extraction case final run?)
      extractionRunnerProvider.overrideWithValue(run),
    ...collectionOverrides(db, testSystems()),
    photoSourceProvider.overrideWithValue(source),
    extractStoreProvider.overrideWithValue(store),
    photoLoaderProvider.overrideWithValue(loader),
  ];
}

/// Seeds a Supracolor collection with [setId].
Future<void> seedCollection(AppDatabase db, {String setId = 'box-80'}) =>
    CollectionRepository(db, testSystems()).setBase(supracolorId, setId);

/// Pumps the Extract tab in a router (with a stub Wheel route) at
/// [width] × [height]. The last extract is restored (with real async)
/// before the screen is built.
Future<ProviderContainer> pumpExtract(
  WidgetTester tester,
  AppDatabase db,
  ExtractFakes fakes, {
  double width = 400,
  double height = 900,
  String setId = 'box-80',
  bool preRestore = true,
}) async {
  setTestView(tester, width, height: height);
  final container = ProviderContainer(overrides: fakes.overrides(db));
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
    container.dispose();
    // Some drift streams were started with real async (in the restore).
    await tester.runAsync(db.close);
  });
  await tester.runAsync(() async {
    await seedCollection(db, setId: setId);
    // Without pre-restoring, the screen's own initState restore runs.
    if (preRestore) {
      await container.read(extractControllerProvider.notifier).restore();
    }
  });
  final router = GoRouter(
    initialLocation: AppRoutes.extract,
    routes: [
      GoRoute(
        path: AppRoutes.extract,
        builder: (_, _) => const Scaffold(body: ExtractScreen()),
      ),
      GoRoute(
        path: AppRoutes.wheel,
        builder: (_, _) => const Scaffold(body: Text('Wheel page')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(graphiteDark),
        routerConfig: router,
      ),
    ),
  );
  if (preRestore) await tester.pumpAndSettle();
  return container;
}

/// Runs [action] with real async (taps that start decoding or isolate work
/// must), then alternates real-time waits and pumps until the extract
/// controller has no work in flight. (Work chained onto futures from the
/// fake-async zone only progresses when pumped.)
Future<void> act(
  WidgetTester tester,
  ProviderContainer c, [
  Future<void> Function()? action,
]) async {
  final controller = c.read(extractControllerProvider.notifier);
  await tester.runAsync(() async {
    await action?.call();
    await Future<void>.delayed(Duration.zero);
  });
  for (var i = 0; i < 1000 && controller.hasPendingWork; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
  }
  expect(controller.hasPendingWork, isFalse, reason: 'extract work stuck');
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}
