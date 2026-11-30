import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/features/extract/extract_controller.dart';
import 'package:pigmento/features/extract/photo_loupe.dart';
import 'package:pigmento/features/extract/photo_view.dart';

import '../helpers/collection_harness.dart';
import '../helpers/extract_harness.dart';

ExtractState _state(ProviderContainer c) => c.read(extractControllerProvider);

final _photo = find.byKey(const ValueKey('extract-photo'));
final _loupe = find.byKey(const ValueKey('photo-loupe'));

Future<ProviderContainer> _withPhoto(WidgetTester tester) async {
  final f = ExtractFakes(files: {'town': fixtureBytes('town')});
  final c = await pumpExtract(tester, memoryDatabase(), f, width: 400);
  f.source.nextPick = 'town';
  await act(tester, c, () => tester.tap(find.text('Gallery').first));
  return c;
}

/// Global position of the normalised photo spot ([x], [y]).
Offset _at(WidgetTester tester, double x, double y) {
  final r = tester.getRect(_photo);
  return Offset(r.left + x * r.width, r.top + y * r.height);
}

/// Starts holding at ([x], [y]) until the magnifier shows and the
/// full-resolution pixels have loaded.
Future<TestGesture> _hold(WidgetTester tester, double x, double y) async {
  final g = await tester.startGesture(_at(tester, x, y));
  await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pump();
  return g;
}

void main() {
  group('loupeCenterFor', () {
    const bounds = Rect.fromLTWH(0, 24, 400, 776);

    test('sits above the finger, clear of it', () {
      final c = loupeCenterFor(const Offset(200, 400), bounds);
      expect(c.dx, 200);
      expect(c.dy + loupeSize / 2, lessThanOrEqualTo(400 - loupeFingerGap));
    });

    test('goes below the finger near the top', () {
      final c = loupeCenterFor(const Offset(200, 60), bounds);
      expect(c.dy - loupeSize / 2, greaterThanOrEqualTo(60 + loupeFingerGap));
    });

    test('stays on screen at the side edges', () {
      final left = loupeCenterFor(const Offset(2, 400), bounds);
      final right = loupeCenterFor(const Offset(399, 400), bounds);
      expect(left.dx - loupeSize / 2, greaterThanOrEqualTo(0));
      expect(right.dx + loupeSize / 2, lessThanOrEqualTo(400));
    });
  });

  testWidgets('holding shows the magnifier clear of the finger; releasing '
      'adds the exact colour its ring shows', (tester) async {
    final c = await _withPhoto(tester);
    final controller = c.read(extractControllerProvider.notifier);
    final lockedBefore = _state(c).settings.locked.length;
    expect(_loupe, findsNothing);

    final g = await _hold(tester, 0.3, 0.6);
    expect(_loupe, findsOneWidget);
    // Move to the spot actually picked.
    await g.moveTo(_at(tester, 0.62, 0.41));
    await tester.pump();

    final finger = _at(tester, 0.62, 0.41);
    final loupeRect = tester.getRect(_loupe);
    expect(loupeRect.contains(finger), isFalse);
    expect(loupeRect.bottom, lessThanOrEqualTo(finger.dy));

    final loupe = tester.widget<PhotoLoupe>(find.byType(PhotoLoupe));
    final pixels = (await tester.runAsync(
      () => readPixels(_state(c).photo!.display),
    ))!;
    final expected = controller.colorAt(0.62, 0.41, fine: pixels)!;
    expect(loupe.ringColor, colorOfOkLab(expected));

    await g.up();
    await act(tester, c);
    expect(_loupe, findsNothing);
    final locked = _state(c).settings.locked;
    expect(locked, hasLength(lockedBefore + 1));
    expect(sameLab(locked.last, expected), isTrue);
  });

  testWidgets('releasing off the photo cancels', (tester) async {
    final c = await _withPhoto(tester);
    final before = _state(c).settings.locked.length;
    final g = await _hold(tester, 0.5, 0.5);
    final rect = tester.getRect(_photo);
    await g.moveTo(Offset(rect.center.dx, rect.bottom + 40));
    await tester.pump();
    await g.up();
    await act(tester, c);
    expect(_loupe, findsNothing);
    expect(_state(c).settings.locked, hasLength(before));
  });

  testWidgets('a plain tap still adds a colour without the magnifier', (
    tester,
  ) async {
    final c = await _withPhoto(tester);
    final before = _state(c).settings.locked.length;
    await act(tester, c, () => tester.tapAt(_at(tester, 0.5, 0.5)));
    expect(_loupe, findsNothing);
    expect(_state(c).settings.locked, hasLength(before + 1));
  });

  testWidgets('the magnifier also aims the white-balance spot', (tester) async {
    final c = await _withPhoto(tester);
    c.read(extractControllerProvider.notifier).setPickingWhiteBalance(true);
    await tester.pump();
    final g = await _hold(tester, 0.2, 0.7);
    expect(_loupe, findsOneWidget);
    // No colour is added in this mode, so the ring is neutral.
    expect(
      tester.widget<PhotoLoupe>(find.byType(PhotoLoupe)).ringColor,
      isNull,
    );
    await g.up();
    await act(tester, c);
    final wb = _state(c).settings.whiteBalance!;
    expect(wb.$1, closeTo(0.2, 0.01));
    expect(wb.$2, closeTo(0.7, 0.01));
    expect(_state(c).pickingWhiteBalance, isFalse);
  });
}
