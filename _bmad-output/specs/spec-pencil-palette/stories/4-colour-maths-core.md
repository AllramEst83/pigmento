---
title: 'Colour maths core'
type: 'feature'
created: '2026-11-29'
status: 'done'
baseline_commit: '6390268a9a973337156e716359110950bb2d6a11'
route: 'dispatch'
review_loop_iteration: 0
context:
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/harmonies.md'
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/stack.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Matching (CIEDE2000), harmonies (OKLCH or painter's RYB hue), value studies (L*) and extraction (OKLab) all need colour maths. The spec requires our own pure-Dart implementation with no colour package, unit-tested in isolation.

**Approach:** Add small immutable value types and conversion functions in `lib/core/color/`:
- hex ↔ sRGB ↔ linear RGB ↔ XYZ (D65) ↔ CIELAB, plus OKLab ↔ OKLCH;
- CIEDE2000;
- a piecewise-linear, invertible mapping between OKLCH hue and painter's RYB hue.

Each one is checked against published reference data.

## Boundaries & Constraints

**Always:**
- Pure Dart, using only `dart:math`. No Flutter or third-party imports.
- Hue angles are in degrees, normalised to [0, 360).
- CIELAB uses the D65 white point with sRGB's own matrices (IEC 61966-2-1). OKLab uses Ottosson's published matrices.
- Conversions to Lab and OKLab never clip, so out-of-gamut targets can still be matched.
- Only hex output clamps to the gamut. `isInGamut` lets callers check first.
- The RYB anchors are named constants in one place.

**Never:**
- No matcher, harmony engine, thresholds or debug UI (story 5).
- No changes to the freezed model files or the asset JSON.
- No `Color` from Flutter in core.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| CIEDE2000 reference | all 34 Sharma–Wu–Dalal (2005) pairs | ΔE00 matches the published value to ±1e-4 | N/A |
| ΔE symmetry / identity | (a,b) vs (b,a); (a,a) | equal; 0 | N/A |
| OKLab reference | Ottosson's published XYZ→OKLab test values; sRGB white | match to ±1e-3; white ≈ (1, 0, 0) | N/A |
| CIELAB reference | `#FFFFFF`, `#000000`, `#FF0000` | (100,0,0), (0,0,0), ≈(53.24, 80.09, 67.20) ±0.01 | N/A |
| Round-trip | every hex in `assets/systems/cda_supracolor_soft.json` | hex → OKLab → hex and hex → Lab → hex are identical | N/A |
| Hex parsing | `#a1b2c3`, `A1B2C3`, `#ABC`, `#GG0000`, `` | first two parse; the rest are rejected | `FormatException` |
| OKLCH hue of grey | chroma ≈ 0 | hue is 0 (defined), no NaN | N/A |
| RYB complements | red `#FF0000` + 180° RYB; yellow `#FFFF00` + 180° RYB; blue `#0000FF` + 180° RYB | lands in the green, violet and orange hue ranges respectively (checked against the anchors' OKLCH hues ±10°) | N/A |
| RYB invertibility | 0..359 step 1 | `rybToOkHue(okHueToRyb(h)) ≈ h` ±1e-6; strictly monotonic with wrap | N/A |
| Gamut | OKLCH(0.7, 0.4, 150) | `isInGamut` false; `toHex` clamps to a valid hex | N/A |

</frozen-after-approval>

## Code Map

- `lib/core/color/`: empty (`.gitkeep`). This is where all the new code goes.
- `lib/core/model/color_system.dart`: `ColorItem.hex` is uppercase `#RRGGBB`, validated at load by `color_system_validation.dart`. The `lab` cache deferred from story 2 lands here as an extension (see Tasks). The freezed file stays unchanged.
- `assets/systems/cda_supracolor_soft.json`: 120 real hexes for the round-trip test. Read it from `test/` with `dart:io`.
- `test/core/`: core tests live here (e.g. `test/core/model/`). Add `test/core/color/`.
- `stack.md`: names the files `oklab.dart`, `ciede2000.dart` and `ryb.dart`. Keep those names and add the others beside them.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/color/srgb.dart` -- `Srgb(r,g,b)` 0..1; `Srgb.fromHex` (accepts with/without `#`, 6 digits, any case; else `FormatException`); `toHex()` uppercase, clamped; linearise/delinearise; `isInGamut` helper -- base conversions
- [x] `lib/core/color/cielab.dart` -- `Xyz` (D65), `Lab(l,a,b)` with `Lab.fromSrgb`, `toSrgb()`, `fromHex`; `lightness` = L* -- CIEDE2000 input and value studies
- [x] `lib/core/color/oklab.dart` -- `OkLab`, `OkLch(l,c,h)`, conversions from/to linear sRGB, Lab bridge via XYZ (`OkLab.toLab()`), hue normalisation, grey hue = 0 -- extraction and harmonies
- [x] `lib/core/color/ciede2000.dart` -- `double ciede2000(Lab a, Lab b, {kL=1,kC=1,kH=1})` per Sharma 2005 (including the hue-difference and mean-hue edge cases) -- matching metric
- [x] `lib/core/color/ryb.dart` -- anchors as named constants (RYB 0 red `#FF0000`, 60 orange `#FF8000`, 120 yellow `#FFFF00`, 180 green `#00A000`, 240 blue `#0000FF`, 300 violet `#8000C0`) with OKLCH hues computed once; `okHueToRyb(h)`, `rybToOkHue(r)` piecewise-linear with wrap-around -- painter's wheel
- [x] `lib/core/color/color_item_color.dart` -- extension on `ColorItem`: `lab`, `okLab` memoised per instance via `Expando` -- the deferred cached Lab, without touching freezed models
- [x] `test/core/color/ciede2000_test.dart` -- the 34 Sharma pairs (Lab inputs + expected ΔE) as a const table; symmetry and identity -- reference check
- [x] `test/core/color/conversions_test.dart` -- CIELAB and OKLab reference rows, hex parsing, grey hue, gamut, round-trip over the bundled asset -- conversion accuracy
- [x] `test/core/color/ryb_test.dart` -- complement rows, invertibility and monotonicity sweep, anchors map to 0/60/…/300 -- painter's wheel behaviour
- [x] `test/core/color/core_purity_test.dart` -- scan `lib/core/**/*.dart` (excluding generated files) for `package:flutter`, `package:material_ui` and `dart:ui` imports; expect none -- enforces the pure-core constraint

**Acceptance Criteria:**
- Given `lib/core/color/`, when its imports are listed, then only `dart:math` and relative core imports appear.
- Given `flutter test test/core`, when run, then all colour tests pass, including all 34 CIEDE2000 pairs.

## Implementation Notes

- The sRGB→XYZ matrix uses the full-precision values derived from the IEC 61966-2-1 primaries and D65 white point (0.4124564, …), not the standard's four-digit rounding. The four-digit matrix gives red ≈ (53.233, 80.105, 67.223), which falls outside the ±0.01 reference row. The inverse is computed from the forward matrix, and D65 is taken as its row sums, so white maps to exactly (100, 0, 0) and round trips are lossless.
- The grey hue threshold is chroma < 1e-4 (`greyChromaThreshold` in `oklab.dart`). `isInGamut` allows 1e-4 of floating-point noise per sRGB component.
- OKLab uses Ottosson's forward sRGB→LMS and LMS'→Lab matrices. Their inverses are computed from them (`matrix3.dart`) rather than taken from his rounded published inverses, which drift by about 1e-6 in float round trips. `OkLab.fromXyz` goes through linear sRGB, so it is the exact inverse of `toXyz`; it still matches his XYZ reference rows to ±1e-3.
- `lib/core/color/.gitkeep` is removed now that the folder has files.

## Spec Change Log

## Review Triage Log

| # | Layer | Finding | Verdict | Evidence | Route |
|---|-------|---------|---------|----------|-------|
| 1 | blind, edge | Purity test accepts relative imports that leave `lib/core`, has no non-empty guard, and misses `flutter_riverpod`/`dart:ui_web` | medium | the acceptance criterion says relative *core* imports; the test only checks for no `:` | patch |
| 2 | blind | RYB complement tests are trivially true | medium | red, yellow and blue are anchors and +180 lands on anchors; no independent band and no non-anchor input | patch |
| 3 | verif-gap, blind | CIEDE2000 `kL/kC/kH` are never exercised | medium | no test passes a non-default weight | patch |
| 4 | verif-gap | Lab→XYZ dark branch (L* ≤ 8) is never run | medium | no asset hex reaches it; a collapsed branch would mis-render near-blacks | patch |
| 5 | blind | Round trips only at hex quantisation; OKLab XYZ chain and gamut clamp only weakly checked | low | errors under 1/255 pass; the gamut test is a regex | patch |
| 6 | blind | `color_item_color.dart` depends on the freezed model | false | the frozen constraint allows relative core imports; the extension was specified in this folder | reject |
| 7 | blind, edge | NaN or Infinity inputs crash or yield `FF` | low | all inputs come from validated hex or caller maths; the fix adds guards | reject |
| 8 | edge | `k <= 0` or negative chroma give a bad ΔE or a flipped hue | low | caller misuse; the fix adds guards | reject |
| 9 | blind | `fromHex` trims whitespace | low | lenient and harmless | reject |
| 10 | blind | Value types lack `==`/`hashCode` | low | no consumer needs them yet | reject |
| 11 | blind | Duplicated `_cbrt` and degree helpers | low | cosmetic | reject |
| 12 | blind | RYB monotonicity guard can't catch misordered anchors | low | anchors are constants, pinned by the anchors-map-to-0/60/…/300 test | reject |
| 13 | blind | Story tasks were not ticked | low | fixed by the orchestrator as part of task verification | reject |
| 14 | edge | Unvalidated override hex breaks the `lab` getter | low | same as the story 2/3 decision: no override writer until v1.1 | reject |
| 15 | edge | `part` and conditional imports evade the purity test | low | not used in core | reject |
| 16 | edge | Matrix is not the IEC four-digit one | false | derived from the IEC primaries and D65, as the frozen text allows; needed to meet the ±0.01 reference | reject |

## Design Notes

RYB mapping: these anchors are sRGB colours with their own OKLCH hues. Interpolation is linear between neighbouring anchors in both directions, and wraps from 300 (violet) back to 360 (red). The green and violet anchors are deliberately not pure primaries: `#00A000` and `#8000C0` sit nearer the greens and violets a pencil range actually has. They are tunable constants, and moving them changes harmonies only through `ryb.dart`.

## Verification

**Commands:**
- `flutter analyze` -- expected: No issues found
- `flutter test` -- expected: all tests pass
