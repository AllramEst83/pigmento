# Motion and haptics

Motion explains position (where a sheet came from, which pencil moved to the pointer) and nothing else. Everything respects the system **Remove animations** setting (`MediaQuery.disableAnimations`) and the in-app **Haptics** switch.

## Durations and curves

| Token | Value | Use | Reduced motion |
| --- | --- | --- | --- |
| `duration-short` | 100 ms | state layers, chip toggle, focus ring | instant |
| `duration-medium` | 200 ms | sheet settle, segment swap, snackbar in, theme cross-fade | 100 ms fade only |
| `duration-long` | 300 ms | tap, button, key and screen-reader rotation (`wheelStepDuration` in `wheel_spin.dart`) | jump, no rotation |
| `duration-snap` | 180 ms | wheel settle after fling | jump to nearest pencil |
| `duration-shimmer` | 1200 ms/pass | extraction shimmer | static skeleton + "Extracting colours…" text |

Curves: `easing-standard` cubic(0.2, 0, 0, 1) by default; `easing-decelerate` for entering, `easing-accelerate` for leaving, `easing-snap` cubic(0.25, 1, 0.5, 1) for the wheel settle (no overshoot: an overshoot would pass the pointer over a neighbouring pencil and fire a false tick).

## The wheel's motion

- **Drag:** rotation follows the finger 1:1 (angle under the finger stays under the finger).
- **Fling** (unchanged, `wheel_spin.dart`): `FrictionSimulation` with `wheelFlingDrag` 0.05 until the speed drops below 60°/s, then a spring onto the stop nearest where friction alone would end; fling speed capped at 2400°/s.
- **Tap a pencil:** rotates the shortest way to the pointer in `wheelStepDuration` (300 ms).
- **Keyboard / buttons:** ← → and the Previous / Next buttons move one pencil (existing). Page Up/Down by hue family and Home to the first pen number are **[NEW]**.
- **Rendering:** one `CustomPainter` over cached geometry; rotation is a `Transform.rotate` of the cached picture. No per-dot shadow, blur or shader; the selection ring and labels are drawn in an upright overlay layer, not rotated text.
- **Reduced motion:** drag still works; fling and tap jump straight to the pencil; the readout cross-fades in 100 ms.

## Haptic vocabulary

Four events in `wheel_haptics.dart`, all suppressed when Settings → Haptics ("Ticks as the wheel turns") is off:

| Event | Call | When | Throttle |
| --- | --- | --- | --- |
| **Tick** | `selectionClick()` | a pencil crosses the pointer during drag or fling | `minTickGap` 25 ms (drop extras, never queue) |
| **Snap** | `lightImpact()` | the wheel settles on a pencil | once per settle |
| **Pick** | `mediumImpact()` | a long-press adds a pencil to Picks | once |
| **Family crossing** | today `lightImpact()`, the same as a snap; proposed `mediumImpact()` **[NEW]** so crossing a family feels different from settling (it never coincides with a pick) | the selection crosses a hue-family boundary | replaces the tick for that pencil |

Elsewhere: `selectionClick()` on slider steps (colour count, analogous angle) and segment changes; no haptics on ordinary button presses.
