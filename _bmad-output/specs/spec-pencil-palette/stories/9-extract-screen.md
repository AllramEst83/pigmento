---
title: 'Extract screen'
type: 'feature'
created: '2026-11-30'
status: 'ready-for-dev'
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
- [ ] `pubspec.yaml`, `AndroidManifest.xml` -- dependencies and the uCrop activity
- [ ] `lib/core/extraction/normalize.dart` -- `normalizeRgba(w, h, rgba)`, with tests
- [ ] `lib/features/extract/photo_source.dart` -- `PhotoSource` (pick from camera or gallery, crop), the platform implementation and a provider
- [ ] `lib/features/extract/photo_loader.dart` -- orientation read, native reduced decode, rotation, RGBA → `NormalizedImage`, and encoding the stored copy on an isolate
- [ ] `lib/features/extract/extract_store.dart` -- stores and restores the last photo and settings JSON in app support; an interface with a fake for tests
- [ ] `lib/features/extract/extract_controller.dart` -- Riverpod state: image, request, result, sort, swaps, value check, white-balance mode; matching and duplicate merging; extraction on an isolate with a busy flag
- [ ] `lib/features/extract/extract_screen.dart`, `extract_controls.dart`, `swatch_strip.dart`, `photo_view.dart` -- the UI from the matrix rows, with the shimmer
- [ ] `lib/features/wheel/wheel_controller.dart` -- `selectPencil(code)`
- [ ] `test/features/extract_screen_test.dart` -- every matrix row, using a fake `PhotoSource`/store that serves fixture JPEGs (including one re-encoded with orientation 6)
- [ ] `test/features/extract_controller_test.dart` -- matching, duplicates, sort, lock, tap-to-pick, restore

**Acceptance Criteria:**
- Given a fixture photo, when it is picked, then the strip shows 6 owned pencils with grades. Changing the count to 8 doesn't decode again: the loader's decode count stays at 1.
- Given the extract tab at 400, 700 and 1000 dp, when a photo is loaded, then the controls are a sheet on compact and a panel otherwise.

## Implementation Notes

## Spec Change Log

## Review Triage Log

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
