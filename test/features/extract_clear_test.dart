import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/features/extract/extract_clear.dart';
import 'package:pigmento/features/extract/extract_controller.dart';

import '../helpers/collection_harness.dart';
import '../helpers/extract_harness.dart';

ExtractState _state(ProviderContainer c) => c.read(extractControllerProvider);

ExtractFakes _fakes() => ExtractFakes(
  files: {
    'town': fixtureBytes('town'),
    'cliff': fixtureBytes('cliff_side_sea'),
  },
);

Future<void> _pickGallery(
  WidgetTester tester,
  ProviderContainer c,
  ExtractFakes f,
  String path,
) async {
  f.source.nextPick = path;
  await act(tester, c, () => tester.tap(find.text('Gallery').first));
}

/// Taps in the fake-async zone (so the snackbar's timer is a fake one),
/// then lets the store writes finish.
Future<void> _tapThenSettle(
  WidgetTester tester,
  ProviderContainer c,
  Finder finder,
) async {
  await tester.tap(finder);
  await tester.pump();
  await act(tester, c);
}

final _clear = find.byKey(const ValueKey('extract-clear'));

void main() {
  for (final (width, kind) in [
    (400.0, 'compact'),
    (700.0, 'medium'),
    (1000.0, 'expanded'),
  ]) {
    testWidgets('$kind: Clear returns to the empty state and deletes the '
        'stored extract', (tester) async {
      final f = _fakes();
      final c = await pumpExtract(tester, memoryDatabase(), f, width: width);
      await _pickGallery(tester, c, f, 'town');
      expect(f.store.photo, isNotNull);
      expect(tester.getSize(_clear).height, greaterThanOrEqualTo(48));

      await _tapThenSettle(tester, c, _clear);

      expect(_state(c).photo, isNull);
      expect(_state(c).result, isNull);
      expect(find.text('Match a photo to your pencils'), findsOneWidget);
      expect(find.text(clearedMessage), findsOneWidget);
      expect(f.store.photo, isNull);
      expect(f.store.settings, isNull);
    });
  }

  testWidgets('Undo brings the cleared extract back and stores it again', (
    tester,
  ) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f);
    await _pickGallery(tester, c, f, 'town');
    final result = _state(c).result;
    final stored = f.store.photo;

    await _tapThenSettle(tester, c, _clear);
    expect(_state(c).photo, isNull);

    await _tapThenSettle(tester, c, find.text('Undo'));
    expect(_state(c).photo, isNotNull);
    expect(_state(c).result, same(result));
    expect(f.store.photo, stored);
    expect(f.store.settings, isNotNull);
    expect(find.byKey(const ValueKey('extract-photo')), findsOneWidget);
  });

  testWidgets('a cleared extract does not reopen after a restart', (
    tester,
  ) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f);
    await _pickGallery(tester, c, f, 'town');
    await _tapThenSettle(tester, c, _clear);
    // The snackbar times out: the clear can no longer be undone.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(c.read(extractControllerProvider.notifier).canUndoClear, isFalse);

    // A fresh app on the same store.
    final f2 = ExtractFakes(store: f.store);
    final c2 = await pumpExtract(tester, memoryDatabase(), f2);
    expect(_state(c2).photo, isNull);
    expect(find.text('Match a photo to your pencils'), findsOneWidget);
  });

  testWidgets('clearing keeps preferences and never touches saved swatches', (
    tester,
  ) async {
    final db = memoryDatabase();
    final f = _fakes();
    final c = await pumpExtract(tester, db, f);
    await _pickGallery(tester, c, f, 'town');
    final controller = c.read(extractControllerProvider.notifier);
    controller.setCount(8);
    await act(tester, c);
    final swatchesBefore = await tester.runAsync(
      () => db.select(db.swatches).get(),
    );

    await _tapThenSettle(tester, c, _clear);

    expect(_state(c).settings.count, 8);
    expect(_state(c).settings.locked, isEmpty);
    final swatchesAfter = await tester.runAsync(
      () => db.select(db.swatches).get(),
    );
    expect(swatchesAfter, swatchesBefore);
  });

  testWidgets('a new photo after Clear replaces it and Undo does nothing', (
    tester,
  ) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f);
    await _pickGallery(tester, c, f, 'town');
    final controller = c.read(extractControllerProvider.notifier);
    await _tapThenSettle(tester, c, _clear);
    await _pickGallery(tester, c, f, 'cliff');
    final result = _state(c).result;
    expect(controller.canUndoClear, isFalse);
    controller.undoClear();
    expect(_state(c).result, same(result));
  });

  testWidgets('a second Clear after Undo can still be undone', (tester) async {
    final f = _fakes();
    final c = await pumpExtract(tester, memoryDatabase(), f);
    await _pickGallery(tester, c, f, 'town');
    await _tapThenSettle(tester, c, _clear);
    await _tapThenSettle(tester, c, find.text('Undo'));
    await _tapThenSettle(tester, c, _clear);
    // The first snackbar's close must not discard the second clear.
    await tester.pump(const Duration(milliseconds: 100));
    expect(c.read(extractControllerProvider.notifier).canUndoClear, isTrue);
    await _tapThenSettle(tester, c, find.text('Undo'));
    expect(_state(c).photo, isNotNull);
  });
}
