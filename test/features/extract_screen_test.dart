import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/core/color/color_item_color.dart';
import 'package:pigmento/core/extraction/extractor.dart';
import 'package:pigmento/core/matching/match_thresholds.dart';
import 'package:pigmento/core/model/color_system.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/features/extract/extract_controller.dart';
import 'package:pigmento/features/extract/extract_controls.dart';
import 'package:pigmento/features/extract/extract_screen.dart';
import 'package:pigmento/features/extract/photo_view.dart';
import 'package:pigmento/features/extract/swatch_strip.dart';
import 'package:pigmento/features/pencils/collection_providers.dart';
import 'package:pigmento/features/wheel/wheel_controller.dart';

import '../helpers/collection_harness.dart';
import '../helpers/extract_harness.dart';

ExtractState _state(ProviderContainer c) => c.read(extractControllerProvider);
ExtractView _view(ProviderContainer c) => c.read(extractViewProvider);

ExtractFakes _fakes() => ExtractFakes(
  files: {
    'town': fixtureBytes('town'),
    'hote_view': fixtureBytes('hote_view'),
    'cliff': fixtureBytes('cliff_side_sea'),
    'garbage': fixtureBytes('town').sublist(0, 64),
  },
);

/// Picks [path] from the gallery through the UI ([crop]: the cropped path,
/// null to cancel the crop).
Future<void> _pickGallery(
  WidgetTester tester,
  ProviderContainer c,
  ExtractFakes f,
  String path, {
  String? crop,
}) async {
  f.source
    ..nextPick = path
    ..nextCrop = crop;
  await act(tester, c, () => tester.tap(find.text('Gallery').first));
}

Future<void> _tapPhoto(
  WidgetTester tester,
  ProviderContainer c,
  double x,
  double y,
) async {
  final box = tester.renderObject<RenderBox>(
    find.byKey(const ValueKey('extract-photo')),
  );
  final at = box.localToGlobal(Offset(x * box.size.width, y * box.size.height));
  await act(tester, c, () => tester.tapAt(at));
}

Future<void> _openSwatch(WidgetTester tester, int number) async {
  await tester.tap(find.byKey(ValueKey('swatch-body-$number')));
  await tester.pumpAndSettle();
}

/// Alternates real-time waits and pumps until [done] (drift streams were
/// subscribed in the fake-async zone).
Future<void> _pumpUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 200 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  expect(done(), isTrue);
}

void main() {
  testWidgets('empty: Camera and Gallery buttons', (tester) async {
    final c = await pumpExtract(tester, memoryDatabase(), _fakes());
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
    expect(find.byType(PhotoView), findsNothing);
    expect(_state(c).photo, isNull);
  });

  testWidgets('pick: shimmer, then markers and a strip of 6 swatches', (
    tester,
  ) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f);

    // A cancelled picker changes nothing.
    f.source.nextPick = null;
    await act(tester, c, () => tester.tap(find.text('Gallery')));
    expect(_state(c).photo, isNull);
    expect(find.text('Camera'), findsOneWidget);

    f.source
      ..nextPick = 'town'
      ..nextCrop = 'hote_view';
    await tester.runAsync(() async {
      await tester.tap(find.text('Gallery'));
      while (!_state(c).busy) {
        await Future<void>.delayed(Duration.zero);
      }
    });
    await tester.pump();
    expect(find.byKey(const ValueKey('shimmer')), findsOneWidget);
    await act(tester, c);
    expect(find.byKey(const ValueKey('shimmer')), findsNothing);

    // The crop was confirmed: the cropped photo is used.
    expect(f.source.calls, contains('read:hote_view'));
    expect(f.loader.decodeCount, 1);
    final s = _state(c);
    expect(s.settings.count, 6);
    expect(s.settings.mode, ExtractionMode.dominant);
    expect(s.settings.mood, Mood.original);
    expect(_view(c).swatches.expand((s) => s.colors), hasLength(6));
    // hote_view's 6 colours match 6 different owned pencils.
    final owned = {
      for (final ColorItem p in c.read(activePaletteProvider).value!) p.code,
    };
    expect(_view(c).swatches, hasLength(6));
    for (final sw in _view(c).swatches) {
      expect(owned, contains(sw.pencil!.item.code));
    }
    for (var n = 1; n <= _view(c).swatches.length; n++) {
      expect(find.byKey(ValueKey('marker-$n')), findsWidgets);
    }
    expect(find.byKey(const ValueKey('swatch-1')), findsOneWidget);
  });

  testWidgets('crop cancelled: the uncropped photo is used', (tester) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f);
    await _pickGallery(tester, c, f, 'town');
    expect(f.source.calls, ['lost', 'pick:gallery', 'crop:town', 'read:town']);
    expect(_state(c).photo!.display.width, 512);
    expect(_state(c).photo!.display.height, 288);
  });

  testWidgets('big photo: shown upright, stored small and EXIF-free', (
    tester,
  ) async {
    final f = _fakes();
    f.source.files['big'] = withOrientation(
      File('test/fixtures/photo_src/cliff_side_sea.jpg').readAsBytesSync(),
      6,
    );
    final c = await pumpExtract(tester, memoryDatabase(), f);
    await _pickGallery(tester, c, f, 'big');
    final shown = tester.widget<RawImage>(find.byType(RawImage)).image!;
    expect((shown.width, shown.height), (473, 1024));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    final stored = f.store.photo!;
    final decoded = img.decodeJpg(stored)!;
    expect((decoded.width, decoded.height), (473, 1024));
    expect(img.decodeJpgExif(stored)?.isEmpty ?? true, isTrue);
  });

  testWidgets('undecodable: snackbar', (tester) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f);
    await _pickGallery(tester, c, f, 'garbage');
    expect(find.text("Couldn't read that photo"), findsOneWidget);
    expect(_state(c).photo, isNull);
    expect(_state(c).busy, isFalse);
  });

  testWidgets('swatch: photo colour, pencil, code, name, grade', (
    tester,
  ) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f);
    await _pickGallery(tester, c, f, 'town');
    final sw = _view(c).swatches.first;
    final card = find.byKey(const ValueKey('swatch-1'));
    final p = sw.pencil!;
    expect(
      find.descendant(of: card, matching: find.text(p.item.code)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text(p.item.name)),
      findsOneWidget,
    );
    expect(
      // The grade tag reads its word as an overline.
      find.descendant(
        of: card,
        matching: find.text(gradeLabel(p.grade).toUpperCase()),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('photo-colour-1-0')), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp(
          '${RegExp.escape('${p.item.code} ${p.item.name}')}, '
          '(Great|Close|Far)',
        ),
      ),
      findsWidgets,
    );
    // Touch targets are at least 48 dp.
    final lock = tester.getSize(
      find.descendant(of: card, matching: find.byType(IconButton)),
    );
    expect(lock.width, greaterThanOrEqualTo(48));
    expect(lock.height, greaterThanOrEqualTo(48));
    expect(
      tester.getSize(find.byKey(const ValueKey('controls-button'))).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('empty palette: "No pencils to match"', (tester) async {
    final f = _fakes();
    final db = memoryDatabase();
    final c = await pumpExtract(tester, db, f);
    await _pickGallery(tester, c, f, 'town');
    final owned = [
      for (final ColorItem p in c.read(activePaletteProvider).value!) p.code,
    ];
    await tester.runAsync(() async {
      final repo = CollectionRepository(db, testSystems());
      for (final code in owned) {
        await repo.setOwned(code, false, systemId: supracolorId);
      }
    });
    await _pumpUntil(
      tester,
      () => c.read(activePaletteProvider).value?.isEmpty ?? false,
    );
    expect(find.text('No pencils to match'), findsOneWidget);
  });

  testWidgets('top-3 swap: the swatch shows the chosen pencil', (tester) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f);
    await _pickGallery(tester, c, f, 'town');
    final second = _view(c).swatches.first.candidates[1].item;
    await _openSwatch(tester, 1);
    await tester.tap(find.byKey(const ValueKey('candidate-2')));
    await tester.pumpAndSettle();
    expect(_view(c).swatches.first.pencil!.item.code, second.code);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('swatch-1')),
        matching: find.text(second.code),
      ),
      findsOneWidget,
    );
  });

  testWidgets('duplicate pencil: one swatch, two colours, next best', (
    tester,
  ) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f, width: 1000);
    await _pickGallery(tester, c, f, 'town');
    // The same spot twice: two colours that match the same pencil.
    await _tapPhoto(tester, c, 0.3, 0.3);
    await _tapPhoto(tester, c, 0.3, 0.3);
    final dup = _view(c).swatches.firstWhere((s) => s.colors.length > 1);
    final next = dup.nextBest!;
    final split = find.text('next best: ${next.item.code} ${next.item.name}');
    expect(split, findsOneWidget);
    expect(
      find.byKey(ValueKey('photo-colour-${dup.number}-1')),
      findsOneWidget,
    );
    await tester.tap(split);
    await tester.pump();
    expect(
      _view(c).swatches.any((s) => s.pencil!.item.code == next.item.code),
      isTrue,
    );
    expect(
      _view(c).swatches.where(
        (s) =>
            s.colors.length > 1 && s.pencil!.item.code == dup.pencil!.item.code,
      ),
      isEmpty,
    );
  });

  testWidgets('count, mode and mood re-extract; locked colours stay', (
    tester,
  ) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f, width: 700);
    await _pickGallery(tester, c, f, 'hote_view');
    // Lock swatch 2.
    final locked = _view(c).swatches[1].colors.first.original;
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('swatch-2')),
        matching: find.byTooltip('Lock colour'),
      ),
    );
    await tester.pump();

    // Count 8 with the slider's keyboard/semantics step: drag to the end.
    final slider = find.byKey(const ValueKey('count-slider'));
    final rect = tester.getRect(slider);
    // 3..12 over the track; 8 is 5/9 of the way.
    final x = rect.left + 24 + (rect.width - 48) * 5 / 9;
    await act(tester, c, () => tester.tapAt(Offset(x, rect.center.dy)));
    expect(_state(c).settings.count, 8);
    expect(_state(c).result!.colors, hasLength(8));
    expect(f.loader.decodeCount, 1);

    await act(tester, c, () => tester.tap(find.text('Distinct')));
    expect(_state(c).settings.mode, ExtractionMode.distinct);
    await act(tester, c, () => tester.tap(find.text('Vivid')));
    expect(_state(c).settings.mood, Mood.vivid);

    expect(
      _state(c).result!.colors
          .where((col) => col.locked && sameLab(col.original, locked)),
      hasLength(1),
    );
    expect(f.loader.decodeCount, 1);
  });

  testWidgets('sort: the strip reorders and markers follow', (tester) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f, width: 700);
    await _pickGallery(tester, c, f, 'cliff');
    await tester.tap(find.text('Lightness'));
    await tester.pump();
    final view = _view(c);
    final ls = [for (final s in view.swatches) s.colors.first.shifted.l];
    for (var i = 1; i < ls.length; i++) {
      expect(ls[i], lessThanOrEqualTo(ls[i - 1]));
    }
    final first = view.swatches.first;
    final marker = view.markers.firstWhere(
      (m) => identical(m.color, first.colors.first.shifted),
    );
    expect(marker.number, 1);

    await tester.tap(find.text('Hue'));
    await tester.pump();
    expect(_state(c).settings.sort, ExtractSort.hue);
    // Chromatic colours by OKLCH hue, near-neutrals after them.
    final hues = [
      for (final s in _view(c).swatches) s.colors.first.shifted.toOkLch(),
    ];
    var seenNeutral = false;
    double? lastHue;
    for (final h in hues) {
      if (h.c < lowChromaLimit) {
        seenNeutral = true;
        continue;
      }
      expect(seenNeutral, isFalse, reason: 'hue after a neutral');
      if (lastHue != null) expect(h.h, greaterThanOrEqualTo(lastHue));
      lastHue = h.h;
    }

    await tester.tap(find.text('Pen number'));
    await tester.pump();
    final palette = [
      for (final ColorItem p in c.read(activePaletteProvider).value!) p.code,
    ];
    final pens = [
      for (final s in _view(c).swatches) palette.indexOf(s.pencil!.item.code),
    ];
    expect(pens, [...pens]..sort());
    // The strip on screen follows that order.
    final first2 = _view(c).swatches.first.pencil!.item.code;
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('swatch-1')),
        matching: find.text(first2),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Prominence'));
    await tester.pump();
    expect(_state(c).settings.sort, ExtractSort.prominence);
  });

  testWidgets('tap-to-pick adds a locked colour; over the limit, snackbar', (
    tester,
  ) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f);
    await _pickGallery(tester, c, f, 'town');
    await act(
      tester,
      c,
      () async => c.read(extractControllerProvider.notifier).setCount(3),
    );
    for (var i = 0; i < 3; i++) {
      await _tapPhoto(tester, c, 0.2 + i * 0.3, 0.5);
    }
    expect(_state(c).settings.locked, hasLength(3));
    expect(_state(c).result!.colors.where((x) => x.locked), hasLength(3));
    await _tapPhoto(tester, c, 0.5, 0.1);
    expect(find.text('Unlock or remove a colour first'), findsOneWidget);
    expect(_state(c).settings.locked, hasLength(3));
  });

  testWidgets('value check: greyscale photo and L* on swatches', (
    tester,
  ) async {
    final f = _fakes();
    final c = await pumpExtract(
      tester,
      memoryDatabase(),
      f,
      width: 1000,
      height: 2200,
    );
    await _pickGallery(tester, c, f, 'town');
    expect(find.byType(ColorFiltered), findsNothing);
    await tester.tap(find.text('Value check'));
    await tester.pump();
    expect(_state(c).settings.valueCheck, isTrue);
    expect(find.byType(ColorFiltered), findsOneWidget);
    for (final sw in _view(c).swatches) {
      final p = sw.pencil!.item;
      expect(
        find.descendant(
          of: find.byKey(ValueKey('swatch-${sw.number}')),
          matching: find.text('L* ${p.lab.l.round()}'),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('harmony: opens the Wheel with that pencil selected', (
    tester,
  ) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f);
    await _pickGallery(tester, c, f, 'town');
    // The Wheel tab is alive in the app; warm its layout here.
    c.listen(wheelLayoutProvider, (_, _) {});
    await _pumpUntil(tester, () => c.read(wheelLayoutProvider).value != null);
    final code = _view(c).swatches.first.pencil!.item.code;
    await _openSwatch(tester, 1);
    await tester.tap(find.text('Harmony'));
    await tester.pumpAndSettle();
    expect(find.text('Wheel page'), findsOneWidget);
    expect(c.read(wheelSelectionProvider)!.item.code, code);
  });

  for (final width in [700.0, 1000.0]) {
    testWidgets('Save is shown and enabled once a strip shows at '
        '${width.toInt()} dp', (tester) async {
      final f = _fakes();
      final c = await pumpExtract(tester, memoryDatabase(), f, width: width);
      await _pickGallery(tester, c, f, 'hote_view');
      expect(_view(c).swatches, isNotEmpty);
      final save = find.byKey(const ValueKey('extract-save'));
      expect(save, findsOneWidget);
      expect(tester.widget<ButtonStyleButton>(save).onPressed, isNotNull);
      expect(tester.getSize(save).height, greaterThanOrEqualTo(40));
    });
  }

  testWidgets('white balance: neutral spot, then tap', (tester) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f, width: 700);
    await _pickGallery(tester, c, f, 'hote_view');
    final before = _state(c).result;
    await tester.ensureVisible(find.text('Neutral spot'));
    await tester.pump();
    await tester.tap(find.text('Neutral spot'));
    await tester.pump();
    expect(_state(c).pickingWhiteBalance, isTrue);
    await _tapPhoto(tester, c, 0.5, 0.25);
    expect(_state(c).settings.whiteBalance, isNotNull);
    expect(_state(c).settings.locked, isEmpty);
    expect(identical(_state(c).result, before), isFalse);
    expect(find.text('Reset white balance'), findsOneWidget);
  });

  testWidgets('restore: the last photo and settings reopen', (tester) async {
    final f = _fakes();
    f.store
      ..photo = fixtureBytes('town')
      ..settings = const ExtractSettings(
        count: 4,
        mood: Mood.dark,
        valueCheck: true,
      ).toJson();
    final c = await pumpExtract(tester, memoryDatabase(), f);
    expect(find.byType(PhotoView), findsOneWidget);
    expect(_state(c).settings.count, 4);
    expect(_state(c).settings.mood, Mood.dark);
    expect(_state(c).result!.colors, hasLength(4));
    expect(find.byType(ColorFiltered), findsOneWidget);
  });

  testWidgets('restore: corrupt files give the empty state', (tester) async {
    final f = _fakes();
    f.store
      ..photo = fixtureBytes('town').sublist(0, 30)
      ..settings = const ExtractSettings().toJson();
    await pumpExtract(tester, memoryDatabase(), f);
    expect(find.text('Gallery'), findsOneWidget);
    expect(find.byType(PhotoView), findsNothing);
  });

  for (final (width, kind) in [
    (400.0, 'compact'),
    (700.0, 'medium'),
    (1000.0, 'expanded'),
  ]) {
    testWidgets('layout at $width dp: $kind', (tester) async {
      final f = _fakes();
      final c = await pumpExtract(
        tester,
        memoryDatabase(),
        f,
        width: width,
        height: 2200,
      );
      await _pickGallery(tester, c, f, 'town');
      final photo = tester.getRect(find.byType(PhotoView));
      switch (kind) {
        case 'compact':
          // Photo, then the match list; the controls sit in the sheet,
          // tucked to its peek.
          final list = tester.getRect(find.byType(MatchList));
          expect(list.top, greaterThanOrEqualTo(photo.bottom));
          expect(find.byType(ExtractControls), findsOneWidget);
          expect(_sheetTop(tester), greaterThan(list.top));
          await tester.tap(find.byKey(const ValueKey('controls-button')));
          await tester.pumpAndSettle();
          expect(_sheetTop(tester), lessThan(list.top + 200));
        case 'medium':
          final list = tester.getRect(find.byType(MatchList));
          final controls = tester.getRect(find.byType(ExtractControls));
          expect(find.byKey(const ValueKey('controls-button')), findsNothing);
          expect(list.top, greaterThanOrEqualTo(photo.bottom));
          expect(controls.left, greaterThanOrEqualTo(photo.right));
          expect(controls.left, greaterThanOrEqualTo(list.right));
        default:
          final strip = tester.getRect(find.byType(SwatchStrip));
          final controls = tester.getRect(find.byType(ExtractControls));
          expect(find.byKey(const ValueKey('controls-button')), findsNothing);
          expect(photo.left, greaterThanOrEqualTo(controls.right));
          expect(strip.left, greaterThanOrEqualTo(photo.right));
          // Every swatch is on screen in the vertical strip; together they
          // show all 6 colours (duplicates share a swatch).
          expect(
            find.byType(SwatchCard),
            findsNWidgets(_view(c).swatches.length),
          );
          expect(_view(c).swatches.expand((s) => s.colors), hasLength(6));
      }
    });
  }

  testWidgets('compact: arming the neutral spot closes the sheet and shows '
      'a banner', (tester) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f, width: 400);
    await _pickGallery(tester, c, f, 'hote_view');
    final banner = find.byKey(const ValueKey('neutral-spot-banner'));

    Future<void> arm() async {
      await tester.tap(find.byKey(const ValueKey('controls-button')));
      await tester.pumpAndSettle();
      // The sheet's list builds lazily: scroll the item into view.
      await tester.scrollUntilVisible(
        find.text('Neutral spot'),
        200,
        scrollable: find.descendant(
          of: find.byType(ExtractControls),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Neutral spot'));
      await tester.pumpAndSettle();
    }

    final peekTop = _sheetTop(tester);
    await arm();
    // The sheet tucks back to its peek so the photo can be tapped.
    expect(_sheetTop(tester), closeTo(_peekTop(tester), 1));
    expect(peekTop, closeTo(_peekTop(tester), 1));
    expect(banner, findsOneWidget);
    expect(find.text('Tap a neutral grey or white spot'), findsOneWidget);
    await tester.tap(
      find.descendant(of: banner, matching: find.text('Cancel')),
    );
    await tester.pump();
    expect(_state(c).pickingWhiteBalance, isFalse);
    expect(banner, findsNothing);

    await arm();
    await _tapPhoto(tester, c, 0.5, 0.6);
    expect(_state(c).settings.whiteBalance, isNotNull);
    expect(banner, findsNothing);
  });

  testWidgets('harmony: a pencil the wheel cannot select shows a snackbar', (
    tester,
  ) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f);
    await _pickGallery(tester, c, f, 'town');
    // The wheel layout was never loaded, so the selection fails.
    await _openSwatch(tester, 1);
    await tester.tap(find.text('Harmony'));
    await tester.pumpAndSettle();
    expect(
      find.text("Couldn't select that pencil on the wheel"),
      findsOneWidget,
    );
    expect(find.text('Wheel page'), findsOneWidget);
    expect(c.read(extractControllerProvider).photo, isNotNull);
  });

  testWidgets('a failing extraction shows a snackbar and stops the shimmer', (
    tester,
  ) async {
    final f = _fakes()..extraction = (_, _) async => throw StateError('boom');
    final c = await pumpExtract(tester, memoryDatabase(), f);
    await _pickGallery(tester, c, f, 'town');
    expect(find.text("Couldn't extract the colours"), findsOneWidget);
    expect(find.byKey(const ValueKey('shimmer')), findsNothing);
    expect(_state(c).busy, isFalse);
  });

  testWidgets('the screen restores the last extract by itself', (tester) async {
    final f = _fakes();
    f.store
      ..photo = fixtureBytes('town')
      ..settings = const ExtractSettings(count: 5).toJson();
    final c = await pumpExtract(tester, memoryDatabase(), f, preRestore: false);
    // initState started the restore in the fake-async zone.
    await _pumpUntil(tester, () => _state(c).result != null && !_state(c).busy);
    expect(find.byType(PhotoView), findsOneWidget);
    expect(_state(c).settings.count, 5);
    expect(_state(c).result!.colors, hasLength(5));
    expect(find.byKey(const ValueKey('swatch-1')), findsOneWidget);
  });

  testWidgets('denied camera: a state with Open settings and the gallery', (
    tester,
  ) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f);
    f.source.denyNext = true;
    await act(tester, c, () => tester.tap(find.text('Camera').first));
    expect(find.byKey(const ValueKey('access-denied')), findsOneWidget);
    expect(find.text("Pigmento can't use the camera"), findsOneWidget);
    expect(find.text('Open settings'), findsOneWidget);
    f.source.nextPick = 'town';
    await act(tester, c, () => tester.tap(find.text('Choose from gallery')));
    expect(find.byKey(const ValueKey('access-denied')), findsNothing);
    expect(find.byType(PhotoView), findsOneWidget);
  });

  group('compact controls sheet', () {
    Future<ProviderContainer> pumpCompact(WidgetTester tester) async {
      final f = _fakes();
      final c = await pumpExtract(
        tester,
        memoryDatabase(),
        f,
        width: 400,
        height: 800,
      );
      await _pickGallery(tester, c, f, 'town');
      return c;
    }

    testWidgets('is always there, tucked to a peek that sums up the '
        'settings', (tester) async {
      final c = await pumpCompact(tester);
      expect(_sheetTop(tester), closeTo(_peekTop(tester), 1));
      final s = _state(c).settings;
      expect(
        find.text(
          '${s.count} colours · ${modeLabel(s.mode)} · ${moodLabel(s.mood)}',
        ),
        findsOneWidget,
      );
      // Save and Clear ride in the peek.
      expect(find.byKey(const ValueKey('extract-save')), findsOneWidget);
      expect(find.byKey(const ValueKey('extract-clear')), findsOneWidget);
    });

    testWidgets('tapping the peek opens it; tapping again tucks it away', (
      tester,
    ) async {
      await pumpCompact(tester);
      await tester.tap(find.byKey(const ValueKey('controls-button')));
      await tester.pumpAndSettle();
      expect(_sheetTop(tester), lessThan(_peekTop(tester) - 200));
      await tester.tap(find.byKey(const ValueKey('controls-button')));
      await tester.pumpAndSettle();
      expect(_sheetTop(tester), closeTo(_peekTop(tester), 1));
    });

    testWidgets('dragging the open sheet down tucks it to the peek, never '
        'away', (tester) async {
      await pumpCompact(tester);
      await tester.tap(find.byKey(const ValueKey('controls-button')));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('controls-button')),
        const Offset(0, 700),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(find.byType(ExtractControls), findsOneWidget);
      expect(_sheetTop(tester), closeTo(_peekTop(tester), 1));
    });

    testWidgets('dragging the count slider keeps the sheet open', (
      tester,
    ) async {
      final c = await pumpCompact(tester);
      await tester.tap(find.byKey(const ValueKey('controls-button')));
      await tester.pumpAndSettle();
      final open = _sheetTop(tester);
      final before = _state(c).settings.count;
      final slider = find.descendant(
        of: find.byType(ExtractControls),
        matching: find.byType(Slider),
      );
      await act(
        tester,
        c,
        () => tester.drag(slider.first, const Offset(-150, 0)),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(_sheetTop(tester), closeTo(open, 1));
      expect(_state(c).settings.count, isNot(before));
    });
  });
}

/// Top of the compact controls sheet (its peek header).
double _sheetTop(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(const ValueKey('controls-button'))).dy;

/// Where the sheet's top sits when tucked to its peek.
double _peekTop(WidgetTester tester) =>
    tester.getRect(find.byType(ExtractScreen)).bottom - controlsPeekHeight;
