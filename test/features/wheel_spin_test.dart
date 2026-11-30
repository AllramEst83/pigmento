import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/core/color/oklab.dart' show normalizeHue;
import 'package:pigmento/core/model/color_system.dart';
import 'package:pigmento/core/wheel/hue_family.dart';
import 'package:pigmento/core/wheel/wheel_layout.dart';
import 'package:pigmento/data/collection/collection_repository.dart';
import 'package:pigmento/data/settings/settings_repository.dart';
import 'package:pigmento/features/settings/settings_screen.dart';
import 'package:pigmento/features/wheel/wheel_controller.dart';
import 'package:pigmento/features/wheel/wheel_geometry.dart';
import 'package:pigmento/features/wheel/wheel_haptics.dart';
import 'package:pigmento/features/wheel/wheel_screen.dart';
import 'package:pigmento/features/wheel/wheel_spin.dart';

import '../helpers/collection_harness.dart';
import '../helpers/palettes.dart' show item;
import '../helpers/wheel_harness.dart';

const _square = ValueKey('wheel-square');

WheelLayout _layout(ProviderContainer c) => c.read(wheelLayoutProvider).value!;

double _rotation(ProviderContainer c) => c.read(wheelRotationProvider);

int _index(ProviderContainer c) => _layout(c).selectedIndex(_rotation(c))!;

Offset _centre(WidgetTester tester) => tester.getCenter(find.byKey(_square));

Offset _polar(Offset centre, double degrees, double distance) =>
    WheelGeometry.pointAt(centre, degrees, distance);

/// True when [rotation] is exactly a stop of [layout].
bool _onStop(WheelLayout layout, double rotation) {
  final i = layout.selectedIndex(rotation)!;
  return rotation == layout.rotationFor(i);
}

/// Pumps the wheel with recorded haptics.
Future<(ProviderContainer, RecordingHaptics)> _pump(WidgetTester tester) async {
  final haptics = RecordingHaptics();
  final c = await pumpWheel(
    tester,
    memoryDatabase(),
    overrides: [wheelHapticsProvider.overrideWithValue(haptics)],
  );
  return (c, haptics);
}

/// Puts a finger down at [angle] and moves it outwards past the pan slop
/// without changing its angle, so the drag is accepted with no rotation.
Future<TestGesture> _grab(
  WidgetTester tester,
  double angle, {
  double from = 80,
  double to = 170,
}) async {
  final centre = _centre(tester);
  final g = await tester.startGesture(_polar(centre, angle, from));
  await tester.pump(const Duration(milliseconds: 16));
  await g.moveTo(_polar(centre, angle, to));
  await tester.pump(const Duration(milliseconds: 16));
  return g;
}

/// Moves a grabbed finger round the centre from [from] by [by] degrees in
/// [steps] moves, [stepTime] apart.
Future<void> _turn(
  WidgetTester tester,
  TestGesture g, {
  required double from,
  required double by,
  int steps = 15,
  Duration stepTime = const Duration(milliseconds: 16),
  double distance = 170,
}) async {
  final centre = _centre(tester);
  for (var i = 1; i <= steps; i++) {
    await g.moveTo(_polar(centre, from + by * i / steps, distance));
    await tester.pump(stepTime);
  }
}

/// Where outer slot [index] is on screen now.
Offset _outerDotOnScreen(WidgetTester tester, ProviderContainer c, int i) {
  final size = tester.getSize(find.byKey(_square));
  final g = WheelGeometry(_layout(c), size);
  return tester.getTopLeft(find.byKey(_square)) +
      g.rotate(g.outerDot(i).centre, _rotation(c));
}

Offset _neutralDotOnScreen(WidgetTester tester, ProviderContainer c, int i) {
  final size = tester.getSize(find.byKey(_square));
  final g = WheelGeometry(_layout(c), size);
  // Neutral arcs never turn with the wheel.
  return tester.getTopLeft(find.byKey(_square)) + g.neutralDot(i).centre;
}

Future<void> _rotateTo(WidgetTester tester, ProviderContainer c, int i) async {
  c.read(wheelRotationProvider.notifier).set(_layout(c).rotationFor(i));
  await tester.pump();
}

/// Captures accessibility announcements.
List<String> _captureAnnouncements(WidgetTester tester) {
  final messages = <String>[];
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
    SystemChannels.accessibility,
    (message) async {
      if (message is Map && message['type'] == 'announce') {
        messages.add((message['data'] as Map)['message'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockDecodedMessageHandler<dynamic>(
          SystemChannels.accessibility,
          null,
        ),
  );
  return messages;
}

void _reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  group('TickThrottle', () {
    test('20 ticks in 100 ms let 4 through, 25 ms apart', () {
      var now = Duration.zero;
      final throttle = TickThrottle(clock: () => now);
      final passed = <Duration>[];
      for (var i = 0; i < 20; i++) {
        now = Duration(milliseconds: i * 5);
        if (throttle.tryTick()) passed.add(now);
      }
      expect(passed, [
        for (final ms in [0, 25, 50, 75]) Duration(milliseconds: ms),
      ]);
    });
  });

  group('WheelFlingSimulation', () {
    final layout = WheelLayout.build(
      palette: [
        for (var i = 0; i < 24; i++)
          // Any chromatic pencils will do; hue order sorts them.
          _hsvItem(i * 15.0),
      ],
    );

    test('ends exactly on a stop, without a jump at the hand-off', () {
      for (final v in [-1500.0, -300.0, -10.0, 0.0, 25.0, 700.0, 2400.0]) {
        final sim = WheelFlingSimulation(layout, 7.3, v);
        final turns = (sim.target - layout.rotationFor(sim.index)) / 360;
        expect(turns, closeTo(turns.roundToDouble(), 1e-9));
        if (sim.handOff > 0) {
          const e = 1e-6;
          expect(
            sim.x(sim.handOff - e),
            closeTo(sim.x(sim.handOff), 1e-3),
            reason: 'position continuous at $v',
          );
          expect(
            sim.dx(sim.handOff - e),
            closeTo(sim.dx(sim.handOff), 1e-2),
            reason: 'velocity continuous at $v',
          );
          expect(sim.dx(sim.handOff).abs(), closeTo(wheelSnapHandOffSpeed, 1));
        }
        var t = 0.0;
        while (!sim.isDone(t)) {
          t += 1 / 60;
          expect(t, lessThan(10));
        }
        expect(sim.x(t), closeTo(sim.target, 0.01));
      }
    });

    test('a slow release springs to the nearest stop', () {
      final r = layout.rotationFor(5) - layout.step * 0.3;
      final sim = WheelFlingSimulation(layout, r, 0);
      expect(sim.handOff, 0);
      expect(sim.index, 5);
    });
  });

  testWidgets('a drag tracks the finger 1:1 without re-recording the wheel', (
    tester,
  ) async {
    final (c, _) = await _pump(tester);
    final painter = wheelPainter(tester);
    final records = painter.recordCount;
    final start = _rotation(c);

    final g = await _grab(tester, 30);
    expect(_rotation(c), closeTo(start, 0.5));
    await _turn(tester, g, from: 30, by: 45);
    expect(_rotation(c) - start, closeTo(45, 0.5));
    expect(c.read(wheelMovingProvider), isTrue);

    // Back across 12 o'clock (the ±180° unwrap).
    await _turn(tester, g, from: 75, by: -120);
    expect(_rotation(c) - start, closeTo(-75, 0.5));

    expect(identical(wheelPainter(tester), painter), isTrue);
    expect(painter.recordCount, records);
    await tester.pump(const Duration(milliseconds: 200));
    await g.up();
    await tester.pumpAndSettle();
    expect(painter.recordCount, records);
  });

  testWidgets('a fling coasts and settles exactly on a stop, one settle tick', (
    tester,
  ) async {
    final (c, haptics) = await _pump(tester);
    final announcements = _captureAnnouncements(tester);
    final painter = wheelPainter(tester);
    final records = painter.recordCount;

    await tester.flingFrom(
      _polar(_centre(tester), 0, 150),
      const Offset(220, 0),
      2500,
    );
    // The drag has been applied; the fling has not run a frame yet.
    final released = _rotation(c);
    await tester.pump(const Duration(milliseconds: 100));
    expect(c.read(wheelMovingProvider), isTrue);
    await tester.pump(const Duration(milliseconds: 100));
    final midFling = _rotation(c);
    await tester.pumpAndSettle();

    final layout = _layout(c);
    final rotation = _rotation(c);
    expect(_onStop(layout, rotation), isTrue);
    expect(rotation, isNot(midFling));
    // A rightward flick at the top turns the wheel clockwise and coasts on
    // well past the release point (the result is normalised to one turn).
    final coasted = normalizeHue(rotation - released);
    expect(coasted, greaterThanOrEqualTo(2 * layout.step));
    expect(coasted, lessThan(180));
    final item = layout.outer[_index(c)].item;
    expect(c.read(wheelSelectionProvider)!.item.code, item.code);
    expect(find.text(item.code), findsOneWidget);
    expect(haptics.settles, 1);
    expect(haptics.events.last, 'settle');
    expect(haptics.slots, greaterThan(0));
    expect(c.read(wheelMovingProvider), isFalse);
    expect(announcements, [wheelAnnouncement(item)]);
    expect(painter.recordCount, records);
  });

  testWidgets('a slow release springs to the nearest stop', (tester) async {
    final (c, haptics) = await _pump(tester);
    final layout = _layout(c);
    final g = await _grab(tester, 20);
    await _turn(tester, g, from: 20, by: layout.step * 2.3, steps: 6);
    // Hold still so the release velocity is zero.
    await tester.pump(const Duration(milliseconds: 300));
    final held = _rotation(c);
    final nearest = layout.selectedIndex(held)!;
    await g.up();
    await tester.pumpAndSettle();
    expect(_index(c), nearest);
    expect(_rotation(c), layout.rotationFor(nearest));
    expect(haptics.settles, 1);
  });

  testWidgets('20 slots in 100 ms give at most 5 slot ticks', (tester) async {
    final (c, haptics) = await _pump(tester);
    final layout = _layout(c);
    final g = await _grab(tester, 10);
    await tester.pump(const Duration(milliseconds: 50));
    haptics.events.clear();
    final before = _index(c);
    await _turn(
      tester,
      g,
      from: 10,
      by: layout.step * 20,
      steps: 20,
      stepTime: const Duration(milliseconds: 5),
    );
    final passed = (before - _index(c)) % layout.outer.length;
    expect(passed, 20);
    expect(haptics.slots, lessThanOrEqualTo(5));
    expect(haptics.slots + haptics.families, greaterThan(0));
    await tester.pump(const Duration(milliseconds: 200));
    await g.up();
    await tester.pumpAndSettle();
  });

  testWidgets('crossing a hue family gives one family tick', (tester) async {
    final (c, haptics) = await _pump(tester);
    final layout = _layout(c);
    final outer = layout.outer;
    final i = [
      for (var k = 0; k < outer.length - 1; k++)
        if (outer[k].family == HueFamily.red &&
            outer[k + 1].family == HueFamily.orange)
          k,
    ].first;
    await _rotateTo(tester, c, i);

    final g = await _grab(tester, 40);
    haptics.events.clear();
    // Turning anticlockwise brings slot i + 1 under the pointer.
    await _turn(tester, g, from: 40, by: -layout.step * 0.8, steps: 4);
    expect(_index(c), i + 1);
    expect(haptics.families, 1);
    expect(haptics.slots, 0);
    await tester.pump(const Duration(milliseconds: 200));
    await g.up();
    await tester.pumpAndSettle();
    expect(haptics.families, 1);
    expect(haptics.settles, 1);
  });

  testWidgets('with haptics off a fling plays nothing', (tester) async {
    final (c, haptics) = await _pump(tester);
    await c.read(settingsRepositoryProvider).setHapticsEnabled(false);
    await tester.pumpAndSettle();
    await tester.flingFrom(
      _polar(_centre(tester), 0, 150),
      const Offset(220, 0),
      2500,
    );
    await tester.pumpAndSettle();
    expect(_onStop(_layout(c), _rotation(c)), isTrue);
    expect(haptics.events, isEmpty);
  });

  testWidgets('tapping a dot turns it to the pointer along the shortest arc '
      'in 300 ms', (tester) async {
    final (c, haptics) = await _pump(tester);
    final layout = _layout(c);
    final n = layout.outer.length;
    // A slot a quarter turn anticlockwise: the short way is clockwise.
    final k = n - n ~/ 4;
    final start = _rotation(c);
    await tester.tapAt(_outerDotOnScreen(tester, c, k));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final mid = _rotation(c);
    final turn = shortestTurn(start, layout.rotationFor(k));
    expect(turn, greaterThan(0));
    expect(mid, greaterThan(start));
    expect(mid, lessThan(start + turn));
    await tester.pump(const Duration(milliseconds: 140));
    expect(_rotation(c), isNot(layout.rotationFor(k)));
    await tester.pump(const Duration(milliseconds: 20));
    expect(_rotation(c), layout.rotationFor(k));
    expect(_index(c), k);
    expect(c.read(wheelMovingProvider), isFalse);
    expect(haptics.settles, 1);

    // A tap off every dot does nothing.
    final before = _rotation(c);
    await tester.tapAt(
      tester.getTopLeft(find.byKey(_square)) + const Offset(6, 6),
    );
    await tester.pumpAndSettle();
    expect(_rotation(c), before);
    expect(haptics.settles, 1);
  });

  testWidgets('tapping a neutral selects it until the next rotation', (
    tester,
  ) async {
    final (c, _) = await _pump(tester);
    final announcements = _captureAnnouncements(tester);
    final layout = _layout(c);
    final rotation = _rotation(c);
    await tester.tapAt(_neutralDotOnScreen(tester, c, 2));
    await tester.pumpAndSettle();
    final neutral = layout.neutrals[2];
    expect(c.read(wheelSelectionProvider), same(neutral));
    expect(find.text(neutral.item.code), findsOneWidget);
    expect(_rotation(c), rotation);
    expect(announcements, [wheelAnnouncement(neutral.item)]);

    await tester.tap(find.byKey(const ValueKey('wheel-next')));
    await tester.pumpAndSettle();
    expect(c.read(wheelNeutralSelectionProvider), isNull);
    expect(c.read(wheelSelectionProvider), same(layout.outer[1]));
  });

  testWidgets('arrow keys and buttons move one slot, wrapping', (tester) async {
    final (c, _) = await _pump(tester);
    final n = _layout(c).outer.length;
    // Focus the wheel by tapping off every dot.
    await tester.tapAt(
      tester.getTopLeft(find.byKey(_square)) + const Offset(6, 6),
    );
    await tester.pumpAndSettle();
    expect(_index(c), 0);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump(const Duration(milliseconds: 150));
    expect(c.read(wheelMovingProvider), isTrue);
    await tester.pumpAndSettle();
    expect(_index(c), 1);
    expect(_rotation(c), _layout(c).rotationFor(1));

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(_index(c), n - 1);
    expect(_rotation(c), _layout(c).rotationFor(n - 1));

    await tester.tap(find.byKey(const ValueKey('wheel-next')));
    await tester.pumpAndSettle();
    expect(_index(c), 0);
    await tester.tap(find.byKey(const ValueKey('wheel-next')));
    await tester.pumpAndSettle();
    expect(_index(c), 1);
    await tester.tap(find.byKey(const ValueKey('wheel-previous')));
    await tester.pumpAndSettle();
    expect(_index(c), 0);

    // Two quick presses move two slots.
    await tester.tap(find.byKey(const ValueKey('wheel-next')));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const ValueKey('wheel-next')));
    await tester.pumpAndSettle();
    expect(_index(c), 2);
  });

  testWidgets('buttons are at least 48 dp', (tester) async {
    await _pump(tester);
    for (final key in ['wheel-next', 'wheel-previous']) {
      final size = tester.getSize(find.byKey(ValueKey(key)));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('semantic increase and decrease turn the wheel and announce', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final (c, _) = await _pump(tester);
    final announcements = _captureAnnouncements(tester);
    final node = tester.getSemantics(
      find.byKey(const ValueKey('wheel-semantics')),
    );
    final n = _layout(c).outer.length;
    expect(
      node.getSemanticsData().increasedValue,
      wheelAnnouncement(_layout(c).outer[1].item),
    );
    expect(
      node.getSemanticsData().decreasedValue,
      wheelAnnouncement(_layout(c).outer[n - 1].item),
    );
    expect(node.getSemanticsData().hasAction(SemanticsAction.increase), isTrue);
    expect(node.getSemanticsData().hasAction(SemanticsAction.decrease), isTrue);
    final owner = node.owner!;

    owner.performAction(node.id, SemanticsAction.increase);
    await tester.pumpAndSettle();
    final first = _layout(c).outer[1].item;
    expect(_index(c), 1);
    expect(announcements, [wheelAnnouncement(first)]);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('wheel-semantics'))).value,
      wheelAnnouncement(first),
    );

    owner.performAction(node.id, SemanticsAction.decrease);
    await tester.pumpAndSettle();
    expect(_index(c), 0);
    expect(announcements.last, wheelAnnouncement(_layout(c).outer[0].item));
    handle.dispose();
  });

  testWidgets('reduced motion: taps, keys and release jump; drag tracks', (
    tester,
  ) async {
    _reduceMotion(tester);
    final (c, haptics) = await _pump(tester);
    final layout = _layout(c);

    await tester.tapAt(_outerDotOnScreen(tester, c, 9));
    await tester.pump();
    expect(_rotation(c), layout.rotationFor(9));
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(_rotation(c), layout.rotationFor(10));

    final start = _rotation(c);
    final g = await _grab(tester, 30);
    await _turn(tester, g, from: 30, by: 33);
    expect(_rotation(c) - start, closeTo(33, 0.5));
    final held = _rotation(c);
    // A fast release still jumps straight to the nearest stop.
    await g.moveTo(_polar(_centre(tester), 70, 170));
    await g.up();
    await tester.pump();
    final nearest = layout.selectedIndex(_rotation(c))!;
    expect(_rotation(c), layout.rotationFor(nearest));
    expect(held, isNot(_rotation(c)));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(haptics.settles, 3);
  });

  testWidgets('touching down during a fling stops it; the drag continues', (
    tester,
  ) async {
    final (c, _) = await _pump(tester);
    await tester.flingFrom(
      _polar(_centre(tester), 0, 150),
      const Offset(220, 0),
      2500,
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(c.read(wheelMovingProvider), isTrue);

    final centre = _centre(tester);
    final g = await tester.startGesture(_polar(centre, 200, 80));
    await tester.pump(const Duration(milliseconds: 16));
    final stopped = _rotation(c);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_rotation(c), stopped);

    await g.moveTo(_polar(centre, 200, 170));
    await tester.pump(const Duration(milliseconds: 16));
    expect(_rotation(c), closeTo(stopped, 0.5));
    await _turn(tester, g, from: 200, by: 20);
    expect(_rotation(c), closeTo(stopped + 20, 0.5));
    await tester.pump(const Duration(milliseconds: 200));
    await g.up();
    await tester.pumpAndSettle();
    expect(_onStop(_layout(c), _rotation(c)), isTrue);
  });

  testWidgets('a tap that interrupts a fling between stops snaps it', (
    tester,
  ) async {
    final (c, _) = await _pump(tester);
    await tester.flingFrom(
      _polar(_centre(tester), 0, 150),
      const Offset(220, 0),
      2500,
    );
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tapAt(
      tester.getTopLeft(find.byKey(_square)) + const Offset(6, 6),
    );
    await tester.pumpAndSettle();
    expect(_onStop(_layout(c), _rotation(c)), isTrue);
    expect(c.read(wheelMovingProvider), isFalse);
  });

  testWidgets('a layout change mid-fling stops the motion and keeps the '
      'selection', (tester) async {
    final (c, haptics) = await _pump(tester);
    await tester.flingFrom(
      _polar(_centre(tester), 0, 150),
      const Offset(220, 0),
      2500,
    );
    await tester.pump(const Duration(milliseconds: 150));
    final code = c.read(wheelSelectionProvider)!.item.code;
    c.read(wheelGroupingProvider.notifier).set(WheelGrouping.penOrder);
    await tester.pumpAndSettle();

    final layout = _layout(c);
    expect(c.read(wheelSelectionProvider)!.item.code, code);
    expect(_rotation(c), layout.rotationFor(layout.indexOfCode(code)!));
    expect(c.read(wheelMovingProvider), isFalse);
    expect(haptics.settles, 0);
  });

  testWidgets('tapping the outer dot under the pointer ends a neutral '
      'selection', (tester) async {
    final (c, _) = await _pump(tester);
    final announcements = _captureAnnouncements(tester);
    await tester.tapAt(_neutralDotOnScreen(tester, c, 1));
    await tester.pumpAndSettle();
    expect(c.read(wheelNeutralSelectionProvider), isNotNull);

    final rotation = _rotation(c);
    await tester.tapAt(_outerDotOnScreen(tester, c, _index(c)));
    await tester.pumpAndSettle();
    expect(_rotation(c), rotation);
    expect(c.read(wheelNeutralSelectionProvider), isNull);
    final outer = _layout(c).outer[_index(c)];
    expect(c.read(wheelSelectionProvider), same(outer));
    expect(announcements.last, wheelAnnouncement(outer.item));
  });

  testWidgets('tapping a neutral mid-fling snaps silently and announces only '
      'the neutral', (tester) async {
    final (c, haptics) = await _pump(tester);
    final announcements = _captureAnnouncements(tester);
    await tester.flingFrom(
      _polar(_centre(tester), 0, 150),
      const Offset(220, 0),
      2500,
    );
    await tester.pump(const Duration(milliseconds: 120));
    haptics.events.clear();
    final neutral = _layout(c).neutrals[3];
    await tester.tapAt(_neutralDotOnScreen(tester, c, 3));
    await tester.pumpAndSettle();
    expect(c.read(wheelSelectionProvider), same(neutral));
    expect(_onStop(_layout(c), _rotation(c)), isTrue);
    expect(announcements, [wheelAnnouncement(neutral.item)]);
    expect(haptics.settles, 0);
    expect(c.read(wheelMovingProvider), isFalse);
  });

  testWidgets('a layout change ends a neutral selection', (tester) async {
    final (c, _) = await _pump(tester);
    await tester.tapAt(_neutralDotOnScreen(tester, c, 0));
    await tester.pumpAndSettle();
    expect(c.read(wheelNeutralSelectionProvider), isNotNull);
    c.read(wheelGroupingProvider.notifier).set(WheelGrouping.penOrder);
    await tester.pumpAndSettle();
    expect(c.read(wheelNeutralSelectionProvider), isNull);
    final layout = _layout(c);
    expect(
      c.read(wheelSelectionProvider),
      same(layout.outer[layout.selectedIndex(_rotation(c))!]),
    );
  });

  testWidgets('a drag starting at the centre does not jump', (tester) async {
    final (c, _) = await _pump(tester);
    final start = _rotation(c);
    final centre = _centre(tester);
    final g = await tester.startGesture(centre + const Offset(2, 1));
    await tester.pump(const Duration(milliseconds: 16));
    await g.moveTo(_polar(centre, 135, 170));
    await tester.pump(const Duration(milliseconds: 16));
    expect(_rotation(c), closeTo(start, 0.5));
    await _turn(tester, g, from: 135, by: 20);
    expect(_rotation(c), closeTo(start + 20, 0.5));
    await tester.pump(const Duration(milliseconds: 200));
    await g.up();
    await tester.pumpAndSettle();
  });

  testWidgets('removing the wheel mid-fling leaves it on a stop, not moving', (
    tester,
  ) async {
    final db = memoryDatabase();
    final haptics = RecordingHaptics();
    setTestView(tester, 400, height: 800);
    await tester.runAsync(() async {
      await CollectionRepository(
        db,
        testSystems(),
      ).setBase(supracolorId, 'box-80');
    });
    addTearDown(() => tearDownApp(tester, db));
    final show = ValueNotifier(true);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...collectionOverrides(db, testSystems()),
          wheelHapticsProvider.overrideWithValue(haptics),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: show,
              builder: (_, on, _) =>
                  on ? const WheelScreen() : const SizedBox(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final c = ProviderScope.containerOf(
      tester.element(find.byType(WheelScreen)),
    );
    await tester.flingFrom(
      _polar(_centre(tester), 0, 150),
      const Offset(220, 0),
      2500,
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(c.read(wheelMovingProvider), isTrue);
    show.value = false;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(c.read(wheelMovingProvider), isFalse);
    expect(_onStop(_layout(c), _rotation(c)), isTrue);
  });

  testWidgets('the focused wheel shows a focus ring', (tester) async {
    await _pump(tester);
    expect(find.byKey(const ValueKey('wheel-focus-ring')), findsNothing);
    await tester.tapAt(
      tester.getTopLeft(find.byKey(_square)) + const Offset(6, 6),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('wheel-focus-ring')), findsOneWidget);
  });

  testWidgets('Settings: the haptics switch persists the choice', (
    tester,
  ) async {
    final db = memoryDatabase();
    setTestView(tester, 400, height: 800);
    addTearDown(() => tearDownApp(tester, db));
    await tester.pumpWidget(
      ProviderScope(
        overrides: collectionOverrides(db, testSystems()),
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    final c = ProviderScope.containerOf(
      tester.element(find.byType(SettingsScreen)),
    );
    final switchTile = find.byKey(const ValueKey('haptics-switch'));
    expect(tester.widget<SwitchListTile>(switchTile).value, isTrue);
    await tester.tap(switchTile);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(switchTile).value, isFalse);
    expect(c.read(hapticsEnabledProvider).value, isFalse);
  });
}

/// A saturated pencil at OKLCH-ish hue [degrees] (via HSV), for layouts.
ColorItem _hsvItem(double degrees) {
  final c = HSVColor.fromAHSV(1, degrees, 0.8, 0.9).toColor();
  final hex =
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  return item('H${degrees.toInt()}', hex);
}
