import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/color/oklab.dart' show normalizeHue;
import '../../core/wheel/wheel_layout.dart';
import 'wheel_geometry.dart';
import 'wheel_haptics.dart';

/// Duration of a tap, button, key or semantic rotation.
const Duration wheelStepDuration = Duration(milliseconds: 300);

/// Friction drag coefficient of a fling: the velocity keeps this fraction
/// of itself each second.
const double wheelFlingDrag = 0.05;

/// Speed, in degrees per second, below which a fling hands off to the snap
/// spring.
const double wheelSnapHandOffSpeed = 60;

/// Fastest fling, in degrees per second.
const double wheelMaxFlingSpeed = 2400;

/// The critically damped snap spring.
final SpringDescription wheelSnapSpring = SpringDescription.withDampingRatio(
  mass: 1,
  stiffness: 180,
  ratio: 1,
);

/// Pointer positions this close to the wheel centre are ignored by a drag:
/// their angle is too unstable to track.
const double _deadZone = 8;

/// The signed shortest turn, in (-180, 180], from [from] to [to] degrees.
double shortestTurn(double from, double to) {
  final d = normalizeHue(to - from);
  return d > 180 ? d - 360 : d;
}

/// The stop of [layout] nearest [rotation], in the same turn as [rotation]
/// (so the result is within half a slot of it), and its slot index.
(int, double) nearestStop(WheelLayout layout, double rotation) {
  final index = layout.selectedIndex(rotation)!;
  return (index, rotation + shortestTurn(rotation, layout.rotationFor(index)));
}

/// A fling: friction until the speed drops below [wheelSnapHandOffSpeed],
/// then a critically damped spring carrying the same position and velocity
/// to the stop nearest where the friction alone would have ended.
class WheelFlingSimulation extends Simulation {
  factory WheelFlingSimulation(
    WheelLayout layout,
    double start,
    double velocity,
  ) {
    final friction = FrictionSimulation(wheelFlingDrag, start, velocity);
    final speed = velocity.abs();
    final handOff = speed <= wheelSnapHandOffSpeed
        ? 0.0
        : math.log(wheelSnapHandOffSpeed / speed) / math.log(wheelFlingDrag);
    final (index, target) = nearestStop(layout, friction.finalX);
    final spring = SpringSimulation(
      wheelSnapSpring,
      friction.x(handOff),
      target,
      friction.dx(handOff),
      tolerance: const Tolerance(distance: 0.01, velocity: 0.5),
    );
    return WheelFlingSimulation._(friction, spring, handOff, index, target);
  }

  WheelFlingSimulation._(
    this._friction,
    this._spring,
    this.handOff,
    this.index,
    this.target,
  );

  final FrictionSimulation _friction;
  final SpringSimulation _spring;

  /// Seconds of friction before the spring takes over.
  final double handOff;

  /// The slot the fling ends on.
  final int index;

  /// The unbounded rotation the fling ends at.
  final double target;

  @override
  double x(double time) =>
      time < handOff ? _friction.x(time) : _spring.x(time - handOff);

  @override
  double dx(double time) =>
      time < handOff ? _friction.dx(time) : _spring.dx(time - handOff);

  @override
  bool isDone(double time) => time >= handOff && _spring.isDone(time - handOff);
}

/// Drives the wheel rotation: drags, flings, snaps and slot-by-slot turns,
/// plus the haptic ticks and settle callback that go with them.
///
/// The controller value is unbounded rotation in degrees, so no wrapping is
/// needed during motion; every motion ends at exactly
/// [WheelLayout.rotationFor] of its slot.
class WheelSpin {
  WheelSpin({
    required TickerProvider vsync,
    required this.readLayout,
    required this.readRotation,
    required this.writeRotation,
    required this.setMoving,
    required this.haptics,
    required this.reduceMotion,
    this.onSettled,
    bool Function()? alive,
    Duration Function()? clock,
  }) : alive = alive ?? _always,
       _throttle = TickThrottle(clock: clock ?? _frameClock) {
    _controller = AnimationController.unbounded(vsync: vsync)
      ..addListener(_onTick)
      ..addStatusListener(_onStatus);
  }

  static bool _always() => true;

  /// False once the providers can no longer be written.
  final bool Function() alive;

  static Duration _frameClock() =>
      SchedulerBinding.instance.currentSystemFrameTimeStamp;

  /// The current layout, or null while loading.
  final WheelLayout? Function() readLayout;
  final double Function() readRotation;

  /// Writes the rotation (through `WheelRotationNotifier.set`).
  final void Function(double degrees) writeRotation;
  final void Function(bool moving) setMoving;

  /// The haptics to play, or null when they are turned off.
  final WheelHaptics? Function() haptics;

  /// True when animations are disabled.
  final bool Function() reduceMotion;

  /// Called with the outer slot each motion settles on.
  final void Function(WheelSlot slot)? onSettled;

  late final AnimationController _controller;
  final TickThrottle _throttle;

  /// The layout the current motion runs on.
  WheelLayout? _layout;
  int? _lastIndex;
  bool _moving = false;
  bool _silent = false;

  /// The slot the running animation ends on.
  int? _pending;

  bool _dragging = false;
  double _dragRotation = 0;
  double _lastDragAngle = 0;

  /// False until the drag has a point outside the dead zone to measure
  /// angles from.
  bool _angleSeeded = false;
  Offset _lastDragPoint = Offset.zero;

  /// True while dragged or animated.
  bool get isMoving => _moving;

  /// True while an animation runs.
  bool get isAnimating => _controller.isAnimating;

  /// Releases the controller. If the wheel was moving, it is then left on
  /// the nearest stop and marked not moving, in a microtask, since
  /// providers cannot be written while the widget tree is being torn down.
  void dispose() {
    final wasMoving = _moving || _controller.isAnimating;
    final layout = _layout;
    _controller.dispose();
    if (!wasMoving) return;
    scheduleMicrotask(() {
      if (!alive()) return;
      final now = readLayout();
      if (now != null && now.outer.isNotEmpty && identical(now, layout)) {
        writeRotation(now.rotationFor(nearestStop(now, readRotation()).$1));
      }
      setMoving(false);
    });
  }

  // Motion bookkeeping.

  bool _begin() {
    final layout = readLayout();
    if (layout == null || layout.outer.isEmpty) return false;
    _layout = layout;
    final r = readRotation();
    _lastIndex = layout.selectedIndex(r);
    _sync(r);
    if (!_moving) {
      _moving = true;
      setMoving(true);
    }
    return true;
  }

  void _sync(double rotation) {
    _silent = true;
    _controller.value = rotation;
    _silent = false;
  }

  void _end() {
    _pending = null;
    _dragging = false;
    if (_moving) {
      _moving = false;
      setMoving(false);
    }
  }

  /// Writes [rotation] unless the layout changed under the motion, and
  /// plays the slot and family ticks.
  void _apply(double rotation) {
    final layout = readLayout();
    if (!identical(layout, _layout)) {
      layoutChanged();
      return;
    }
    writeRotation(rotation);
    final index = layout!.selectedIndex(rotation);
    if (index == null || index == _lastIndex) return;
    final previous = _lastIndex;
    _lastIndex = index;
    final h = haptics();
    if (h == null) return;
    if (!_throttle.tryTick()) return;
    if (previous != null &&
        layout.outer[previous].family != layout.outer[index].family) {
      h.familyTick();
    } else {
      h.slotTick();
    }
  }

  /// Ends the motion on slot [index]. A [silent] settle plays no tick and
  /// does not call [onSettled].
  void _settle(int index, {bool silent = false}) {
    final layout = _layout!;
    final slot = layout.outer[index];
    _lastIndex = index;
    _controller.stop();
    writeRotation(layout.rotationFor(index));
    _sync(layout.rotationFor(index));
    _end();
    if (silent) return;
    final h = haptics();
    if (h != null) {
      h.settleTick();
      _throttle.note();
    }
    onSettled?.call(slot);
  }

  void _onTick() {
    if (_silent || _pending == null) return;
    _apply(_controller.value);
  }

  void _onStatus(AnimationStatus status) {
    if (status.isAnimating) return;
    final index = _pending;
    if (index == null) return;
    if (!identical(readLayout(), _layout)) {
      layoutChanged();
      return;
    }
    _settle(index);
  }

  /// Stops any motion where it is: the layout changed, and the rotation
  /// provider's selection-keeping rule now owns the angle.
  void layoutChanged() {
    if (!_moving && !_controller.isAnimating) return;
    _controller.stop();
    _end();
  }

  // Drags.

  /// A pointer touched the wheel: a running animation stops at the current
  /// angle.
  void touchDown() {
    if (!_controller.isAnimating) return;
    _controller.stop();
    _pending = null;
  }

  /// The pointer went up without dragging (a tap): an interrupted wheel
  /// snaps to the nearest stop, unless something else already moves it.
  void touchCancel() {
    if (_controller.isAnimating || _dragging) return;
    snapToNearest();
  }

  void dragStart(Offset point, WheelGeometry geometry) {
    _controller.stop();
    _pending = null;
    if (!_begin()) return;
    _dragging = true;
    _dragRotation = readRotation();
    _lastDragPoint = point;
    _angleSeeded = (point - geometry.centre).distance >= _deadZone;
    if (_angleSeeded) _lastDragAngle = geometry.angleOf(point);
  }

  /// Follows the finger's angle around the centre 1:1.
  void dragUpdate(Offset point, WheelGeometry geometry) {
    if (!_dragging) return;
    if ((point - geometry.centre).distance < _deadZone) return;
    final angle = geometry.angleOf(point);
    _lastDragPoint = point;
    if (!_angleSeeded) {
      // The drag began near the centre: measure from here.
      _angleSeeded = true;
      _lastDragAngle = angle;
      return;
    }
    _dragRotation += shortestTurn(_lastDragAngle, angle);
    _lastDragAngle = angle;
    _apply(_dragRotation);
    // A layout change during the drag ends it.
    if (!_moving) _dragging = false;
  }

  /// Releases the drag with the finger's [velocity] in pixels per second.
  void dragEnd(Offset velocity, WheelGeometry geometry) {
    if (!_dragging) return;
    _dragging = false;
    final v = _lastDragPoint - geometry.centre;
    final r2 = v.distanceSquared;
    final degreesPerSecond = r2 < _deadZone * _deadZone
        ? 0.0
        : (v.dx * velocity.dy - v.dy * velocity.dx) / r2 * 180 / math.pi;
    release(degreesPerSecond.clamp(-wheelMaxFlingSpeed, wheelMaxFlingSpeed));
  }

  /// Lets go of the wheel at [degreesPerSecond]: a friction fling that eases
  /// into a snap, or with reduced motion a jump to the nearest stop.
  void release(double degreesPerSecond) {
    final layout = _layout;
    if (layout == null || !identical(readLayout(), layout)) {
      _end();
      return;
    }
    final rotation = readRotation();
    if (reduceMotion()) {
      _settle(nearestStop(layout, rotation).$1);
      return;
    }
    _sync(rotation);
    final sim = WheelFlingSimulation(layout, rotation, degreesPerSecond);
    _pending = sim.index;
    _controller.animateWith(sim);
  }

  // Slot-by-slot turns.

  /// Turns outer slot [index] under the pointer along the shortest arc in
  /// [wheelStepDuration] with ease-out, or instantly with reduced motion.
  void animateToIndex(int index) {
    _controller.stop();
    _pending = null;
    _dragging = false;
    if (!_begin()) return;
    final layout = _layout!;
    final rotation = readRotation();
    final turn = shortestTurn(rotation, layout.rotationFor(index));
    if (reduceMotion() || turn.abs() < 1e-9) {
      _settle(index);
      return;
    }
    _pending = index;
    _controller.animateTo(
      rotation + turn,
      duration: wheelStepDuration,
      curve: Curves.easeOut,
    );
  }

  /// The slot the wheel is heading for: the running animation's target,
  /// else the slot under the pointer.
  int? get _currentIndex {
    final layout = readLayout();
    if (layout == null || layout.outer.isEmpty) return null;
    if (_pending != null && identical(layout, _layout)) return _pending;
    return layout.selectedIndex(readRotation());
  }

  /// Brings the next slot clockwise round the ring under the pointer,
  /// wrapping at the end.
  void next() => _step(1);

  /// Brings the previous slot under the pointer, wrapping at the start.
  void previous() => _step(-1);

  void _step(int by) {
    final index = _currentIndex;
    if (index == null) return;
    final n = readLayout()!.outer.length;
    animateToIndex((index + by) % n);
  }

  /// Moves an off-stop wheel to the nearest stop (animated unless
  /// [jump] or reduced motion). Does nothing when it is already on one.
  ///
  /// A [silent] jump plays no tick and does not call [onSettled].
  void snapToNearest({bool jump = false, bool silent = false}) {
    final layout = readLayout();
    if (layout == null || layout.outer.isEmpty) return;
    final rotation = readRotation();
    final (index, stop) = nearestStop(layout, rotation);
    if ((stop - rotation).abs() < 1e-9) {
      _end();
      return;
    }
    if (jump) {
      _controller.stop();
      _pending = null;
      if (_begin()) _settle(index, silent: silent);
      return;
    }
    animateToIndex(index);
  }
}
