---
title: 'Matcher, harmony engine and debug screen'
type: 'feature'
created: '2026-11-29'
status: 'done'
baseline_commit: '83d6e79dd5d5ade27960df9966625a4f85470654'
route: 'dispatch'
review_loop_iteration: 0
context:
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/harmonies.md'
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/photo-extraction.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The colour maths exists, but nothing turns a target colour into owned pencils yet (CAP-4), and nothing builds harmonies from a base (CAP-5). Milestone M1 also needs a debug screen that matches any hex to a pencil.

**Approach:**
- **Matcher:** a pure-Dart matcher over the active palette ranks pencils by CIEDE2000 and grades the best one.
- **Harmony engine:** a pure-Dart engine computes the 7 harmonies from `harmonies.md` in painter's RYB (the default) or OKLCH hue, then snaps every target to an owned pencil, or marks the slot "no close pencil".
- **Debug screen:** shows both results for a typed hex.

## Boundaries & Constraints

**Always:**
- `lib/core/matching` and `lib/core/harmony` are pure Dart, and the purity test must keep passing.
- One file holds all the thresholds as named constants: Great ≤ 5, Close ≤ 10, Far > 10, no close pencil > 15, and the low-chroma warning limit.
- Matching uses `ciede2000` on unclipped Lab, with `ColorItem.lab` cached.
- Results are always owned pencils from the palette passed in. Outputs are deterministic, with ties broken by palette order.
- Harmony targets keep the base's OKLCH lightness and chroma; only the hue changes. Monochromatic is the exception: it keeps hue and chroma and steps lightness.
- In RYB mode, offsets are applied in RYB hue through `okHueToRyb` / `rybToOkHue`. In OKLCH mode they are applied to the OKLCH hue directly.

**Never:**
- No photo extraction, swatch saving or wheel UI.
- No persisted wheel-model setting. The debug screen has its own local toggle, and the Settings entry comes with the wheel story.
- No two-pencil layering suggestion; only the "no close pencil" marker.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Exact pencil | target = an owned pencil's hex | top-1 is that pencil, ΔE 0, Great | N/A |
| Top 3 | any target, palette ≥ 3 | 3 candidates ordered by ΔE ascending, best graded | N/A |
| Small palette | palette of 1–2 | as many candidates as pencils | N/A |
| Empty palette | `[]` | no candidates; no grade | no exception |
| Grade bounds | ΔE 5.0 / 5.01 / 10.0 / 10.01 | Great / Close / Close / Far | N/A |
| RYB complement | base: a Supracolor red pencil, RYB | complement slot is a green pencil (OKLCH hue in the green band) | N/A |
| OKLCH complement | same base, OKLCH | the complement differs from the RYB one (a cyan/teal-ward pencil) | N/A |
| Slot counts | each harmony type | complementary 1, analogous 2, split 2, triadic 2, tetradic 3, square 3, monochromatic 3–5 (default 3) target slots, plus the base | N/A |
| Analogous spread | 15 / 45 / 10 / 50 | 15 and 45 accepted; 10 and 50 rejected | `ArgumentError` |
| No close pencil | best ΔE for a slot > 15 | slot marked `noClosePencil`; the nearest pencil is still reported for reference | N/A |
| Low chroma base | base OKLCH chroma below the limit | result carries the low-chroma warning | N/A |
| Fixture system | the synthetic fixture palette | every harmony type returns the right slot counts with fixture pencils only | N/A |
| Duplicate avoidance | two slots' nearest pencil is the same | the later slot (in slot order, base first) takes its next-best unused candidate if one is within ΔE 15; otherwise it repeats the pencil | N/A |

**Decisions (from human):**
- Duplicate pencils across slots: prefer the next-best unused pencil while it stays within ΔE 15 (the no-close-pencil limit), and fall back to the repeat otherwise. Slots are filled in order: base first, then offsets in table order.
- Debug screen: a "Debug: colour match" row in Settings, visible in all builds for v1. It is to be hidden or removed before release, which is noted in deferred work.

</frozen-after-approval>

## Code Map

- `lib/core/color/ciede2000.dart` `ciede2000(Lab, Lab)`, `cielab.dart` `Lab`, `oklab.dart` `OkLab`/`OkLch` (`toLab()`, `normalizeHue`, `greyChromaThreshold`), `ryb.dart` `okHueToRyb`/`rybToOkHue`, `color_item_color.dart` (`item.lab`, `item.okLab`), `srgb.dart` `Srgb.fromHex` (`FormatException` on bad input). Reuse all of these; don't change them.
- `lib/core/model/color_system.dart` `ColorItem`, and `active_palette.dart`.
- `lib/features/pencils/collection_providers.dart` `activePaletteProvider` (`AsyncValue<List<ColorItem>>`) is the only palette source for the debug screen.
- `lib/app/routes.dart` / `router.dart`: add the debug route outside the shell, like `/settings`. `lib/features/settings/settings_screen.dart` is where the entry row goes.
- `test/fixtures/systems/synthetic_test_system.json` (codes `S-01`…`S-15`). `test/core/color/core_purity_test.dart` scans `lib/core`.
- UI imports use `package:material_ui/material_ui.dart`.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/matching/match_thresholds.dart` -- `MatchGrade {great, close, far}`, `gradeFor(dE)`, constants `greatMax=5`, `closeMax=10`, `noClosePencilAbove=15`, `lowChromaLimit` (OKLCH C, ≈0.04) -- single source of thresholds
- [x] `lib/core/matching/matcher.dart` -- `Matcher(List<ColorItem>)`; `MatchResult match(Lab target, {int count = 3})` → `candidates: List<MatchCandidate(item, deltaE)>`, `best`, `grade` -- CAP-4 ranking
- [x] `lib/core/harmony/harmony_engine.dart` -- `HarmonyType` (7), `WheelModel {ryb, oklch}`; `HarmonyResult harmony(OkLch base, HarmonyType, Matcher, {WheelModel model = ryb, double analogousSpread = 30, int monoSteps = 3})`; `HarmonySlot(targetOkLch, offset, candidate, noClosePencil)`; `lowChromaWarning`; monochromatic lightness steps evenly spread across OKLCH L 0.25–0.90, including the step nearest the base; duplicate avoidance per Decisions -- CAP-5
- [x] `lib/features/debug/color_match_debug_screen.dart` -- hex field (validated), target swatch, top-3 with ΔE and grade, harmony type picker, RYB/OKLCH toggle, slot list with pencil swatch/code/name or "no close pencil", warning banner -- M1 debug screen
- [x] `lib/app/routes.dart`, `router.dart`, `lib/features/settings/settings_screen.dart` -- `/debug/match` route and always-visible Settings row per Decisions -- reachability
- [x] `test/core/matching/matcher_test.dart` -- matcher and grade rows of the matrix -- ranking correctness
- [x] `test/core/harmony/harmony_engine_test.dart` -- RYB/OKLCH complement on Supracolor, slot counts for every type on both Supracolor and the fixture system, spread bounds, no-close-pencil, low-chroma, determinism -- harmony correctness
- [x] `test/features/color_match_debug_screen_test.dart` -- typing a pencil's hex shows that pencil as Great; an invalid hex shows an error; switching model changes the complement -- M1 done-check

**Acceptance Criteria:**
- Given the 80 box, when `#FF0000` is entered on the debug screen, then three owned pencils are shown with ΔE and grade, and the RYB complement slot shows a green pencil.
- Given the threshold values change in `match_thresholds.dart`, when the code is searched, then no other file holds a literal 5, 10 or 15 used as a ΔE threshold.

## Implementation Notes

- The matcher class is named `Matcher` as specified; it clashes with `package:matcher`'s `Matcher`, so tests import `flutter_test` with `hide Matcher`.
- `Matcher.rank(Lab)` returns the whole palette ranked (ties by palette order); `match` takes the top `count` from it, and the harmony engine uses `rank` for duplicate avoidance.
- `HarmonyResult` holds `baseSlot` (the base snapped, offset 0) separately from `slots` (targets in table order). `HarmonySlot.offset` is the hue offset on the chosen wheel; it is 0 for monochromatic steps.
- Monochromatic: `monoSteps` lightness values evenly spaced over OKLCH L 0.25–0.90, ends included; the step nearest the base is kept (not dropped), and duplicate avoidance moves it off the base pencil when an unused one is within ΔE 15. `monoSteps` outside 3–5 throws `ArgumentError`.
- Low-chroma warning is `base.c < lowChromaLimit` (0.04, exclusive).
- An empty palette yields slots with `candidate == null` and `noClosePencil == true`.
- A no-close-pencil slot reports its nearest pencil for reference only and does not mark it used, so a later close slot can still take it.

## Spec Change Log

## Review Triage Log

| # | Layer | Finding | Verdict | Evidence | Route |
|---|-------|---------|---------|----------|-------|
| 1 | blind | A no-close-pencil slot still consumes its nearest pencil for duplicate avoidance | medium | `snap` adds to `used` regardless of ΔE; a later close slot is pushed to a worse pencil, contrary to the Decision's intent of 'unused' | patch |
| 2 | blind | `monochromaticLightnesses` is public and unvalidated (steps 1 gives NaN) | low | division by `steps - 1`; a direct fix | patch |
| 3 | verif-gap, blind | The unclipped-target matcher test can't detect clipping | medium | asserts only `hasLength(3)`; clipping the target would pass | patch |
| 4 | verif-gap, blind | 'No close pencil' tile and empty-palette state never rendered in tests | medium | no test contains the strings; inverting the branch passes | patch |
| 5 | blind | `findsNothing` on lazily built ListView children may pass offstage | low | `ListView(children:)` skips far offstage children; a direct fix with `skipOffstage: false` | patch |
| 6 | edge, blind | `_tileText` code parse throws StateError on a 'No close pencil' title | low | gives a misleading failure mode; a direct assertion fixes it | patch |
| 7 | blind | Acceptance criterion 2 (no stray ΔE literals) is not enforced by a test | low | orchestrator grep of matching/harmony/debug finds only the analogous and mono limits; criterion met | reject |
| 8 | blind | Determinism tests compare two runs in one process | low | the matcher tie-break is pinned separately; harmony goldens are extra | reject |
| 9 | blind | Debug screen does not expose the spread or step settings | low | the spec's task list does not require it | reject |
| 10 | blind | Debug screen does not mark repeat, swap or clipped targets | low | diagnostic nicety, not required | reject |
| 11 | blind | Harmony controls are hidden while the hex is invalid | low | cosmetic for a debug screen | reject |
| 12 | edge | Results flash on a palette reload | low | the palette changes rarely; debug screen only | reject |
| 13 | edge | Low-chroma banner shows on monochromatic | low | cosmetic | reject |
| 14 | edge | Unused spread and steps parameters are validated for every type | low | the frozen matrix rejects them; harmless | reject |
| 15 | edge | Test helpers resolve paths from the cwd | low | `flutter test` always runs from the package root | reject |
| 16 | edge | A null-check in a test hides the load failure | low | test diagnostics only | reject |
| 17 | blind | NaN `base` input leads to NaN ΔE | low | inputs come from validated hex; the fix adds guards | reject |

## Verification

**Commands:**
- `flutter analyze` -- expected: No issues found
- `flutter test` -- expected: all tests pass
