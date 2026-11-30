---
title: 'Value study'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: '8c0a02e1c9c14fe76f6d124016dc6523352a15bd'
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Illustrators plan lights and darks before colour. CAP-9 (M5) needs a value study: the current Extract photo posterised into 3 to 5 value bands, each band mapped to an owned pencil.

**Approach:** Band computation in pure-Dart core (band limits from the photo's CIELAB L*, per-pixel band assignment, band → owned pencil). The Extract feature shows the posterised photo, a band-count control (3/4/5) and one strip card per band with its grey, L* range, pixel share and mapped pencil.

## Boundaries & Constraints

**Always:**
- Band math lives in `lib/core/value/` (pure Dart, no Flutter imports, unit tested). It is deterministic: the same photo and band count always give the same bands and pencils.
- The chosen band count always yields exactly that many non-empty bands. A photo with fewer distinct values than bands (e.g. a flat grey image) still gets that many bands; ties are split by pixel order, never left empty.
- Bands are ordered dark to light. Each band has an L* range, a representative L* (the band's mean), its pixel share and its mapped owned pencil (code, name, swatch colour).
- Every mapped pencil is an owned pencil from the active palette. Two bands may map to the same pencil; the UI says so with a small "same pencil" note.
- The posterised image fills each pixel with its band's grey (L* = band mean, a = b = 0) and keeps the photo's aspect ratio and the same `BoxFit.contain` placement as `PhotoView`.
- Posterising the display image runs off the UI thread (`compute`/isolate). The band count is stored in `ExtractSettings` JSON (optional key, default 3, so older stored settings still load).
- Works at compact, medium and expanded widths with the existing Extract layout. Band cards are at least 48 dp tall and have a semantics label like "Band 2 of 4, L* 34 to 52, 28 %, pencil 049 Payne's grey".

**Never:**
- No saving or exporting a value study (no swatch, no PNG).
- No change to the existing "Value check" greyscale toggle.
- No network, no new packages.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Happy path | fixture photo, 4 bands, 80-box palette | 4 bands dark→light, shares sum to 100 %, each with an owned pencil | N/A |
| Band count change | 3 → 5 | 5 bands; posterised image updates; choice survives restart | N/A |
| Flat image | uniform grey photo, 5 bands | 5 non-empty bands with equal L* | N/A |
| Two tones | black/white halves, 3 bands | 3 non-empty bands; no crash | N/A |
| Transparent pixels | PNG with transparent area | transparent pixels ignored for limits and stay transparent | N/A |
| Same pencil | two bands closest to one pencil | both show it with "same pencil" note | N/A |
| Empty palette | no owned pencils | bands still shown; pencil slot reads "No pencils owned" | N/A |
| No photo | Extract empty state | value study controls hidden | N/A |
| Determinism | same photo twice | identical limits and pencils | N/A |

**Decisions (from human):**
- **Placement:** a "Value study" switch in the Extract controls, next to Value check. While on, the photo area shows the posterised image (markers hidden) and the swatch strip is replaced by the band strip, at every width. No new route. The on/off state is stored in `ExtractSettings` like `valueCheck`.
- **Band limits are fitted to the photo:** 1-D k-means on L* with deterministic initialisation (evenly spaced quantiles), giving the lowest within-band variance for the chosen count.
- **Band pencil:** the owned neutral (`HueFamily.grey`) closest in L* to the band mean; when no owned neutral is within 10 L* (named constant), the owned pencil closest in L* of any family. Ties go to palette order.
- The spec stays whole despite being over the token guide.

</frozen-after-approval>

## Code Map

- `lib/core/extraction/normalize.dart` -- `NormalizedImage` (256 px long side; `lab` is OKLab, `opaque` flags) is the source for computing band limits; convert to CIELAB L* via `lib/core/color/cielab.dart` / `oklab.dart`.
- `lib/core/matching/matcher.dart` -- `Matcher(palette).rank(Lab)` for CIEDE2000; `lib/core/color/color_item_color.dart` gives `ColorItem.lab` / `.okLab`; `lib/core/wheel/hue_family.dart` `classify(item, model)` returns `HueFamily.grey` for neutrals.
- `lib/features/extract/extract_controller.dart` -- `ExtractSettings` (add `valueBands`, JSON key optional, default 3), `ExtractState.photo` (`display` ui.Image at ≤1024 px, `image` NormalizedImage), `setValueCheck` as the pattern for a setter; `extractViewProvider` as the pattern for a derived provider over `activePaletteProvider`.
- `lib/features/extract/photo_view.dart` -- `PhotoView` layout (`applyBoxFit` contain, markers); `greyColorOf` for band greys; hide markers while the study shows.
- `lib/features/extract/extract_controls.dart` -- Value check `SwitchListTile` (around line 151); add the value study controls beside it.
- `lib/features/extract/swatch_strip.dart` -- strip layout (`swatchWidth`/`swatchHeight`, axis per width) to mirror for band cards.
- `lib/features/extract/extract_screen.dart` -- compact/medium/expanded composition; do not restructure it.
- Tests: `test/helpers/extract_harness.dart` (`pumpExtract`, `fixtureBytes`, `seedCollection`), `test/features/extract_screen_test.dart`, `test/core/extraction/` for core test style.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/value/value_study.dart` -- band limits, band stats, per-pixel band assignment (RGBA in → posterised RGBA out), band → pencil mapping; constants named
- [x] `test/core/value/value_study_test.dart` -- every matrix row that is pure maths (counts, flat, two tones, transparency, ordering, shares, determinism, empty palette, same pencil)
- [x] `lib/features/extract/extract_controller.dart` -- `valueBands` setting + setter, `valueStudy` on/off setting + setter, a provider deriving the study for the current photo and palette
- [x] `lib/features/extract/value_study_view.dart` -- posterised image (rendered off the UI thread) and band cards
- [x] `lib/features/extract/extract_controls.dart`, `photo_view.dart`, `extract_screen.dart` -- Value study switch and band-count segmented control (3/4/5, shown only while on); photo area and strip swap to the study while on
- [x] `test/features/value_study_test.dart` -- band count control and persistence, cards with semantics, "same pencil" and "No pencils owned", hidden without a photo, compact and expanded widths

**Acceptance Criteria:**
- Given a photo in Extract, when the user picks 4 bands, then 4 band cards show dark to light, each naming an owned pencil, and the photo area shows 4 greys.
- Given the band count was set to 5, when the app restarts with the stored photo, then the study still has 5 bands.

## Implementation Notes

- Save is disabled while the value study is on (the strip shown is the bands, and a study is never saved).
- Taps on the photo do nothing during the study unless the neutral spot is armed (markers are hidden, so a tap would lock an invisible colour).
- A photo with fewer opaque pixels than the band count gets no bands; the strip reads "No values to study".
- A flat photo meets "N non-empty bands" by splitting the tie run, so shares are lopsided (most pixels in band 1).
- L* is computed from the normalised image's linear RGB (equivalent to the OKLab route; tested against the CIELAB conversion).
- Two existing `extract_screen_test.dart` tests now scroll "Neutral spot" into view; no assertions changed.

## Design Notes

L* from OKLab: `OkLab(...).toLab().l`. Grey for a band: `Lab(mean, 0, 0).toHex()`. To posterise the display image, read it once with `toByteData(format: rawRgba)` and pass bytes, width, height and the limits to the core function; map each pixel's sRGB → L* through a 256-entry linear LUT plus luminance → L* (no per-pixel `pow` on the hot path).

## Verification

**Commands:**
- `flutter analyze` -- expected: No issues found
- `flutter test test/core/value test/features/value_study_test.dart test/features/extract_screen_test.dart` -- expected: all pass

**Manual checks:**
- On a phone and a tablet: open a fixture photo, switch 3/4/5 bands, check the posterised image and that each band's pencil looks right.
