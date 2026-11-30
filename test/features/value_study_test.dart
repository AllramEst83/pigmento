import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/core/model/color_system.dart';
import 'package:pigmento/core/value/value_study.dart';
import 'package:pigmento/features/extract/extract_controller.dart';
import 'package:pigmento/features/extract/photo_view.dart';
import 'package:pigmento/features/extract/swatch_strip.dart';
import 'package:pigmento/features/extract/value_study_view.dart';
import 'package:pigmento/features/pencils/collection_providers.dart';

import '../helpers/collection_harness.dart';
import '../helpers/extract_harness.dart';

ExtractState _state(ProviderContainer c) => c.read(extractControllerProvider);
List<ValueStudyBand> _study(ProviderContainer c) => c.read(valueStudyProvider)!;

ExtractFakes _fakes() => ExtractFakes(files: {'town': fixtureBytes('town')});

/// Taps the photo at the normalised spot ([x], [y]).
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

/// Pumps with real-time waits until the posterised image satisfies [done]
/// (a stale image from an earlier job does not count).
Future<void> _waitForImage(
  WidgetTester tester,
  Future<bool> Function(ui.Image image) done,
) async {
  final finder = find.byKey(const ValueKey('value-study-image'));
  var ok = false;
  for (var i = 0; i < 400 && !ok; i++) {
    if (finder.evaluate().isNotEmpty) {
      final image = tester.widget<RawImage>(finder).image!;
      ok = await done(image);
      if (ok) break;
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  expect(ok, isTrue, reason: 'posterised image never matched');
}

Future<void> _pickGallery(
  WidgetTester tester,
  ProviderContainer c,
  ExtractFakes f,
  String path,
) async {
  f.source
    ..nextPick = path
    ..nextCrop = null;
  await act(tester, c, () => tester.tap(find.text('Gallery').first));
}

/// Pumps with real-time waits until the posterised image is shown (it is
/// rendered on an isolate).
Future<void> _waitForPosterized(WidgetTester tester) async {
  final image = find.byKey(const ValueKey('value-study-image'));
  for (var i = 0; i < 400 && image.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  expect(image, findsOneWidget);
}

/// The distinct colours of the posterised image's pixels.
Future<Set<int>> _posterizedGreys(
  WidgetTester tester, [
  ui.Image? image,
]) async {
  image ??= tester
      .widget<RawImage>(find.byKey(const ValueKey('value-study-image')))
      .image!;
  final data = await tester.runAsync(
    () => image!.toByteData(format: ui.ImageByteFormat.rawStraightRgba),
  );
  final bytes = data!.buffer.asUint8List();
  return {
    for (var p = 0; p < bytes.length; p += 4)
      if (bytes[p + 3] != 0) bytes[p],
  };
}

Future<void> _turnOn(WidgetTester tester) async {
  await tester.tap(find.text('Value study'));
  await tester.pump();
}

Future<void> _pickBands(WidgetTester tester, int n) async {
  await tester.tap(
    find.descendant(
      of: find.byKey(const ValueKey('value-bands')),
      matching: find.text('$n'),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('no photo: value study controls hidden', (tester) async {
    await pumpExtract(tester, memoryDatabase(), _fakes(), width: 1000);
    expect(find.text('Value study'), findsNothing);
    expect(find.byKey(const ValueKey('value-bands')), findsNothing);
  });

  testWidgets('4 bands: cards dark to light with owned pencils, 4 greys, '
      'persisted', (tester) async {
    final f = _fakes();
    final c = await pumpExtract(
      tester,
      memoryDatabase(),
      f,
      width: 1000,
      height: 2200,
    );
    await _pickGallery(tester, c, f, 'town');
    expect(find.byKey(const ValueKey('value-bands')), findsNothing);
    expect(find.byKey(const ValueKey('marker-1')), findsWidgets);

    await _turnOn(tester);
    expect(_state(c).settings.valueStudy, isTrue);
    expect(find.byKey(const ValueKey('value-bands')), findsOneWidget);
    expect(_study(c), hasLength(defaultValueBands));

    await _pickBands(tester, 4);
    expect(_state(c).settings.valueBands, 4);
    final study = _study(c);
    expect(study, hasLength(4));

    // The strip is swapped for the bands; markers are hidden.
    expect(find.byType(SwatchStrip), findsNothing);
    expect(find.byType(ValueBandStrip), findsOneWidget);
    expect(find.byKey(const ValueKey('marker-1')), findsNothing);

    final owned = {
      for (final ColorItem p in c.read(activePaletteProvider).value!) p.code,
    };
    for (var i = 0; i < 4; i++) {
      final b = study[i];
      if (i > 0) {
        expect(b.band.meanL, greaterThanOrEqualTo(study[i - 1].band.meanL));
      }
      expect(owned, contains(b.pencil!.code));
      final card = find.byKey(ValueKey('value-band-${i + 1}'));
      expect(card, findsOneWidget);
      expect(tester.getSize(card).height, greaterThanOrEqualTo(48));
      expect(
        find.bySemanticsLabel(
          RegExp(
            '^Band ${i + 1} of 4, L\\* ${b.band.minL.round()} to '
            '${b.band.maxL.round()}, ${(b.band.share * 100).round()} %, '
            'pencil ${RegExp.escape(b.pencil!.code)} '
            '${RegExp.escape(b.pencil!.name)}',
          ),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<ColoredBox>(
              find.byKey(ValueKey('value-band-grey-${i + 1}')),
            )
            .color,
        bandGreyColor(b.band),
      );
    }

    // The photo area shows the 4 band greys.
    await _waitForPosterized(tester);
    final expected = {
      for (final b in study) (bandGreyColor(b.band).r * 255).round(),
    };
    expect(await _posterizedGreys(tester), expected);
    expect(find.bySemanticsLabel('Photo in 4 value bands'), findsOneWidget);

    // Both choices are stored with the settings.
    await act(tester, c);
    expect(f.store.settings!['valueStudy'], isTrue);
    expect(f.store.settings!['valueBands'], 4);

    // Off again: the swatch strip and markers return.
    await tester.tap(find.text('Value study'));
    await tester.pump();
    expect(c.read(valueStudyProvider), isNull);
    expect(find.byType(SwatchStrip), findsOneWidget);
    expect(find.byKey(const ValueKey('marker-1')), findsWidgets);
    expect(find.byKey(const ValueKey('value-bands')), findsNothing);
  });

  testWidgets('restart: 5 bands survive', (tester) async {
    final f = _fakes();
    f.store
      ..photo = fixtureBytes('town')
      ..settings = const ExtractSettings(
        valueStudy: true,
        valueBands: 5,
      ).toJson();
    final c = await pumpExtract(
      tester,
      memoryDatabase(),
      f,
      width: 1000,
      height: 2200,
    );
    expect(find.byType(PhotoView), findsOneWidget);
    expect(_state(c).settings.valueBands, 5);
    expect(_study(c), hasLength(5));
    expect(find.byType(ValueBandCard), findsNWidgets(5));
    await _waitForPosterized(tester);
  });

  test('older settings without value study keys still load', () {
    final json = const ExtractSettings().toJson()
      ..remove('valueStudy')
      ..remove('valueBands');
    final s = ExtractSettings.fromJson(json);
    expect(s.valueStudy, isFalse);
    expect(s.valueBands, defaultValueBands);
    expect(
      () => ExtractSettings.fromJson({
        ...const ExtractSettings().toJson(),
        'valueBands': 7,
      }),
      throwsFormatException,
    );
  });

  testWidgets('one owned pencil: every band shows it with "same pencil"', (
    tester,
  ) async {
    final f = _fakes()
      ..extra = [
        activePaletteProvider.overrideWithValue(
          AsyncData([ColorItem(code: '101', name: 'Mid grey', hex: '#808080')]),
        ),
      ];
    final c = await pumpExtract(
      tester,
      memoryDatabase(),
      f,
      width: 1000,
      height: 2200,
    );
    await _pickGallery(tester, c, f, 'town');
    await _turnOn(tester);
    expect(find.byType(ValueBandCard), findsNWidgets(3));
    expect(find.text('same pencil'), findsNWidgets(3));
    expect(find.text('101'), findsNWidgets(3));
    expect(
      find.bySemanticsLabel(
        RegExp(r'^Band 1 of 3, .*pencil 101 Mid grey, same'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('empty palette: bands read "No pencils owned"', (tester) async {
    final f = _fakes()
      ..extra = [
        activePaletteProvider.overrideWithValue(const AsyncData(<ColorItem>[])),
      ];
    final c = await pumpExtract(
      tester,
      memoryDatabase(),
      f,
      width: 1000,
      height: 2200,
    );
    await _pickGallery(tester, c, f, 'town');
    await _turnOn(tester);
    expect(_study(c), hasLength(3));
    expect(find.text('No pencils owned'), findsNWidgets(3));
    expect(
      find.bySemanticsLabel(RegExp(r'^Band 3 of 3, .*No pencils owned$')),
      findsOneWidget,
    );
  });

  testWidgets('compact: switch in the sheet, bands below the photo', (
    tester,
  ) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f, width: 400);
    await _pickGallery(tester, c, f, 'town');
    await tester.tap(find.text('Controls'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Value study'),
      100,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('extract-controls')),
        matching: find.byType(Scrollable),
      ),
    );
    await _turnOn(tester);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('value-bands')),
      100,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('extract-controls')),
        matching: find.byType(Scrollable),
      ),
    );
    await _pickBands(tester, 5);
    expect(_study(c), hasLength(5));
    Navigator.of(tester.element(find.byKey(const ValueKey('extract-controls'))))
        .pop();
    await tester.pumpAndSettle();

    final photo = tester.getRect(find.byType(PhotoView));
    final strip = tester.getRect(find.byType(ValueBandStrip));
    expect(strip.top, greaterThanOrEqualTo(photo.bottom));
    expect(find.byKey(const ValueKey('value-band-1')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('value-band-1'))).height,
      greaterThanOrEqualTo(48),
    );
    // Save is off while the study shows.
    final save = find.byKey(const ValueKey('extract-save'));
    expect(tester.widget<ButtonStyleButton>(save).onPressed, isNull);
    await _waitForPosterized(tester);
  });

  testWidgets('medium: bands below the photo, controls beside', (tester) async {
    final f = _fakes();
    final c = await pumpExtract(
      tester,
      memoryDatabase(),
      f,
      width: 700,
      height: 2200,
    );
    await _pickGallery(tester, c, f, 'town');
    await _turnOn(tester);
    expect(_study(c), hasLength(3));
    final photo = tester.getRect(find.byType(PhotoView));
    final strip = tester.getRect(find.byType(ValueBandStrip));
    expect(strip.top, greaterThanOrEqualTo(photo.bottom));
  });

  testWidgets('expanded: vertical band column right of the photo, controls '
      'on the left', (tester) async {
    final f = _fakes();
    final c = await pumpExtract(
      tester,
      memoryDatabase(),
      f,
      width: 1000,
      height: 2200,
    );
    await _pickGallery(tester, c, f, 'town');
    await _turnOn(tester);
    await _pickBands(tester, 5);
    expect(_study(c), hasLength(5));

    expect(find.byType(SwatchStrip), findsNothing);
    final stripFinder = find.byType(ValueBandStrip);
    expect(stripFinder, findsOneWidget);
    expect(tester.widget<ValueBandStrip>(stripFinder).axis, Axis.vertical);

    final controls = tester.getRect(
      find.byKey(const ValueKey('extract-controls')),
    );
    final photo = tester.getRect(find.byType(PhotoView));
    final strip = tester.getRect(stripFinder);
    expect(find.text('Controls'), findsNothing);
    expect(photo.left, greaterThanOrEqualTo(controls.right));
    expect(strip.left, greaterThanOrEqualTo(photo.right));

    // The 5 cards are stacked top to bottom, dark to light, in the column.
    expect(find.byType(ValueBandCard), findsNWidgets(5));
    for (var i = 1; i <= 5; i++) {
      final card = tester.getRect(find.byKey(ValueKey('value-band-$i')));
      expect(card.left, greaterThanOrEqualTo(strip.left));
      expect(card.right, lessThanOrEqualTo(strip.right));
      expect(card.height, greaterThanOrEqualTo(48));
      if (i > 1) {
        final above = tester.getRect(
          find.byKey(ValueKey('value-band-${i - 1}')),
        );
        expect(card.top, greaterThanOrEqualTo(above.bottom));
      }
    }
    await _waitForPosterized(tester);
  });

  testWidgets('study on: photo taps add nothing; an armed neutral spot still '
      'white balances', (tester) async {
    final f = _fakes();
    final c = await pumpExtract(
      tester,
      memoryDatabase(),
      f,
      width: 1000,
      height: 2200,
    );
    await _pickGallery(tester, c, f, 'town');
    await _turnOn(tester);
    final result = _state(c).result;
    final locked = _state(c).settings.locked;

    await _tapPhoto(tester, c, 0.5, 0.5);
    expect(identical(_state(c).result, result), isTrue);
    expect(_state(c).settings.locked, locked);
    expect(_state(c).settings.locked, isEmpty);

    await tester.ensureVisible(find.text('Neutral spot'));
    await tester.pump();
    await tester.tap(find.text('Neutral spot'));
    await tester.pump();
    expect(_state(c).pickingWhiteBalance, isTrue);
    await _tapPhoto(tester, c, 0.5, 0.25);
    expect(_state(c).settings.whiteBalance, isNotNull);
    expect(_state(c).pickingWhiteBalance, isFalse);
    expect(_state(c).settings.locked, isEmpty);
  });

  testWidgets('band count 3 → 5: the posterised image shows 5 greys', (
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
    await _turnOn(tester);
    Set<int> greysOf(List<ValueStudyBand> study) => {
      for (final b in study) (bandGreyColor(b.band).r * 255).round(),
    };
    final three = greysOf(_study(c));
    expect(three, hasLength(3));
    await _waitForImage(
      tester,
      (image) async => setEquals(await _posterizedGreys(tester, image), three),
    );

    await _pickBands(tester, 5);
    final five = greysOf(_study(c));
    expect(five, hasLength(5));
    await _waitForImage(
      tester,
      (image) async => setEquals(await _posterizedGreys(tester, image), five),
    );
  });

  testWidgets('study on: a second photo of another size is posterised at '
      'its own size', (tester) async {
    final f = _fakes();
    // A portrait crop of town, so the second photo has another size.
    final town = img.decodeJpg(fixtureBytes('town'))!;
    f.source.files['tall'] = img.encodeJpg(
      img.copyCrop(town, x: 0, y: 0, width: 300, height: 400),
    );
    final c = await pumpExtract(
      tester,
      memoryDatabase(),
      f,
      width: 1000,
      height: 2200,
    );
    await _pickGallery(tester, c, f, 'town');
    await _turnOn(tester);
    final first = _state(c).photo!.display;
    final firstSize = (first.width, first.height);
    await _waitForImage(
      tester,
      (image) async => (image.width, image.height) == firstSize,
    );

    await _pickGallery(tester, c, f, 'tall');
    final second = _state(c).photo!.display;
    final secondSize = (second.width, second.height);
    expect(secondSize, isNot(firstSize));
    await _waitForImage(
      tester,
      (image) async => (image.width, image.height) == secondSize,
    );
  });
}
