---
title: 'Wheel as a measuring instrument'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: '2639b55'
context:
  - '{project-root}/docs/design/design-system/components/ColourWheel/README.md'
  - '{project-root}/docs/design/design-system/components/HarmonySlot/README.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The wheel tints its chrome with saturated family sectors, draws the neutrals as dots that rotate with no meaning, hides the harmony results inside the drawing, and has one layout for every width (SPEC CAP-6, wheel parts of CAP-14).

**Approach:** Redraw the wheel as a polar chart. It has radial bars, five labelled rings, rim ticks, family spokes (a dashed spoke at the warm/cool split), static neutral arcs (dark at 8 o'clock to light at 4 o'clock, gap at 6), an upright readout disc and a token-coloured pointer and selection ring. Add the Model badge, the harmony chip row with the Spread and Steps sliders, and HarmonySlotCards. Use medium and expanded layouts. The family-crossing haptic becomes mediumImpact. Page Up/Down move by hue family and Home goes to the lowest pen number.

## Boundaries & Constraints

**Always:** `core/wheel/wheel_layout.dart` and `wheel_spin.dart` stay unchanged, as do drag, fling, snap, ticks and semantics. Neutrals stay reachable by tap, `selectPencil`, TalkBack and keyboard. The picture is still recorded once per layout and theme.

**Never:** Use pencil colours or tints for chrome. Show a diagram sheet for harmonies (SPEC decision Q5).

</frozen-after-approval>

## Code Map

- `lib/features/wheel/wheel_geometry.dart` -- maps layout radius to the drawn bar band (0.58–0.88 R) and places static neutral arcs. Hit-testing does not rotate neutrals. `dotOf(code, rotation:)` counter-rotates a neutral for drawing in the rotating frame.
- `lib/features/wheel/wheel_painter.dart` -- `WheelPainter` (rotating: spokes, ticks, bars) and `WheelChromePainter` (static: rings, labels, neutral arcs, readout disc, plus a foreground layer with the pointer and selection ring). `familyTints` and `temperatureTints` are removed.
- `lib/features/wheel/harmony_overlay_painter.dart` -- `OverlayStyle` from tokens. Spokes start at the readout edge, the polygon is filled, and no-close slots are dashed in `grade-far`.
- `lib/features/wheel/wheel_screen.dart` -- layouts per window class, `WheelSquare`, `WheelRingToggle`, `WheelHarmonyPicker`, `WheelHarmonySlots`, `familyStep`, `firstPenIndex`.
- `lib/features/wheel/wheel_controller.dart` -- `wheelAnalogousSpreadProvider` and `wheelMonoStepsProvider` feed `harmony()`.
- `lib/ui/adaptive_scaffold.dart` -- `_ModelBadge` on the Wheel tab, which opens Settings.

## Tasks & Acceptance

**Execution:**
- [x] Geometry, painters, overlay, readout, haptic.
- [x] Screen layouts, picker and sliders, slots, keys, model badge, walkthrough text.
- [x] Tests: `test/features/wheel_instrument_test.dart`; the existing wheel tests are updated (static neutral tap point, pane-relative centring); goldens regenerated.

**Acceptance Criteria:**
- Given a harmony on compact, when it shows, then cards for the base and each slot sit under the wheel, and a no-close slot reads "No close pencil".
- Given the wheel turns, when a neutral is tapped, then its static arc is hit and it is selected.

## Implementation Notes

- The harmony overlay stays visible while the wheel turns. This existing behaviour is covered by the "not repainted while the wheel turns" test. A neutral point in the overlay is placed for the rotation at build time. The harmony changes whenever the base changes, so the overlay is rebuilt after every settle.
- `context.pigmento` and `WheelStyle.of` fall back to the graphite theme of the same brightness when a theme has no `PigmentoColors` (tests and widgets outside the app theme).
- The ring scale labels are "C 0 … C max" (hue) or "L 0 … L 1" (value) at 7 o'clock. They hide below a 300 dp side.
- Haptic clicks on the slider steps and the ring toggle use `slotTick` (selectionClick).
- Review: inline self-review only (unattended run). Full suite: 776 passed.

## Spec Change Log

## Review Triage Log

| Finding | Verdict | Evidence |
|---|---|---|
| The design says the overlay should hide while moving, but it stays visible | low, kept | This keeps the tested no-repaint behaviour. Hiding the overlay would rebuild on every motion start and stop. |
| Ring labels can overlap bars near 7 o'clock | low, accepted | Labels are 11 sp mono in `wheel-tick`. Bars rotate, so the overlap lasts only for some rotations. |

## Verification

**Commands:**
- `flutter analyze` -- no issues
- `flutter test` -- 776 passed
