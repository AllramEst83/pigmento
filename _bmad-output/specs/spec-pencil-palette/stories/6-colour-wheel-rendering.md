---
title: 'Colour wheel rendering'
type: 'feature'
created: '2026-11-30'
status: 'done'
baseline_commit: '309c851e11b8f8899f514908ee7bd1c5d2d7f985'
route: 'dispatch'
review_loop_iteration: 0
context:
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/wheel-browser.md'
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/adaptive-layout.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The Wheel tab (home) is a placeholder. CAP-6 needs the owned pencils drawn as a colour wheel with a selection centre and groupings, and story 7 needs a rotation value to animate.

**Approach:** A pure-Dart layout turns the palette into wheel slots. One cached `CustomPainter` draws them, and rotation is applied as a transform. Story 6 also adds the persisted wheel-model setting.

## Boundaries & Constraints

**Always:**
- Layout and hue-family classification are pure Dart in `lib/core/wheel/`, and the purity test keeps passing.
- Geometry (slots, angles, radii, colours, the cached picture) is rebuilt only when the palette, grouping, ring mode, show-all or wheel model changes. A rotation change never rebuilds geometry and never repaints the wheel layer; only the transform and the centre change.
- The wheel is square, sized to the shortest side of its available area, and centred at every width.
- The palette comes only from `activePaletteProvider`. With show-all on, the missing system items are included, dimmed with a dashed outline.
- Neutral and hue-family limits are named constants in one core file.
- Touch targets are at least 48 dp. The centre has a semantics label with the selected code, name and L*.

**Never:**
- No drag, fling, snap, haptics, tap/long-press or keyboard rotation, and no harmony overlay (story 7).
- No swatch saving.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Hue layout | 80 box, grouping Hue family | chromatic pencils in hue order (wheel-model hue, starting at hue 0), spaced evenly over 360°; neutrals in the inner disc | N/A |
| Selection | rotation r | selected = the outer slot whose angle + r is nearest the 12 o'clock pointer; ties go to the lower slot index | N/A |
| Centre | a selection | large swatch with code, name, hex and L* (CIELAB, rounded) | N/A |
| Ring mode | Hue rings / Value rings | dot radius follows OKLCH chroma (normalised to the palette max) / OKLCH lightness | N/A |
| Neutrals | chroma < 0.04, or a brown (see Design Notes) | placed in the inner disc in lightness order; never in the outer ring | N/A |
| Pen order | grouping Pen order | outer slots follow palette order, not hue | N/A |
| Warm/cool | grouping Warm/cool | two tinted halves, warm (red, orange, yellow, browns) vs cool (green, blue, violet) | N/A |
| By box | grouping By box, box chosen | that box's pencils at full strength, the rest dimmed; box chips come from the system's sets | N/A |
| Owned/missing | show-all on | an extra chip; owned slots come first, then missing (dimmed) | chip hidden when show-all is off |
| Palette change | remove the selected pencil / add one | the selection stays on the same code when it is still present; otherwise it moves to the nearest slot | N/A |
| All neutral / empty | only neutrals / `[]` | outer ring empty; the centre shows a hint; no exception | N/A |
| Wheel model setting | change to OKLCH in Settings | persisted; survives a restart; the wheel re-lays out; default is RYB | N/A |
| Upgrade | existing v1 database | migrates to v2 with wheel model RYB; collection untouched | N/A |

**Decisions (from human):**
- Even slots: outer-ring pencils are sorted by hue (or by the grouping's order) and spaced evenly, so every snap stop is distinct. The angle shows order, not exact hue distance.
- Neutrals sit in an inner disc around the selection centre.
- Add the persisted "Wheel model" setting now (Painter's RYB default, or Perceptual OKLCH), using a drift migration from schema v1 to v2.

</frozen-after-approval>

## Code Map

- `lib/core/color/oklab.dart` (`OkLch.fromHex`, `.l/.c/.h`), `ryb.dart` (`okHueToRyb`), `cielab.dart` (L*), `color_item_color.dart` (`item.okLab`, `item.lab`) -- reuse unchanged.
- `lib/core/harmony/harmony_engine.dart` `WheelModel {ryb, oklch}` -- reuse it as the setting's type. `lib/core/matching/match_thresholds.dart` `lowChromaLimit` (0.04) -- reuse it for the grey limit.
- `lib/features/pencils/collection_providers.dart` -- `activePaletteProvider`, `activeSystemProvider`, `showAllProvider` (the wheel reads these).
- `lib/data/db/app_database.dart` -- `AppSettings` single row, `schemaVersion => 1`; add a nullable/default `wheelModel` text column and a v1→v2 `MigrationStrategy` (`m.addColumn`). Regenerate with build_runner.
- `lib/data/collection/collection_repository.dart` -- the settings-row access pattern to follow. Put wheel-model read/watch/write in a small `lib/data/settings/settings_repository.dart`.
- `lib/features/settings/settings_screen.dart` -- add the "Wheel model" row (picker like "Colour system"). `lib/features/debug/color_match_debug_screen.dart` -- the local toggle now initialises from the setting.
- `lib/features/wheel/wheel_screen.dart` -- placeholder to replace. `lib/ui/breakpoints.dart` gives the widths.
- `test/helpers/collection_harness.dart` (`testSystems`, `memoryDatabase`, `collectionOverrides`, `setTestView`), `test/helpers/palettes.dart`. No goldens exist yet.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/wheel/hue_family.dart` -- `HueFamily` (8), `classify(ColorItem, WheelModel)`, warm/cool, constants -- grouping input
- [x] `lib/core/wheel/wheel_layout.dart` -- `WheelGrouping`, `RingMode`; `WheelLayout.build(...)` → outer slots (item, angle, radius 0..1, dimmed, missing) + neutral slots; `selectedIndex(rotation)`, `rotationFor(index)` -- pure geometry and selection maths
- [x] `lib/data/db/app_database.dart` (+ generated), `lib/data/settings/settings_repository.dart`, `wheelModelProvider` -- persisted setting with migration
- [x] `lib/features/wheel/wheel_painter.dart` -- caches a `ui.Picture` per layout + size; `shouldRepaint` false unless the layout changes -- cached geometry
- [x] `lib/features/wheel/wheel_controller.dart` -- `wheelRotationProvider` (degrees, clockwise) and grouping, ring and box state; keeps the selected code across palette changes -- story 7 animates this
- [x] `lib/features/wheel/wheel_screen.dart` + `wheel_centre.dart` -- chip row, ring toggle, box chips, square wheel under a `RepaintBoundary` with `Transform.rotate`, fixed pointer, centre, loading/empty/error states -- CAP-6 view
- [x] `lib/features/settings/settings_screen.dart`, debug screen -- wheel model row; debug defaults from the setting
- [x] `test/core/wheel/wheel_layout_test.dart` -- matrix rows for layout, selection, neutrals, groupings, empty
- [x] `test/data/settings/settings_repository_test.dart` -- default, persist, v1→v2 migration
- [x] `test/features/wheel_screen_test.dart` -- rotation changes the centre without rebuilding the layout; chips; show-all; palette change keeps the selection
- [x] `test/goldens/wheel_golden_test.dart` + `test/goldens/*.png` -- 80 box at phone 400×800 and tablet 1000×800, Hue rings and Value rings

**Acceptance Criteria:**
- Given the 80 box at 400×800 and 1000×800, when the Wheel tab opens, then the wheel is square, fills the shortest available side and matches the goldens.
- Given a rotation change, when the frame paints, then the wheel picture is not re-recorded (the painter's paint count stays the same).

## Implementation Notes

- Riverpod 3 recreates a `Notifier` on rebuild, and setting state from a `ref.listen` callback during a widget build is an error. So `WheelRotationNotifier.build` watches `wheelLayoutProvider` and works out the kept selection from a small memo provider that holds the last layout and rotation. Code that changes the rotation must call `set()` so the memo stays in sync.
- The hue band always comes from the RYB hue. `classify` takes a `WheelModel` but ignores it, as the Design Notes require.
- Show-all missing items use the system's chart hex with no overrides applied, because overrides are read-only in v1 and none exist.
- By box defaults to the owned box when no box chip has been picked.
- The wheel keeps a 14 px inset (`wheelPointerInset`) inside the square for the fixed pointer. The square itself still fills the shortest side.

## Spec Change Log

## Review Triage Log

| # | Layer | Finding | Verdict | Evidence | Route |
|---|-------|---------|---------|----------|-------|
| 1 | verif-gap | Debug screen's 'start from the stored wheel model' never tested with a non-default value | medium | every debug test stores RYB; reverting to hard-coded RYB stays green | patch |
| 2 | verif-gap | Warm/cool ordering under OKLCH untested | medium | warm/cool tests build with RYB only; breaking the OKLCH red offset stays green | patch |
| 3 | blind | Unused `seed` parameter in `pumpWheel` | low | no caller passes it; a direct deletion | patch |
| 4 | verif-gap | Settings wheel-model 'Could not save' path untested | low | copies the story 3 `_changeBox` pattern; needs a fake repository | defer |
| 5 | blind, edge | Red hue family splits into two sectors at the 0° seam | low | the two runs are angularly adjacent with the same tint, so the drawing is identical; nothing counts sectors yet | reject |
| 6 | blind | Sector test can't catch the split | low | follows #5 | reject |
| 7 | blind | Show-all re-normalises Hue rings, so owned dots move | low | normalising over everything shown is intended; normalising over owned only would push missing dots past the rim | reject |
| 8 | blind, edge | Show-all/By box built while the system is loading or errored | false | `activePaletteProvider` awaits `activeSystemProvider`, so a palette value implies a loaded system | reject |
| 9 | blind, edge | Unknown stored wheel-model name leaves the Settings row disabled | low | needs an enum rename with old data; the wheel layout already falls back to RYB on error | reject |
| 10 | blind | Empty-palette hint 'No colourful pencils' is misleading | low | text is still true; cosmetic | reject |
| 11 | blind | Raw exception text in the error state and snackbar | low | same pattern as story 3 screens; local DB errors only | reject |
| 12 | blind | Pointer colours ignore the theme | low | the app is always dark (story 1) | reject |
| 13 | blind | Goldens cover only hue-family grouping | low | the spec asks for phone/tablet × ring mode; other groupings are covered by layout tests | reject |
| 14 | blind | Selection not checked to persist across a wheel-model switch | low | same code path as the palette-change test that does check it | reject |
| 15 | blind | `selectedIndex` is O(n); `rotationFor` throws on an empty ring | low | n ≤ 120; callers check `selectedIndex` (null when empty) first | reject |
| 16 | blind | Rotation memo can be bypassed by assigning `state` | false | `Notifier.state` is protected; outside code can only call `set()` | reject |
| 17 | blind | Wheel semantics lack increase/decrease actions | low | screen-reader and keyboard rotation are story 7 per the frozen Never list | reject |
| 18 | edge | Memo forgets the selected code after the ring passes through empty | low | only when the user removes every colourful pencil; reloads keep the previous value | reject |
| 19 | edge | Value rings: a very dark chromatic dot can touch the neutral disc | low | chromatic pencils are L ≥ ~0.25 in practice; cosmetic | reject |
| 20 | edge | Geometry also rebuilds on box-chip and collection emissions | false | the box chip is part of the grouping and collection changes are palette changes; rotation never rebuilds (tested) | reject |
| 21 | edge | `shouldRepaint` also fires on theme-style changes | false | the theme is fixed; still never on rotation | reject |

## Design Notes

- Angles: slot i is at `i × 360 / n` degrees clockwise from 12 o'clock. The wheel turns by `rotation`, so `rotationFor(i) = -angle(i)`. Story 7 snaps to these stops.
- Hue families use the wheel-model hue (RYB: red [330, 30), orange [30, 90), yellow [90, 150), green [150, 210), blue [210, 270), violet [270, 330); OKLCH uses the same bands after `okHueToRyb`, so families never depend on the model). Grey: OKLCH C < `lowChromaLimit`. Brown: RYB hue in [15, 105), OKLCH L < 0.6 and C < 0.12. All tunable constants.
- Dots: diameter is about the slot arc at the dot's radius, capped; the outer ring spans 55–100% of the wheel radius and the neutral disc sits inside it.
- Goldens are recorded on this host (Linux aarch64) and use the test font; regenerate them with `flutter test --update-goldens test/goldens`.

## Verification

**Commands:**
- `dart run build_runner build --delete-conflicting-outputs` -- expected: succeeds
- `flutter analyze` -- expected: No issues found
- `flutter test` -- expected: all tests pass, goldens included
