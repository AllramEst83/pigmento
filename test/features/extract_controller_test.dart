import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pigmento/core/color/ciede2000.dart';
import 'package:pigmento/core/color/color_item_color.dart';
import 'package:pigmento/core/color/oklab.dart';
import 'package:pigmento/core/extraction/extractor.dart';
import 'package:pigmento/core/extraction/normalize.dart';
import 'package:pigmento/core/matching/match_thresholds.dart';
import 'package:pigmento/core/model/color_system.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/db/app_database.dart';
import 'package:pigmento/features/extract/extract_controller.dart';
import 'package:pigmento/features/extract/extract_store.dart';
import 'package:pigmento/features/extract/photo_loader.dart';
import 'package:pigmento/features/extract/photo_source.dart';
import 'package:pigmento/features/pencils/collection_providers.dart';

import '../helpers/collection_harness.dart';
import '../helpers/extract_harness.dart';
import '../helpers/palettes.dart';

class _Harness {
  _Harness(this.db, this.fakes, this.c);

  final AppDatabase db;
  final ExtractFakes fakes;
  final ProviderContainer c;

  ExtractController get notifier => c.read(extractControllerProvider.notifier);
  ExtractState get state => c.read(extractControllerProvider);
  ExtractView get view => c.read(extractViewProvider);
  List<ColorItem> get palette => c.read(activePaletteProvider).value!;

  Future<void> idle() => notifier.idle;

  Future<void> pickFixture(String name) async {
    fakes.source
      ..files[name] = fixtureBytes(name)
      ..nextPick = name
      ..nextCrop = null;
    expect(await notifier.pick(PhotoOrigin.gallery), PickOutcome.picked);
    await idle();
  }
}

Future<_Harness> _harness({
  MemoryExtractStore? store,
  void Function(ExtractFakes)? setUp,
}) async {
  final db = memoryDatabase();
  final fakes = ExtractFakes(store: store);
  setUp?.call(fakes);
  final c = ProviderContainer(overrides: fakes.overrides(db));
  addTearDown(() async {
    c.dispose();
    await db.close();
  });
  await seedCollection(db);
  c.listen(activePaletteProvider, (_, _) {});
  c.listen(extractViewProvider, (_, _) {});
  await c.read(collectionStatusProvider.future);
  return _Harness(db, fakes, c);
}

OkLab sampleAtFor(NormalizedImage image, double x, double y) =>
    sampleAt(image, x, y)!;

Future<Uint8List> _readSrc(String name) =>
    File('test/fixtures/photo_src/$name.jpg').readAsBytes();

ExtractedColor _color(
  OkLab c, {
  double prominence = 0.1,
  bool locked = false,
}) => ExtractedColor(
  original: c,
  shifted: c,
  prominence: prominence,
  x: 0.5,
  y: 0.5,
  locked: locked,
);

void main() {
  test('a picked fixture matches 6 owned pencils with grades', () async {
    final h = await _harness();
    await h.pickFixture('hote_view');
    final s = h.state;
    expect(s.busy, isFalse);
    expect(s.result!.colors, hasLength(6));
    final owned = {for (final p in h.palette) p.code};
    expect(h.view.swatches, hasLength(6));
    for (final sw in h.view.swatches) {
      expect(owned, contains(sw.pencil!.item.code));
      expect(sw.candidates, hasLength(3));
      // The grade follows the thresholds.
      expect(sw.pencil!.grade, gradeFor(sw.pencil!.deltaE));
      // Matching is on the mood-shifted colour.
      final best = sw.candidates.first;
      expect(
        best.deltaE,
        closeTo(
          ciede2000(sw.colors.first.shifted.toLab(), best.item.lab),
          1e-9,
        ),
      );
    }
  });

  test('count, mode and mood reuse the decoded image', () async {
    final h = await _harness();
    await h.pickFixture('hote_view');
    expect(h.fakes.loader.decodeCount, 1);
    final image = h.state.photo!.image;

    expect(h.notifier.setCount(8), isTrue);
    await h.idle();
    expect(h.state.result!.colors, hasLength(8));
    h.notifier.setMode(ExtractionMode.distinct);
    await h.idle();
    h.notifier.setMood(Mood.pastel);
    await h.idle();
    expect(h.state.settings.mood, Mood.pastel);
    final c = h.state.result!.colors.first;
    expect(sameLab(c.shifted, applyMood(c.original, Mood.pastel)), isTrue);

    expect(h.fakes.loader.decodeCount, 1);
    expect(identical(h.state.photo!.image, image), isTrue);
  });

  test('a locked colour survives a count change unchanged', () async {
    final h = await _harness();
    await h.pickFixture('cliff_side_sea');
    final sw = h.view.swatches[2];
    final colour = sw.colors.first.original;
    h.notifier.toggleLock(sw.colorIndices);
    expect(h.view.swatches[2].locked, isTrue);

    h.notifier.setCount(9);
    await h.idle();
    final kept = h.state.result!.colors.where(
      (c) => sameLab(c.original, colour),
    );
    expect(kept, hasLength(1));
    expect(kept.single.locked, isTrue);

    // Unlocking clears it.
    final idx = h.state.result!.colors.indexOf(kept.single);
    h.notifier.toggleLock([idx]);
    expect(h.state.settings.locked, isEmpty);
  });

  test('tap-to-pick adds that exact spot as a locked colour', () async {
    final h = await _harness();
    await h.pickFixture('town');
    final image = h.state.photo!.image;
    expect(h.notifier.tapPhoto(0.2, 0.3), TapOutcome.added);
    await h.idle();
    final picked = h.state.settings.locked.single;
    expect(sameLab(picked, sampleAtFor(image, 0.2, 0.3)), isTrue);
    expect(
      h.state.result!.colors.where(
        (c) => c.locked && sameLab(c.original, picked),
      ),
      hasLength(1),
    );
    expect(h.state.result!.colors, hasLength(6));
  });

  test('tap-to-pick over the count limit is refused', () async {
    final h = await _harness();
    await h.pickFixture('town');
    h.notifier.setCount(3);
    await h.idle();
    for (var i = 0; i < 3; i++) {
      expect(h.notifier.tapPhoto(0.1 + i * 0.3, 0.5), TapOutcome.added);
      await h.idle();
    }
    expect(h.notifier.tapPhoto(0.5, 0.9), TapOutcome.overLimit);
    expect(h.state.settings.locked, hasLength(3));
    // Lowering the count below the locked colours is refused too.
    h.notifier.setCount(4);
    await h.idle();
    expect(h.notifier.tapPhoto(0.5, 0.9), TapOutcome.added);
    await h.idle();
    expect(h.notifier.setCount(3), isFalse);
    expect(h.state.settings.count, 4);
  });

  test('a neutral-spot tap re-extracts with that white balance', () async {
    final h = await _harness();
    await h.pickFixture('hote_view');
    final before = h.state.result;
    h.notifier.setPickingWhiteBalance(true);
    expect(h.notifier.tapPhoto(0.5, 0.2), TapOutcome.whiteBalanced);
    await h.idle();
    expect(h.state.pickingWhiteBalance, isFalse);
    expect(h.state.settings.whiteBalance, (0.5, 0.2));
    expect(identical(h.state.result, before), isFalse);
    expect(h.state.settings.locked, isEmpty);
    h.notifier.clearWhiteBalance();
    await h.idle();
    expect(h.state.settings.whiteBalance, isNull);
  });

  test('swaps are kept until re-extraction or a palette change', () async {
    final h = await _harness();
    await h.pickFixture('town');
    final sw = h.view.swatches.first;
    final second = sw.candidates[1].item.code;
    h.notifier.swap(sw.colorIndices, second);
    expect(h.view.swatches.first.pencil!.item.code, second);
    h.notifier.setSort(ExtractSort.lightness);
    expect(h.state.swaps, isNotEmpty);

    h.notifier.setCount(7);
    await h.idle();
    expect(h.state.swaps, isEmpty);

    final sw2 = h.view.swatches.first;
    h.notifier.swap(sw2.colorIndices, sw2.candidates[1].item.code);
    expect(h.state.swaps, isNotEmpty);
    // A palette change: drop the shown best pencil of another swatch.
    final dropped = h.view.swatches.last.pencil!.item.code;
    await CollectionRepository(
      h.db,
      testSystems(),
    ).setOwned(dropped, false, systemId: supracolorId);
    await h.c.read(collectionStatusProvider.future);
    await pumpEventQueue();
    expect(h.palette.map((p) => p.code), isNot(contains(dropped)));
    expect(h.state.swaps, isEmpty);
    // Results update live: no swatch shows the dropped pencil.
    for (final s in h.view.swatches) {
      expect(s.pencil!.item.code, isNot(dropped));
    }
  });

  group('buildExtractView', () {
    final palette = supracolor80();
    const settings = ExtractSettings();

    test('colours matching the same pencil share one swatch', () {
      final p = palette[10];
      final a = p.okLab;
      final b = OkLab(a.l + 0.004, a.a, a.b);
      final other = palette[40].okLab;
      final result = ExtractionResult([
        _color(a, prominence: 0.5),
        _color(other, prominence: 0.3),
        _color(b, prominence: 0.2),
      ]);
      final view = buildExtractView(
        result: result,
        palette: palette,
        settings: settings,
      );
      expect(view.swatches, hasLength(2));
      final dup = view.swatches.first;
      expect(dup.colorIndices, [0, 2]);
      expect(dup.colors, hasLength(2));
      expect(dup.pencil!.item.code, p.code);
      final next = dup.nextBest!;
      expect(next.item.code, isNot(p.code));
      expect(next.item.code, isNot(view.swatches[1].pencil!.item.code));
      // Markers of both colours carry the shared number.
      expect([for (final m in view.markers) m.number], [1, 1, 2]);

      // Splitting moves the second colour to the next best pencil.
      final split = buildExtractView(
        result: result,
        palette: palette,
        settings: settings,
        swaps: {2: next.item.code},
      );
      expect(split.swatches, hasLength(3));
      expect(split.swatches.map((s) => s.nextBest), everyElement(isNull));
      expect(split.swatches[2].pencil!.item.code, next.item.code);
    });

    test('sorts by prominence, lightness, hue and pen number', () {
      final items = [palette[60], palette[5], palette[30], palette[70]];
      final result = ExtractionResult([
        for (final (i, p) in items.indexed)
          _color(p.okLab, prominence: 0.4 - i * 0.1),
      ]);
      List<String> codes(ExtractSort sort) => [
        for (final s in buildExtractView(
          result: result,
          palette: palette,
          settings: ExtractSettings(sort: sort),
        ).swatches)
          s.pencil!.item.code,
      ];
      expect(codes(ExtractSort.prominence), [for (final p in items) p.code]);

      final byLight = [...items]
        ..sort((a, b) => b.okLab.l.compareTo(a.okLab.l));
      expect(codes(ExtractSort.lightness), [for (final p in byLight) p.code]);

      final byPen = [...items]
        ..sort((a, b) => palette.indexOf(a).compareTo(palette.indexOf(b)));
      expect(codes(ExtractSort.penNumber), [for (final p in byPen) p.code]);

      final hues = [
        for (final code in codes(ExtractSort.hue))
          palette.firstWhere((p) => p.code == code).okLab.toOkLch(),
      ];
      final chromatic = hues.where((h) => h.c >= lowChromaLimit).toList();
      for (var i = 1; i < chromatic.length; i++) {
        expect(chromatic[i].h, greaterThanOrEqualTo(chromatic[i - 1].h));
      }

      // Marker numbers follow the strip order.
      final view = buildExtractView(
        result: result,
        palette: palette,
        settings: const ExtractSettings(sort: ExtractSort.penNumber),
      );
      for (final s in view.swatches) {
        final i = s.colorIndices.single;
        expect(
          view.markers
              .firstWhere((m) => identical(m.color, result.colors[i].shifted))
              .number,
          s.number,
        );
      }
    });

    test('an empty palette gives swatches without pencils', () {
      final view = buildExtractView(
        result: ExtractionResult([_color(palette.first.okLab)]),
        palette: const [],
        settings: settings,
      );
      expect(view.swatches.single.pencil, isNull);
      expect(view.swatches.single.candidates, isEmpty);
    });
  });

  group('restore', () {
    test('reopens the last photo and settings', () async {
      final first = await _harness();
      await first.pickFixture('town');
      first.notifier.setCount(5);
      first.notifier.setMood(Mood.muted);
      first.notifier.setSort(ExtractSort.hue);
      first.notifier.setValueCheck(true);
      await first.idle();
      final store = first.fakes.store;

      // The stored copy is the decoded pixels, without EXIF.
      final stored = img.decodeJpg(store.photo!)!;
      expect(stored.width, 512);
      expect(stored.height, 288);
      expect(img.decodeJpgExif(store.photo!)?.isEmpty ?? true, isTrue);

      final h = await _harness(store: store);
      await h.notifier.restore();
      await h.idle();
      expect(h.state.photo, isNotNull);
      expect(h.state.settings.count, 5);
      expect(h.state.settings.mood, Mood.muted);
      expect(h.state.settings.sort, ExtractSort.hue);
      expect(h.state.settings.valueCheck, isTrue);
      expect(h.state.result!.colors, hasLength(5));
      expect(h.fakes.loader.decodeCount, 1);
    });

    test('missing or corrupt files leave the empty state', () async {
      final empty = await _harness();
      await empty.notifier.restore();
      expect(empty.state.photo, isNull);

      final badPhoto = MemoryExtractStore()
        ..photo = fixtureBytes('town').sublist(0, 20)
        ..settings = const ExtractSettings().toJson();
      final h1 = await _harness(store: badPhoto);
      await h1.notifier.restore();
      expect(h1.state.photo, isNull);
      expect(h1.state.busy, isFalse);

      final badSettings = MemoryExtractStore()
        ..photo = fixtureBytes('town')
        ..settings = {'count': 'six'};
      final h2 = await _harness(store: badSettings);
      await h2.notifier.restore();
      expect(h2.state.photo, isNull);
    });
  });

  test('settings round-trip through JSON', () {
    final s = ExtractSettings(
      count: 9,
      mode: ExtractionMode.distinct,
      mood: Mood.dark,
      locked: [const OkLab(0.5, 0.01, -0.02)],
      whiteBalance: (0.25, 0.75),
      sort: ExtractSort.penNumber,
      valueCheck: true,
    );
    final back = ExtractSettings.fromJson(s.toJson());
    expect(back.toJson(), s.toJson());
    expect(() => ExtractSettings.fromJson({'count': 2}), throwsFormatException);
  });

  test('PhotoLoader keeps 12 MP-class photos upright and small', () async {
    // A 4000 × 1848 photo tagged orientation 6 (rotate 90° clockwise).
    final loader = PhotoLoader();
    final raw = await _readSrc('cliff_side_sea');
    final plain = await loader.load(raw);
    final rotated = await loader.load(withOrientation(raw, 6));
    expect((plain.display.width, plain.display.height), (1024, 473));
    expect((rotated.display.width, rotated.display.height), (473, 1024));
    final stored = img.decodeJpg(rotated.stored!)!;
    expect((stored.width, stored.height), (473, 1024));
    expect(img.decodeJpgExif(rotated.stored!)?.isEmpty ?? true, isTrue);

    // Displayed (x, y) = plain (y, 1 − x) for orientation 6.
    final r = rotated.normalized, p = plain.normalized;
    for (final (x, y) in [(0.1, 0.1), (0.9, 0.1), (0.1, 0.9), (0.9, 0.9)]) {
      final a = sampleAtFor(r, x, y).toLab();
      final b = sampleAtFor(p, y, 1 - x).toLab();
      expect(ciede2000(a, b), lessThan(3), reason: '($x, $y)');
    }
  });

  test('PhotoLoader rejects bytes that are not an image', () async {
    final loader = PhotoLoader();
    await expectLater(
      loader.load(fixtureBytes('town').sublist(0, 100)),
      throwsA(isA<PhotoDecodeException>()),
    );
  });

  test('orientRgba matches the image package for every orientation', () {
    final src = img.Image(width: 3, height: 2, numChannels: 4);
    for (var y = 0; y < 2; y++) {
      for (var x = 0; x < 3; x++) {
        src.setPixelRgba(x, y, x * 80, y * 120, 7, 255);
      }
    }
    final rgba = src.getBytes(order: img.ChannelOrder.rgba);
    for (var o = 1; o <= 8; o++) {
      final copy = img.Image.from(src)..exif.imageIfd.orientation = o;
      final want = img.bakeOrientation(copy);
      final (got, w, h) = orientRgba(rgba, 3, 2, o);
      expect((w, h), (want.width, want.height), reason: 'orientation $o');
      expect(
        got,
        want.getBytes(order: img.ChannelOrder.rgba),
        reason: 'orientation $o',
      );
    }
    expect(readOrientation(withOrientation(fixtureBytes('town'), 6)), 6);
    expect(readOrientation(fixtureBytes('town')), 1);
  });

  test('a failing extraction clears busy and counts a failure', () async {
    final h = await _harness(
      setUp: (f) => f.extraction = (_, _) async => throw StateError('boom'),
    );
    await h.pickFixture('town');
    expect(h.state.photo, isNotNull);
    expect(h.state.result, isNull);
    expect(h.state.busy, isFalse);
    expect(h.state.extractFailures, 1);
  });

  test('a crop that throws is an unreadable photo', () async {
    final h = await _harness();
    h.fakes.source
      ..files['town'] = fixtureBytes('town')
      ..nextPick = 'town'
      ..cropError = PlatformException(code: 'crop_failed');
    expect(await h.notifier.pick(PhotoOrigin.gallery), PickOutcome.unreadable);
    await h.idle();
    expect(h.state.photo, isNull);
    expect(h.state.busy, isFalse);
  });

  test('a newer pick wins over a slower earlier one', () async {
    final h = await _harness();
    final gate = Completer<void>();
    h.fakes.source
      ..files['cliff'] = fixtureBytes('cliff_side_sea')
      ..files['hote_view'] = fixtureBytes('hote_view')
      ..readGates['cliff'] = gate
      ..nextPick = 'cliff';
    final slow = h.notifier.pick(PhotoOrigin.gallery);
    await pumpEventQueue();
    h.fakes.source.nextPick = 'hote_view';
    expect(await h.notifier.pick(PhotoOrigin.gallery), PickOutcome.picked);
    gate.complete();
    expect(await slow, PickOutcome.cancelled);
    await h.idle();
    expect(h.state.photo!.display.height, 288); // hote_view, not cliff (237)
    expect(img.decodeJpg(h.fakes.store.photo!)!.height, 288);
    expect(h.state.busy, isFalse);
  });

  test(
    'a second photo resets per-photo choices and keeps preferences',
    () async {
      final h = await _harness();
      await h.pickFixture('town');
      h.notifier.toggleLock(h.view.swatches.first.colorIndices);
      expect(h.notifier.tapPhoto(0.4, 0.4), TapOutcome.added);
      await h.idle();
      h.notifier.setPickingWhiteBalance(true);
      h.notifier.tapPhoto(0.5, 0.2);
      await h.idle();
      h.notifier.setCount(8);
      h.notifier.setMood(Mood.vivid);
      await h.idle();
      final sw = h.view.swatches.first;
      h.notifier.swap(sw.colorIndices, sw.candidates[1].item.code);
      expect(h.state.settings.locked, isNotEmpty);

      await h.pickFixture('hote_view');
      final s = h.state;
      expect(s.settings.locked, isEmpty);
      expect(s.settings.whiteBalance, isNull);
      expect(s.swaps, isEmpty);
      expect(s.settings.count, 8);
      expect(s.settings.mood, Mood.vivid);
      expect(s.result!.colors.where((c) => c.locked), isEmpty);
      expect(s.result!.colors, hasLength(8));
    },
  );

  test(
    'stored settings follow the latest change and name their photo',
    () async {
      final h = await _harness();
      await h.pickFixture('town');
      h.notifier.setMood(Mood.dark);
      await h.idle();
      final store = h.fakes.store;
      expect(store.settings!['mood'], 'dark');
      expect(store.settings!['photoId'], photoIdOf(store.photo!));

      // Unchanged sort and value check write nothing.
      final writes = store.settingsWrites;
      h.notifier.setSort(ExtractSort.prominence);
      h.notifier.setValueCheck(false);
      await h.idle();
      expect(store.settingsWrites, writes);
    },
  );

  test('restore drops locks and white balance of another photo', () async {
    final store = MemoryExtractStore()
      ..photo = fixtureBytes('town')
      ..settings = {
        ...ExtractSettings(
          count: 7,
          locked: [const OkLab(0.5, 0.01, 0.02)],
          whiteBalance: (0.5, 0.5),
        ).toJson(),
        'photoId': 'not-this-photo',
      };
    final h = await _harness(store: store);
    await h.notifier.restore();
    await h.idle();
    expect(h.state.photo, isNotNull);
    expect(h.state.settings.count, 7);
    expect(h.state.settings.locked, isEmpty);
    expect(h.state.settings.whiteBalance, isNull);
  });

  test('restore loads a photo the picker recovered', () async {
    final store = MemoryExtractStore()
      ..photo = fixtureBytes('town')
      ..settings = const ExtractSettings(count: 4).toJson();
    final h = await _harness(
      store: store,
      setUp: (f) => f.source
        ..files['shot'] = fixtureBytes('cliff_side_sea')
        ..lost = 'shot',
    );
    await h.notifier.restore();
    await h.idle();
    expect(h.state.photo!.display.height, 237); // the recovered cliff photo
    expect(h.state.result, isNotNull);
    expect(img.decodeJpg(store.photo!)!.height, 237);
    expect(h.fakes.source.calls, ['lost', 'read:shot']);
  });
}
