---
title: 'Wheel interaction, haptics, accessibility and harmony overlay'
type: 'feature'
created: '2026-11-30'
status: 'ready-for-dev'
route: 'dispatch'
review_loop_iteration: 0
context:
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/wheel-browser.md'
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/harmonies.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The wheel from story 6 is drawn but can't be turned. CAP-6 needs it to spin smoothly, give haptic feedback, and work with a screen reader and a keyboard. CAP-5 needs harmonies shown on the wheel itself.

**Approach:**
- **Spinning:** an `AnimationController`-driven spin controller writes `WheelRotationNotifier.set()`. A drag tracks the finger, release hands off to a friction fling, and the fling eases into a snap with a spring.
- **Haptic ticks:** throttled ticks fire as pencils pass the pointer.
- **Other ways to rotate:** tap, buttons, arrow keys and semantic actions all animate to a slot.
- **Harmony overlay:** a separate painter inside the rotating layer draws it from the harmony engine.

## Boundaries & Constraints

**Always:**
- **Smooth motion:** rotation is continuous, never stepped.
  - A drag follows the finger's angle around the wheel centre 1:1.
  - Release starts a `FrictionSimulation` that hands off to a `SpringSimulation` carrying the current velocity, so there is no visible jump.
  - Every motion ends at exactly `rotationFor(i)` for some slot.
  - Tap, button, key and semantic rotation animate along the shortest arc in 300 ms with ease-out.
  - Use Flutter's built-in physics only; no new package.
- **Haptic ticks:**
  - `HapticFeedback.selectionClick` fires when the slot under the pointer changes, with at least 25 ms between ticks.
  - A stronger tick (`lightImpact`) fires when the snap settles and when the hue family changes.
  - Haptics go through an injectable interface so tests can record them.
- **Reduced motion** (`MediaQuery.disableAnimations`): drags still track the finger. A release jumps straight to the nearest slot with no fling, and tap, button and key rotation jump instantly.
- **Haptics setting:** a persisted Settings switch, on by default, added with a schema v2→v3 migration. When off, no haptics fire.
- **Rendering:**
  - The cached wheel picture is never re-recorded during motion.
  - The overlay repaints only when its harmony result changes, never during rotation.
- **Harmony overlay:**
  - The base is the current selection.
  - The palette is `activePaletteProvider` (owned pencils only) and the model comes from `wheelModelProvider`.
  - The overlay is drawn from the centre to each snapped pencil's dot, so it rotates with the wheel.
- **Accessibility:**
  - Touch targets are at least 48 dp.
  - The selection is announced after each settle.
  - The wheel's semantics expose increase and decrease actions.

**Never:**
- No long-press or swatch adding; that moves to story 10.
- No change to the layout maths or the grouping behaviour from story 6.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Drag | drag 45° around the centre | rotation changes by 45°, ±0.5° | N/A |
| Fling | fast release | coasts, then settles exactly on a slot stop; one settle tick | N/A |
| Slow release | release with near-zero velocity | springs to the nearest stop | N/A |
| Ticks | 20 slots pass the pointer in 100 ms | at most 5 `selectionClick` calls (≥ 25 ms apart) | N/A |
| Family crossing | the selection moves from a red slot to an orange slot | one `lightImpact` | N/A |
| Haptics off | setting off, then fling | no haptic calls | N/A |
| Tap outer dot | tap slot k | animates the shortest arc to `rotationFor(k)` in 300 ms | taps off any dot do nothing |
| Tap neutral | tap a neutral dot | it becomes the selection (centre and overlay base) until the next rotation | N/A |
| Keys and buttons | → / ← key, next / previous buttons | moves one slot clockwise / anticlockwise, animated | wraps at the ends |
| Semantics | increase / decrease action | as next / previous; announces "code name" after settling | N/A |
| Reduced motion | `disableAnimations` on | tap, keys and release jump with no animation; drag still tracks | N/A |
| Interrupt | touch down during a fling | the fling stops at the current angle; the drag continues from there | N/A |
| Layout change mid-motion | palette or grouping changes during a fling | the motion stops; story 6's selection-keeping rule applies | N/A |
| Overlay | Complementary selected | a line from the centre to the base dot and to the complement pencil's dot; dots ringed | N/A |
| Overlay shapes | Triadic / Tetradic / Square | the base and slot dots are joined into a triangle / rectangle / square-ish polygon | N/A |
| No close pencil | a slot is over ΔE 15 | dashed line to the nearest pencil plus a "no close pencil" marker | N/A |
| Monochromatic | Mono selected | step pencils ringed, no polygon | N/A |
| Low chroma | the base is below the low-chroma limit | a warning line is shown under the wheel | N/A |
| None | the harmony chip is None (the default) | no overlay drawn | N/A |
| Upgrade | v2 database | migrates to v3 with haptics on; other settings kept | N/A |

**Decisions (from human):**
- Long-press is not built here. Story 10 adds it together with the swatch it saves into.
- Harmony is picked with a chip row: None (the default), Complementary, Analogous, Split, Triadic, Tetradic, Square, Mono.
- Interaction and the overlay stay in one story.

</frozen-after-approval>

## Code Map

- `lib/features/wheel/wheel_controller.dart`:
  - `wheelRotationProvider`: change rotation only through `WheelRotationNotifier.set()`, because the memo keeps the selection across layout changes.
  - `wheelSelectionProvider`, `wheelLayoutProvider`.
- `lib/core/wheel/wheel_layout.dart`: `selectedIndex`, `selectedSlot`, `rotationFor`, `indexOfCode`, `step`, slot `angle` and `radius`, `neutrals`, `neutralRingRadius`. Reuse these; don't change the maths.
- `lib/features/wheel/wheel_screen.dart`:
  - `_WheelView` is a `LayoutBuilder` with a square `Stack`, `wheelPointerInset` and `WheelCentre`.
  - `_Rotating` applies `Transform.rotate`.
  - `WheelLayer` caches the painter.
  - Put gestures, `Focus` and semantics around the square, and the overlay painter inside `_Rotating` next to `WheelLayer`.
- `lib/features/wheel/wheel_painter.dart`: dot positions and sizes are needed for hit-testing and the overlay; extract a shared helper rather than duplicating the maths.
- `lib/features/wheel/wheel_centre.dart`: it reads the selection; the neutral-tap selection must feed it.
- `lib/core/harmony/harmony_engine.dart` `harmony(base, type, Matcher(palette), model:)` → `HarmonyResult(baseSlot, slots, lowChromaWarning)`, plus `HarmonySlot.candidate` and `noClosePencil`. `lib/core/matching/matcher.dart` `Matcher`.
- `lib/data/db/app_database.dart` (schema v2, `wheelModel`) and `lib/data/settings/settings_repository.dart` (the pattern for the haptics flag and its provider). `lib/features/settings/settings_screen.dart` gets a Haptics `SwitchListTile`.
- Tests: `test/helpers/wheel_harness.dart` (`pumpWheel`), `test/features/wheel_screen_test.dart` (the paint and record-count checks to copy), and `test/data/settings/settings_repository_test.dart` (copy its migration test pattern).

## Tasks & Acceptance

**Execution:**
- [ ] `lib/data/db/app_database.dart` (+ generated), `settings_repository.dart`, `settings_screen.dart` -- `hapticsEnabled` with v3 migration, provider and switch
- [ ] `lib/features/wheel/wheel_haptics.dart` -- `WheelHaptics` interface plus a platform implementation and provider; a throttle that takes a clock
- [ ] `lib/features/wheel/wheel_spin.dart` -- spin controller: drag, friction then spring snap, `animateTo(index)` along the shortest arc, reduced motion, interrupt, stop on layout change, haptics on slot and family change and on settle
- [ ] `lib/features/wheel/wheel_geometry.dart` -- dot centre and radius for a slot at a given size, shared by the painter, hit-testing and the overlay
- [ ] `lib/features/wheel/wheel_controller.dart` -- neutral-tap selection (cleared on rotation), `wheelHarmonyTypeProvider` (null means None), `wheelHarmonyProvider`
- [ ] `lib/features/wheel/harmony_overlay_painter.dart` -- lines, polygon, rings, dashed no-close-pencil marker; `shouldRepaint` only on a result change
- [ ] `lib/features/wheel/wheel_screen.dart` -- gestures, `Focus` with arrow keys, previous/next buttons, semantics actions and announcements, harmony chip row, low-chroma line
- [ ] `test/features/wheel_spin_test.dart` -- the drag, fling, slow-release, ticks, family, haptics-off, tap, keys, buttons, reduced-motion, interrupt and layout-change rows, using a recording `WheelHaptics`
- [ ] `test/features/wheel_overlay_test.dart` -- overlay rows; the overlay doesn't repaint and the picture isn't re-recorded during rotation
- [ ] `test/data/settings/settings_repository_test.dart` -- haptics default, persistence, v2→v3 migration
- [ ] `test/goldens/` -- add phone and tablet goldens with the Triadic overlay

**Acceptance Criteria:**
- Given any fling, when the motion ends, then the rotation equals `rotationFor(i)` for some i, and the centre shows that pencil.
- Given a drag across the wheel, when frames are pumped, then the wheel picture's record count stays the same.

## Implementation Notes

## Spec Change Log

## Review Triage Log

## Design Notes

- Drag angle: `atan2` of the pointer relative to the square's centre. Accumulate deltas, unwrapping at ±180°.
- Friction to spring hand-off: run the `FrictionSimulation` until the speed drops below about 60°/s. Then start a `SpringSimulation` (critically damped) from the current position and velocity to the stop nearest the friction's `finalX`.
- The controller's value is unbounded rotation degrees, so wrapping is not needed during motion.
- Haptic slot changes are found by comparing `selectedIndex` frame to frame. Every slot passed counts, but the throttle lets at most one tick through per 25 ms.
- Overlay positions are found by code: the selection dot, then each slot's `candidate.item.code`, looked up in the outer slots and then the neutrals.

## Verification

**Commands:**
- `dart run build_runner build --delete-conflicting-outputs` -- expected: succeeds
- `flutter analyze` -- expected: No issues found
- `flutter test` -- expected: all tests pass

**Manual checks:**
- On a mid-range phone (M2 done-check):
  - Spinning is smooth.
  - Every tick lands on a pencil.
  - The haptics feel distinct.
  - Reduced motion is honoured.
