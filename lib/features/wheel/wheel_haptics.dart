import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The haptic ticks the wheel plays. Injectable so tests can record them.
abstract interface class WheelHaptics {
  /// A pencil passed the pointer (light).
  void slotTick();

  /// The selection crossed into another hue family (stronger).
  void familyTick();

  /// A motion settled on a pencil (stronger).
  void settleTick();

  /// A pencil was long-pressed into the Picks tray.
  void pickTick();
}

/// Plays the ticks through the platform: [HapticFeedback.selectionClick] for
/// a slot, [HapticFeedback.mediumImpact] for a family crossing (so it feels
/// different from a settle), [HapticFeedback.lightImpact] for a settle.
class PlatformWheelHaptics implements WheelHaptics {
  const PlatformWheelHaptics();

  @override
  void slotTick() => HapticFeedback.selectionClick();

  @override
  void familyTick() => HapticFeedback.mediumImpact();

  @override
  void settleTick() => HapticFeedback.lightImpact();

  @override
  void pickTick() => HapticFeedback.mediumImpact();
}

final wheelHapticsProvider = Provider<WheelHaptics>(
  (ref) => const PlatformWheelHaptics(),
);

/// Shortest gap between two slot ticks.
const Duration minTickGap = Duration(milliseconds: 25);

/// Lets at most one tick through per [minGap], measured on [clock].
class TickThrottle {
  TickThrottle({required this.clock, this.minGap = minTickGap});

  /// The current time. Any monotonic clock works; the wheel uses the frame
  /// timestamp so tests run on fake time.
  final Duration Function() clock;
  final Duration minGap;

  Duration? _last;

  /// True (and the time is noted) when at least [minGap] has passed since
  /// the last tick let through.
  bool tryTick() {
    final now = clock();
    final last = _last;
    if (last != null && now - last < minGap) return false;
    _last = now;
    return true;
  }

  /// Notes a tick that bypassed the throttle, so the next one waits.
  void note() => _last = clock();
}
