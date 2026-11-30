---
title: 'Export PNG card, PNG strip, CSV and JSON'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: '53d1cff30c54830953ea486398e93945088b107e'
context:
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/swatches-export.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Saved swatches can't leave the app. CAP-8 (M4) needs a shareable PNG card (the photo with the pencil colours, numbers and names along the bottom) and a PNG strip, plus CSV and JSON data exports.

**Approach:** An Export sheet on the swatch detail screen. It shows a live preview, format choice and label toggles. It renders cards with one Canvas painter, writes CSV and JSON from pure core code, and offers Share (share sheet) and, for PNGs, Save to gallery.

## Boundaries & Constraints

**Always:**
- **One painter:** a single `SwatchCardPainter` (Canvas and `TextPainter`) draws both the preview and the exported PNG, so they match pixel for pixel at the export scale.
- **PNG card layout:**
  - The swatch photo spans the full width at the top, keeping its aspect ratio with a height cap.
  - Below it is a row (or rows) of colour chips. Each chip shows the enabled labels.
  - A footer reads "<brand> <system name>, colours approximate".
  - A swatch with no photo has a chips-only card with the same footer.
- **Labels:**
  - The toggles are pen number (on by default), name, HEX, RGB and L*.
  - Label text is dark on chips with CIELAB L* > 60 and light otherwise. That limit is a named constant.
  - The toggles are persisted, through a settings column in a schema v4→v5 migration.
- **PNG strip:** chips only, horizontal or vertical, with the same labels.
- **CSV:**
  - Columns are `code,name,hex,L*,photo hex,delta E`, one row per entry in swatch order.
  - Quoting follows RFC 4180. The file is UTF-8 with no BOM.
  - ΔE00 is computed between the original colour and the pencil hex, and left blank when there is no original colour. L* and ΔE have 1 decimal.
- **JSON:**
  - `{"format":"pigmento-swatch","version":1,"swatch":{…}}` with every swatch field and entry field (candidates included) except the local id and thumbnail path.
  - `parseSwatchJson(exportSwatchJson(s))` gives back an identical swatch, apart from id and thumbnail.
- **No EXIF anywhere:**
  - PNGs come from `ui.Image.toByteData(format: png)` and are never re-wrapped.
  - Export files go to the temporary directory and are deleted after sharing.
  - The source photo stays in app-private storage.
- **Thumbnails for new swatches** are stored at a long side of up to 1080 px instead of 512, so cards are sharp. Existing swatches keep theirs.

**Never:**
- No JSON import UI. The user skipped it, and the round trip is checked only in code.
- No PDF, .ase or .gpl (story 14).
- No network.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Card | photo swatch with 6 entries, default labels | 1080 px wide PNG: photo, 6 chips each showing its pen number, footer | N/A |
| Card, no photo | a harmony or picks swatch | chips-only card with footer | N/A |
| Many entries | 14 entries | chips wrap to more rows (at most 6 per row); nothing clipped | N/A |
| Labels | toggle name, HEX, RGB and L* on, number off | chips show those labels; the choice persists across restarts | all off: plain colour chips |
| Text flip | chip `#FFFFFF` / `#1A1A1A` | dark text / light text | N/A |
| Long name | a 40-character pencil name | ellipsised inside the chip | N/A |
| Strip | horizontal / vertical | one row / one column of chips | N/A |
| CSV | an entry with a comma or quote in its name, an entry without an original colour | correctly quoted; photo hex and ΔE blank | N/A |
| JSON | any swatch | round trip identical (apart from id and thumbnail) | malformed or other format: `FormatException` |
| Share | Share on any format | the share sheet with a file named `<swatch name>.png/.csv/.json` (filename sanitised) | failure: snackbar "Couldn't export" |
| Gallery | Save to gallery on a PNG | saved to the gallery; "Saved to gallery" | permission denied or failure: snackbar |
| No EXIF | every exported PNG | contains no `eXIf` chunk and no text chunks | N/A |
| Upgrade | v4 database | migrates to v5, keeping swatches and settings | N/A |

**Decisions (from human):**
- The reference card is the photo with the swatch colours and their number and name along the bottom. Pen number is the default label.
- No JSON import for now.

</frozen-after-approval>

## Code Map

- `lib/core/model/swatch.dart`: `Swatch`, `SwatchEntry` and `SwatchCandidate`, which already have value equality and candidate `toJson`/`fromJson`. Put the full swatch JSON in `lib/core/export/swatch_json.dart` and the CSV in `lib/core/export/swatch_csv.dart`, both pure Dart.
- `lib/core/color/` provides `Srgb.fromHex`, `Lab` (L*) and `ciede2000`.
- **Swatch detail:** `lib/features/swatches/swatch_detail_screen.dart` has the app-bar `IconButton`s (around line 412); add Export there. `lib/data/swatches/swatch_repository.dart` resolves the thumbnail file (`swatchDirectoryProvider`).
- `lib/features/extract/thumbnail.dart`: `thumbnailMaxLongSide = 512`, which becomes 1080.
- **Settings:** `lib/data/db/app_database.dart` is at schema v4, using the `from < N` migration pattern. `lib/data/settings/settings_repository.dart` is the pattern for the label settings and their provider.
- `ColorSystem.brand` / `.name` come from `activeSystemProvider` or the repository's `loadSystem(swatch.systemId)` (use the swatch's system for the footer).
- **Packages:** `path_provider` is already a dependency; add `share_plus` (13.3.1 is in the pub cache). Add `gal` for saving to the gallery (pub.dev is reachable), along with its Android manifest needs.
- **Tests:** `test/helpers/collection_harness.dart` (`setTestView`) and the golden pattern in `test/goldens/wheel_golden_test.dart`.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/export/swatch_json.dart`, `swatch_csv.dart` -- export and parse JSON, export CSV
- [x] `lib/data/db/app_database.dart` (+ generated), `settings_repository.dart` -- `exportLabels` with the v5 migration and a provider
- [x] `lib/features/export/swatch_card_painter.dart` -- the card and strip layout, label rules, text flip, footer; `renderCardPng(...)` via `PictureRecorder` at 1080 px
- [x] `lib/features/export/export_sheet.dart` -- format choice, label toggles, strip orientation, preview, Share and Save to gallery; temp files cleaned up
- [x] `lib/features/export/exporter.dart` -- an interface over share_plus and gal, with a fake for tests
- [x] `lib/features/swatches/swatch_detail_screen.dart` -- Export action; `lib/features/extract/thumbnail.dart` → 1080
- [x] `test/core/export/*_test.dart` -- the CSV and JSON rows
- [x] `test/features/export_sheet_test.dart` -- labels persisted, share and gallery calls through the fake, filenames, failure snackbars, no-EXIF check on the bytes
- [x] `test/goldens/swatch_card_golden_test.dart` + PNGs -- the card preview at phone (400 dp) and tablet (1000 dp) sizes, with photo and without, plus a vertical strip

**Acceptance Criteria:**
- Given a photo swatch, when Card is exported with default labels, then the PNG shows the photo, one chip per entry with its pen number, and the footer, and matches the golden.
- Given any export, when its bytes are scanned, then there is no EXIF or metadata chunk.

## Implementation Notes

- Labels are an `ExportLabel` enum in `lib/core/export/export_labels.dart`, stored in `app_settings.export_labels` as comma-separated names (default `number`, empty string = all off).
- Strips use a fixed chip of 240 × 200 px with 24 px margins and 12 px gaps, so they grow with the entry count instead of squeezing chips into 1080 px. Strips have no footer.
- A photo taller than the 1080 px cap is centre-cropped (no distortion). Label lines that would not fit in a chip are dropped rather than clipped; each line is single-line with an ellipsis.
- The sheet hosts its own `ScaffoldMessenger` so snackbars show on top of the sheet, not behind it.
- Each share writes into a fresh `<temp>/pigmento_export_*` folder that is deleted after the share call returns (share_plus copies the file into its own cache first on Android).
- New thumbnails are encoded at up to 1080 px, but the decoded Extract photo is itself capped at `photoMaxLongSide` (1024), so new thumbnails are at most 1024 px in practice.
- JSON dates are written as UTC ISO 8601 and parsed back to local time; the parsed swatch has id 0 and no thumbnail.
- Goldens were recorded on Windows; the existing wheel goldens were recorded on Linux, so goldens differ by platform.

## Spec Change Log

## Review Triage Log

| # | Finding | Verdict | Route | Evidence |
|---|---------|---------|-------|----------|
| 1 | Snackbar on disposed sheet messenger after dismiss mid-export | medium | patch | `_snack` runs after awaits with no `mounted` guard; the messenger is the sheet's own and dies with it. |
| 2 | Footer shows raw system id if exported before system loads | medium | patch | `ready` ignores `colorSystemProvider`; the fallback footer is `'<systemId>, colours approximate'`. |
| 3 | Label toggle before stored labels load overwrites them | low | patch | `_storedLabels` is the default until the stream emits; chips are live meanwhile; one-line disable. |
| 4 | Export ignores optimistic entries (e.g. delete in undo window) | medium | patch | Detail screen shows `_entries` (`_optimistic ?? swatch.entries`) but passes `swatch`. |
| 5 | File name can end in dots after truncation / start with space after dot strip | low | patch | Order of trim and regex in `exportFileName`; direct correction. |
| 6 | Real photo loader and `shouldRepaint` untested | medium | patch | Both test files override `exportPhotoLoaderProvider`; nothing calls `shouldRepaint`. |
| 7 | `PlatformExporter` permission mapping untested | medium | defer | Needs gal channel mocking; better on device. |
| 8 | Goldens recorded on Windows vs Linux wheel goldens | medium | defer | Pre-existing project-wide platform split. |
| 9 | Very long strips/cards exceed 32768 clamp or GPU texture limit | maybe-false | defer | Clamp is real above ~129 entries; texture-limit failure needs a device with a small max texture size. |
| 10 | Empty swatch exports a blank image | low | reject | Rare (last entry deleted) and the output is valid, not broken. |
| 11 | Old 512 px thumbnails upscale; new ones cap at 1024 not 1080 | low | reject | Intent keeps existing thumbnails; 1024→1080 is a 1.05× stretch. |
| 12 | CSV lacks note/system columns | false | reject | Columns are fixed by the frozen intent. |
| 13 | CSV formula injection | low | reject | Fields are pencil codes/names from catalogue data; no import UI. |
| 14 | JSON hex accepts whitespace/lowercase unnormalised | low | reject | Own exports are always `#RRGGBB`; no import UI. |
| 15 | Errors swallowed without logging | low | reject | All paths surface a snackbar or a no-photo card; no named harm. |
| 16 | `Icons.ios_share` vs `share_outlined` | low | reject | Cosmetic; both are Material icons. |
| 17 | Gallery name via substring | false | reject | `exportFileName` always ends in `.png`; the substring is exact. |
| 18 | CSV/JSON preview recomputed per rebuild | low | reject | A few entries; negligible cost. |
| 19 | Spec logs empty / ACs unticked | false | reject | Logs are filled by this review step; deviations are in Implementation Notes. |
| 20 | No tests for temp write / render failures | low | reject | Share failure path is covered by the same catch; extra seams add surface. |

## Design Notes

**Card geometry (1080 px wide):**
- The photo is capped at 1080 px high and keeps its aspect ratio.
- Chips are `(1080 − 2·24 − (n − 1)·12) / n` wide, with n = min(entries, 6) per row, and 200 px high.
- The pen number is drawn at 44 px bold, other labels at 24 px.
- The footer is 64 px with 24 px text.

**Preview:** the same painter in a `FittedBox`.

## Verification

**Commands:**
- `dart run build_runner build --delete-conflicting-outputs` -- expected: succeeds
- `flutter analyze` -- expected: No issues found
- `flutter test` -- expected: all tests pass

**Manual checks:**
- On a device:
  - Share a card into a chat app.
  - Save to the gallery and confirm the image appears.
  - Compare the card with the user's reference look.
