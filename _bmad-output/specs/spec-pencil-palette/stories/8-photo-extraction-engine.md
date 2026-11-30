---
title: 'Photo extraction engine'
type: 'feature'
created: '2026-11-30'
status: 'done'
baseline_commit: 'd40f9049e2a5cd4ffef0558d2018f1556fe4e98c'
route: 'dispatch'
review_loop_iteration: 0
context:
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/photo-extraction.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** CAP-3 needs a photo turned into 3–12 photo colours with prominence, and nothing does that yet. The Extract screen (story 9) needs an engine it can call.

**Approach:** A pure-Dart engine in `lib/core/extraction/` that:
- decodes and normalises the photo (about 256 px, EXIF rotation, optional white balance);
- runs seeded k-means++ in OKLab on an isolate;
- dedupes the clusters and selects colours in Dominant or Distinct mode;
- applies mood shifts and keeps locked colours;
- samples a single spot for tap-to-pick.

## Boundaries & Constraints

**Always:**
- `lib/core/extraction` imports no Flutter. Using the pure-Dart `image` package is allowed.
- Same bytes and settings give an identical result, bit for bit: a fixed seed and stable tie-breaks.
- Every tunable is a named constant in one file: seed, dedupe ΔE, iteration cap, mood factors and the Distinct prominence floor.
- Extraction runs on an isolate through `Isolate.run`. A synchronous entry point exists for tests.
- Mood shifts happen in OKLCH, and the result keeps both the original and the shifted colour. Shifted colours are brought back into the sRGB gamut by reducing chroma.
- Locked colours are fixed centroids. They always come back, unchanged, and count toward `count`.
- Fixture photos are the user's own, in `test/fixtures/photo_src/`. Tests never decode those originals; they use prepared copies, downscaled to at most 512 px on the long side and stripped of every EXIF field except orientation.

**Never:**
- No UI, image picker, crop or matching to pencils (story 9).
- No value-study bands (story 12).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fixture palette | each user photo, count 6, Dominant | 6 colours, pairwise ΔE00 ≥ the dedupe limit, prominence in (0, 1], sum ≤ 1, ordered by prominence; equals the committed snapshot | N/A |
| Determinism | the same photo and settings, run twice and on the isolate | identical results | N/A |
| Count range | count 3 / 12 / 2 / 13 | 3 and 12 work; 2 and 13 are rejected | `ArgumentError` |
| Distinct mode | a photo with a small saturated accent (fixture or generated in-test) | Distinct keeps the accent hue; Dominant may drop it | N/A |
| Uniform image | a solid colour | 1 colour, prominence 1 (fewer than count, never padded) | N/A |
| Locked | 2 locked colours, count 6, then count 4 | locked colours returned unchanged and flagged, plus 4 / 2 others | more locked than count: `ArgumentError` |
| Mood | Pastel / Muted / Vivid / Dark / Original | the shifted colour moves as Design Notes says and stays in gamut; Original is the identity | N/A |
| EXIF rotation | a fixture re-encoded in-test with orientation 6 | the normalised image equals the upright image rotated | N/A |
| White balance | an in-test image with a warm cast; tap the grey patch | that patch becomes neutral (OKLCH C < 0.01) | N/A |
| Tap-to-pick | normalised (x, y) | 3×3 mean in OKLab at that spot | out of [0, 1]: `RangeError` |
| Transparent | a PNG with alpha < 128 areas | transparent pixels are ignored | all transparent: no colours |
| Bad bytes | not an image | — | `FormatException` |
| Marker | any result colour | carries a normalised (x, y) of its most representative pixel | N/A |
| Speed | each fixture, count 12, on this host | under 1 s, a proxy for a phone | N/A |

**Decisions (from human):**
- Fixture photos are the user's own photos, which the user committed to `test/fixtures/photo_src/` (`cliff_side_sea.jpg`, `hote_view.jpg`, `town.jpg`). The fixture tool prepares small copies, and the tests pin each palette as a snapshot.

</frozen-after-approval>

## Code Map

- `lib/core/color/oklab.dart`: `OkLab`, `OkLch`, `fromLinearRgb`, `toSrgb`, `isInGamut`, `normalizeHue`. `srgb.dart`: `Srgb`, linearise. `ciede2000.dart` and `cielab.dart` (`OkLab.toLab()`). Reuse all of these unchanged.
- `test/core/color/core_purity_test.dart`: scans `lib/core` for Flutter imports, and `image` must stay allowed.
- `pubspec.yaml`: add `image` (^4.x, already in the pub cache) as a runtime dependency.
- `test/fixtures/photo_src/*.jpg`: the user's originals (12 MP phone JPEGs, 2–9 MB). Read them but never modify them.
- `tool/generate_systems.dart`: the existing tool-script style to follow.

## Tasks & Acceptance

**Execution:**
- [x] `pubspec.yaml` -- add `image`
- [x] `tool/prepare_fixture_photos.dart` -- `test/fixtures/photo_src/*` → `test/fixtures/photos/<name>.jpg`, at most 512 px, EXIF orientation only; refuses an empty source folder
- [x] `lib/core/extraction/extraction_constants.dart` -- every tunable
- [x] `lib/core/extraction/normalize.dart` -- `NormalizedImage` (w, h, OKLab pixels, an alpha mask); `normalizeImage(bytes, {longSide = 256})` with EXIF baking and area downscale; `whiteBalance(img, x, y)` using von Kries on linear RGB; `sampleAt(img, x, y)`
- [x] `lib/core/extraction/kmeans.dart` -- seeded k-means++ with fixed (locked) centroids, iteration cap and convergence epsilon; returns centroids, counts and the representative pixel index
- [x] `lib/core/extraction/extractor.dart` -- `ExtractionMode`, `Mood`, `ExtractionRequest`, `ExtractedColor` (original, shifted, prominence, x, y, locked), `ExtractionResult`; `extract()` and `extractInIsolate()`; over-cluster (K = min(2 × count, 24)), dedupe, select, mood
- [x] `test/core/extraction/*_test.dart` -- every matrix row; snapshot JSON per fixture under `test/fixtures/photos/`, regenerated only by `UPDATE_SNAPSHOTS=1`
- [x] `test/fixtures/photos/*` -- the prepared fixture photos and their snapshots

**Acceptance Criteria:**
- Given the committed fixtures, when `flutter test test/core/extraction` runs twice, then both runs pass with identical snapshots.
- Given `exiftool`-style inspection (the `image` package's `decodeJpg(...).exif`) of each committed fixture, when it is read, then only the orientation tag is present.

## Implementation Notes

## Spec Change Log

## Review Triage Log

| # | Layer | Finding | Verdict | Evidence | Route |
|---|-------|---------|---------|----------|-------|
| 1 | blind, verif-gap | Downscale leaks colour from alpha < 128 pixels and drops half-opaque blocks; untested | medium | `normalize.dart:103-119` averages alpha-weighted over every `a > 0` and tests mean alpha; all alpha tests are under 256 px | patch |
| 2 | verif-gap, blind | `ExtractionRequest.whiteBalance` is never exercised through `extract()` | medium | only direct `whiteBalance()` calls are tested | patch |
| 3 | verif-gap | Distinct prominence floor is never exercised | medium | the accent is about 2%, far above 0.5%; removing the filter stays green | patch |
| 4 | edge, blind | `locked` held by reference, so a later mutation bypasses the count check | low | direct: `List.unmodifiable` | patch |
| 5 | blind | Dedupe merges into the first kept cluster, not the nearest | low | distorts prominence; a direct change to the comparison | patch |
| 6 | blind | Marker test only checks the half of the image | low | a marker on another cluster's pixel passes; a direct assertion | patch |
| 7 | blind | Docs say 3×3, but the window is `sampleRadius` | low | direct wording fix | patch |
| 8 | blind, edge | Full 12 MP decode in pure Dart: memory and time unbounded; the speed test only covers 512 px fixtures | medium | the fixture tool took 11–16 s for 3 photos; needs a native reduced-size decode path in story 9 | defer |
| 9 | blind | No API for story 9 to re-extract without decoding again, or to sample from bytes | medium | the needed entry points belong with their consumer in story 9 | defer |
| 10 | blind | ICC profiles ignored; every photo read as sRGB | low | all three fixture originals carry sRGB profiles; Display P3 sources are unverified | defer |
| 11 | blind | Original photos committed with full EXIF, two with GPS coordinates | medium | `town.jpg` and `hote_view.jpg` have GPS latitude/longitude; the user committed them, and the fix rewrites pushed history | user decision |
| 12 | edge, blind | `whiteBalance` coordinates not range-checked when the request is built | low | the `RangeError` still surfaces; the fix adds a guard | reject |
| 13 | edge | NaN locked colours corrupt the clustering | low | locked colours come from earlier extraction output | reject |
| 14 | edge, blind | Distinct returns fewer than `count` colours when few clusters pass the floor | low | by design: never padded, as in the frozen uniform-image row | reject |
| 15 | edge | No pixel-count limit before decoding (decompression bomb) | low | users pick their own photos; folded into #8's native decode | reject |
| 16 | edge, blind | Fixture tool: missing directory, duplicate names, corrupt source, removed sources | low | dev-only script with three known inputs | reject |
| 17 | edge, blind | Wall-clock speed test may be flaky; snapshots may differ on x86 | low | there is no CI yet; the spec requires the speed proxy | reject |
| 18 | blind | Only Dominant + Original is pinned by a snapshot; orientation-tag loss is not caught | low | other modes are covered by synthetic tests; the fixtures have no orientation tag | reject |
| 19 | blind | Locked colours behave inconsistently with nothing to measure | low | prominence 0 either way; cosmetic | reject |
| 20 | edge | `kmeans` with k = 0 or a malformed fixed centroid | low | internal API; the extractor never calls it that way | reject |
| 21 | blind | Spec Implementation Notes are empty | low | the fix edits this build's spec | reject |

## Design Notes

**Selection:**
- Clusters are merged when their ΔE00 is below 4, with prominences summed.
- *Dominant* takes clusters by prominence.
- *Distinct* starts with the most prominent cluster. It then repeatedly adds the cluster that maximises the minimum ΔE00 to those already picked, considering only clusters with prominence ≥ 0.5%.
- Locked colours are picked first.
- Ties break by cluster index.

**Moods** (OKLCH; L in 0..1):

| Mood | Change |
|------|--------|
| Original | none |
| Pastel | L → L + (0.92 − L) · 0.5, C × 0.45 |
| Muted | C × 0.55 |
| Vivid | C × 1.35 |
| Dark | L × 0.7, C × 0.9 |

After any change, C is reduced until the colour is in gamut.

**Seed:** `Random(42)` from `dart:math`, which is deterministic within the Dart VM.

## Verification

**Commands:**
- `dart run tool/prepare_fixture_photos.dart` -- expected: writes the fixtures and is idempotent
- `flutter analyze` -- expected: No issues found
- `flutter test` -- expected: all tests pass
