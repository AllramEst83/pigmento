---
title: 'Export PNG card, PNG strip, CSV and JSON'
type: 'feature'
created: '2026-11-30'
status: 'draft'
route: 'dispatch'
review_loop_iteration: 0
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
- **Packages:** `share_plus` (13.x, cached) and `path_provider` are already there. Add `gal` for saving to the gallery (pub.dev is reachable), along with its Android manifest needs.
- **Tests:** `test/helpers/collection_harness.dart` (`setTestView`) and the golden pattern in `test/goldens/wheel_golden_test.dart`.

## Tasks & Acceptance

**Execution:**
- [ ] `lib/core/export/swatch_json.dart`, `swatch_csv.dart` -- export and parse JSON, export CSV
- [ ] `lib/data/db/app_database.dart` (+ generated), `settings_repository.dart` -- `exportLabels` with the v5 migration and a provider
- [ ] `lib/features/export/swatch_card_painter.dart` -- the card and strip layout, label rules, text flip, footer; `renderCardPng(...)` via `PictureRecorder` at 1080 px
- [ ] `lib/features/export/export_sheet.dart` -- format choice, label toggles, strip orientation, preview, Share and Save to gallery; temp files cleaned up
- [ ] `lib/features/export/exporter.dart` -- an interface over share_plus and gal, with a fake for tests
- [ ] `lib/features/swatches/swatch_detail_screen.dart` -- Export action; `lib/features/extract/thumbnail.dart` → 1080
- [ ] `test/core/export/*_test.dart` -- the CSV and JSON rows
- [ ] `test/features/export_sheet_test.dart` -- labels persisted, share and gallery calls through the fake, filenames, failure snackbars, no-EXIF check on the bytes
- [ ] `test/goldens/swatch_card_golden_test.dart` + PNGs -- the card preview at phone (400 dp) and tablet (1000 dp) sizes, with photo and without, plus a vertical strip

**Acceptance Criteria:**
- Given a photo swatch, when Card is exported with default labels, then the PNG shows the photo, one chip per entry with its pen number, and the footer, and matches the golden.
- Given any export, when its bytes are scanned, then there is no EXIF or metadata chunk.

## Implementation Notes

## Spec Change Log

## Review Triage Log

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
