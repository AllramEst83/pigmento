---
title: 'Extract screen'
type: 'feature'
created: '2026-11-30'
status: 'done'
baseline_commit: '41a5838d4b5721d7a2e66540c517374e9d5234fe'
route: 'dispatch'
review_loop_iteration: 0
context:
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/photo-extraction.md'
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/adaptive-layout.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The extraction engine (story 8) has no screen. CAP-3 and CAP-4 need the user to pick a photo, see its colours matched to owned pencils, and tune the result.

**Approach:**
- The Extract tab picks a photo (camera or gallery), crops it, and decodes it natively at reduced size.
- It stores an EXIF-free copy and runs the engine on an isolate behind a shimmer.
- It shows the photo with markers and a matched swatch strip, plus one adaptive controls widget.

## Boundaries & Constraints

**Always:**
- **Decoding:** read only the orientation tag from the picked bytes. Decode natively at long side ≤ 1024 with `ui.ImageDescriptor`/`instantiateCodec` and a target size (never a full-size Dart decode). Bake the orientation into the pixels.
- **Engine input:** a new entry point that takes RGBA (`normalizeRgba` → `NormalizedImage`). The engine runs through `Isolate.run`.
- **Reuse:** count, mode, mood, lock and tap-to-pick changes reuse the same normalised image; the photo is never decoded again for them.
- **Storage:**
  - Photos are stored only in app-private storage (`path_provider` application support directory).
  - The stored copy is re-encoded from pixels, so it has no EXIF.
  - Nothing is written to the gallery.
- **Matching:**
  - Each colour's mood-shifted OKLab is matched with `Matcher(activePalette).match(lab, count: 3)`.
  - Grades come from `match_thresholds.dart`.
  - Results update live when the palette changes.
- **Controls:** one controls widget. It is a modal bottom sheet opened from a button on compact widths, and a permanent side panel at 600 dp and above.
- **Platform isolation:** the picker, cropper and storage sit behind interfaces, so tests use fakes.
- **Accessibility:** touch targets are at least 48 dp. Each swatch has a semantics label with the pencil code, name and grade.

**Never:**
- No swatch saving, library or long-press-to-swatch (story 10).
- No value-study bands (story 12) and no shopping list (story 13).
- No writing to the gallery or the network.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Empty | no photo yet | Camera and Gallery buttons | N/A |
| Pick | gallery, then crop confirmed | shimmer, then the photo with numbered markers and a strip of 6 swatches (count default 6, Dominant, Original) | the picker is cancelled: stay as before |
| Crop cancelled | the user backs out of the crop | uses the uncropped photo | N/A |
| Big photo | a 12 MP JPEG with orientation 6 | shown upright; stored copy ≤ 1024 px and EXIF-free | undecodable: snackbar "Couldn't read that photo" |
| Swatch | any colour | photo colour on top, pencil below, code, name, grade (Great/Close/Far) | empty palette: "No pencils to match" message |
| Top-3 swap | tap a swatch, pick candidate 2 | the swatch shows that pencil; the choice is kept until re-extraction or a palette change | N/A |
| Duplicate pencil | two colours match the same pencil | one swatch with both photo colours, plus a "next best: code name" alternative to split them | N/A |
| Count / mode / mood | slider 3–12, Dominant/Distinct, the 5 moods | re-extracted from the kept image; locked colours stay | N/A |
| Sort | prominence / lightness / hue / pen number | the strip is reordered; marker numbers follow the strip order | N/A |
| Lock | lock a swatch, change the count | that colour survives unchanged | N/A |
| Tap-to-pick | tap a spot on the photo | adds that exact spot (`sampleAt`) as a locked colour | over the count limit: snackbar "Unlock or remove a colour first" |
| Value check | toggle on | photo and swatches shown in greyscale, with L* on each swatch | N/A |
| Harmony | "Harmony" on a swatch | goes to the Wheel with that pencil selected (outer slot rotated to the pointer, or a neutral selected) | N/A |
| White balance | "Neutral spot" mode, then tap | re-extracts with that spot's white balance | N/A |
| Restore | app restarted after an extract | the last photo and settings reopen | missing or corrupt files: empty state, no crash |
| Layout | 400 / 700 / 1000 dp wide | compact: photo, strip, Controls button; medium: photo and strip left, controls panel right; expanded: controls, photo, strip | N/A |

**Decisions (from human):**
- Crop uses `image_cropper`, the native uCrop activity.
- "Harmony from a swatch" opens the Wheel with that pencil selected; it reuses story 7's overlay.
- The last extract (stripped photo copy and settings) reopens after a restart, until a new photo replaces it.

</frozen-after-approval>

## Code Map

**Engine and maths** (reuse; add only the RGBA entry point):
- `lib/core/extraction/extractor.dart`: `ExtractionRequest` (count, mode, mood, locked, whiteBalance), `extractFromImage` and `applyMood`.
- `lib/core/extraction/normalize.dart`: `NormalizedImage`, `normalizeImage`, `sampleAt` and `whiteBalance`.
- Add `normalizeRgba` beside `normalizeImage`, sharing the downscale.
- `lib/core/matching/matcher.dart` `Matcher.match` and `match_thresholds.dart` `gradeFor`. `lib/core/color/*`: L*, hue and `toHex`.

**App code:**
- `lib/features/pencils/collection_providers.dart` `activePaletteProvider`. `lib/features/pencils/pencil_tile.dart` `colorFromHex` to reuse.
- `lib/features/wheel/wheel_controller.dart`: add `selectPencil(code)`. It rotates through `WheelRotationNotifier.set(layout.rotationFor(i))` when the code is on the outer ring, and otherwise sets the neutral selection.
- `lib/app/routes.dart` `AppRoutes.wheel`. `lib/ui/breakpoints.dart`. `lib/features/extract/extract_screen.dart` is a placeholder to replace.

**Packages and Android:**
- `pubspec.yaml`: add `image_picker`, `image_cropper` and `path_provider` (pub.dev is reachable). `image` is already there; use it only for the orientation read (`decodeJpgExif`) and for encoding the stored copy on the isolate.
- `android/app/src/main/AndroidManifest.xml`: add the uCrop activity that `image_cropper` requires.
- The APK can't be built on this host, so the user verifies on a device.

**Tests:**
- `test/helpers/collection_harness.dart` (`setTestView`, `collectionOverrides`), `test/core/extraction/test_images.dart` (`pngOf`), and the fixtures in `test/fixtures/photos/`.

## Tasks & Acceptance

**Execution:**
- [x] `pubspec.yaml`, `AndroidManifest.xml` -- dependencies and the uCrop activity
- [x] `lib/core/extraction/normalize.dart` -- `normalizeRgba(w, h, rgba)`, with tests
- [x] `lib/features/extract/photo_source.dart` -- `PhotoSource` (pick from camera or gallery, crop), the platform implementation and a provider
- [x] `lib/features/extract/photo_loader.dart` -- orientation read, native reduced decode, rotation, RGBA → `NormalizedImage`, and encoding the stored copy on an isolate
- [x] `lib/features/extract/extract_store.dart` -- stores and restores the last photo and settings JSON in app support; an interface with a fake for tests
- [x] `lib/features/extract/extract_controller.dart` -- Riverpod state: image, request, result, sort, swaps, value check, white-balance mode; matching and duplicate merging; extraction on an isolate with a busy flag
- [x] `lib/features/extract/extract_screen.dart`, `extract_controls.dart`, `swatch_strip.dart`, `photo_view.dart` -- the UI from the matrix rows, with the shimmer
- [x] `lib/features/wheel/wheel_controller.dart` -- `selectPencil(code)`
- [x] `test/features/extract_screen_test.dart` -- every matrix row, using a fake `PhotoSource`/store that serves fixture JPEGs (including one re-encoded with orientation 6)
- [x] `test/features/extract_controller_test.dart` -- matching, duplicates, sort, lock, tap-to-pick, restore

**Acceptance Criteria:**
- Given a fixture photo, when it is picked, then the strip shows 6 owned pencils with grades. Changing the count to 8 doesn't decode again: the loader's decode count stays at 1.
- Given the extract tab at 400, 700 and 1000 dp, when a photo is loaded, then the controls are a sheet on compact and a panel otherwise.

## Implementation Notes

- **Orientation:** the Flutter engine's codec (Skia) already applies the EXIF orientation when decoding through `ImageDescriptor.encoded`; it reports post-orientation width/height and returns upright pixels. Rotating again per the tag would double-rotate. `PhotoLoader` therefore probes once (a 2 × 1 JPEG tagged orientation 6) and only bakes the tag in with `orientRgba` when the engine did not. On this host the engine always orients, so the Dart rotation is a tested fallback (`orientRgba` is checked against `image`'s `bakeOrientation` for all 8 values).
- **Stored copy:** `last_photo.jpg` (JPEG q90, encoded on the isolate from the decoded pixels, no APP1) and `last_settings.json` in `<app support>/extract/`, written via temp file + rename.
- **Robustness (review fixes):**
  - Any failure from pick, crop, read or decode becomes "Couldn't read that photo".
  - A failed extraction clears the shimmer and shows "Couldn't extract the colours".
  - Camera and Gallery are disabled while busy, and a pick that a newer one has replaced is dropped.
  - Store writes run one at a time. The settings carry `photoId` (an FNV-1a hash of the stored photo); on restore, settings with a mismatched id lose their locked colours and white balance.
  - Restore first tries `PhotoSource.retrieveLost()` (`ImagePicker.retrieveLostData` on Android).
- **Per-photo vs kept settings:** a new photo clears locked colours, white balance and swaps; count, mode, mood, sort and value check carry over.
- **Locking** does not re-extract by itself; the locked colours are fixed centroids on the next extraction (count, mode, mood, tap-to-pick, white balance). Lowering the count below the number of locked colours is refused with the same "Unlock or remove a colour first" snackbar.
- **Harmony:** `WheelRotationNotifier.selectPencil(code)` returns false if the wheel layout is not loaded yet; in the app the Wheel branch is always built first, so its layout is live.
- **Tests:** widget tests drive decoding and isolate work with `tester.runAsync` (`act` in `test/helpers/extract_harness.dart`); the 12 MP-class case uses `test/fixtures/photo_src/cliff_side_sea.jpg` (4000 × 1848) with an orientation-6 APP1 spliced in.

## Spec Change Log

## Review Triage Log

| # | Layer | Finding | Verdict | Evidence | Route |
|---|-------|---------|---------|----------|-------|
| 1 | blind, edge | A failed extraction leaves `busy` true (permanent shimmer) and raises an unhandled error | medium | `_extract` has no catch; `_updateSettings` doesn't await it | patch |
| 2 | blind, edge | Picker, crop, read, orientation-probe and post-decode errors escape raw; native objects leak | medium | only `PhotoDecodeException` is caught; the probe runs outside the mapped try | patch |
| 3 | blind, edge | Overlapping picks race; buttons stay enabled while busy | medium | no generation check after `loader.load` | patch |
| 4 | blind, edge, verif-gap | Settings writes share one `.tmp`; the pick chain saves stale settings; the photo and its settings aren't paired | medium | `_write` uses `name.tmp`; the `.then(saveSettings(captured))` chain | patch |
| 5 | blind | The count slider re-extracts and writes on every drag step | medium | `onChanged` → `setCount` | patch |
| 6 | blind | `retrieveLostData()` is never called, so camera shots are lost when Android kills the activity | medium | image_picker's documented Android requirement | patch |
| 7 | blind | "Neutral spot" is armed inside a modal sheet that covers the photo on compact widths | medium | the sheet stays open; only the semantics label changes | patch |
| 8 | blind, edge | Harmony ignores `selectPencil` returning false | low | direct: a snackbar | patch |
| 9 | blind | `setSort`/`setValueCheck` write even when unchanged | low | direct early return | patch |
| 10 | verif-gap | The screen's own `restore()` call is never exercised | medium | the harness pre-restores and `restore()` is memoised | patch |
| 11 | verif-gap | A second pick's reset of per-photo settings is untested | medium | every test picks once | patch |
| 12 | verif-gap, blind | `FileExtractStore` is untested | medium | every test uses `MemoryExtractStore` | patch |
| 13 | blind | Weak value-check and sort assertions | low | `expect(p, isNotNull)`; nothing asserted for Hue or Pen number | patch |
| 14 | blind | Tap-to-pick and white balance are unusable with a screen reader | low | tapping at a position is inherently visual; swatch actions stay accessible | reject |
| 15 | blind | `ExtractSettings.fromJson` ignores `version` and accepts NaN | low | single schema version; values come from our own writes | reject |
| 16 | blind | The `orientRgba` fallback path is untested through `load` | low | the engine rotates on both hosts; `orientRgba` is unit-tested | reject |
| 17 | blind | The uCrop theme is not a project style | maybe-false | settled by the on-device check | reject |
| 18 | blind | The view re-matches on every unrelated state change | low | about 12 colours × 80 pencils; cheap | reject |
| 19 | blind | A restore re-derives colours from the re-encoded copy | low | small drift for unlocked colours only; locked colours are exact | reject |
| 20 | edge | Tap-picking an already locked colour adds it twice | low | needs an exact repeat spot; the fix adds a guard | reject |
| 21 | edge | Stale indices from a swatch sheet left open across a re-extraction or palette change | low | the controls can't be reached while the modal sheet is open | reject |
| 22 | edge | White balance armed with no photo stays armed | low | the switch only shows with a photo loaded | reject |
| 23 | edge | Restore can overwrite settings changed before it finishes | low | restore runs at tab open, before any interaction | reject |

## Design Notes

- **Duplicates:** after matching, colours with the same top pencil code are grouped in strip order. The group shows its photo colours side by side above the pencil. "Split" moves the second colour to its next-best unused candidate.
- **Native decode:**
  1. `ImmutableBuffer.fromUint8List`, then `ImageDescriptor.encoded`, which gives the width and height.
  2. `instantiateCodec` with the target size on the long side.
  3. `toByteData(rawRgba)`.
  4. Rotate per the EXIF tag (1, 3, 6, 8, plus the mirrored values).
- **Value check:** a greyscale `ColorFilter.matrix` on the photo; swatches use `Lab.l` to draw grey and show L*.

## Verification

**Commands:**
- `flutter analyze` -- expected: No issues found
- `flutter test` -- expected: all tests pass

**Manual checks:**
- On a device:
  - the camera and gallery pick, then crop (uCrop opens and is dark-themed);
  - a 12 MP photo shows within about 1–2 s;
  - the app restores after a restart.
