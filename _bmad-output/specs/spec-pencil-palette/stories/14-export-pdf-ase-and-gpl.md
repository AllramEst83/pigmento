---
title: 'Export PDF, .ase and .gpl'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: 'd36ab034fd406d345d6716fb44d3c9a2bcd71bb4'
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** CAP-8 (M5) needs three more swatch exports:
- a printable A4 or A5 PDF sheet with the photo, the swatches and a shopping list of missing pencils;
- an Adobe Swatch Exchange (.ase) palette;
- a GIMP palette (.gpl).

The palettes are for Procreate, Photoshop, GIMP and Krita.

**Approach:** The .ase and .gpl encoders are pure Dart in `lib/core/export/`. The PDF sheet is built with the `pdf` package, which `stack.md` already plans. All three join the existing Export sheet as new formats and use the same Share flow and file naming.

## Boundaries & Constraints

**Always:**
- **The .gpl encoder** (`lib/core/export/swatch_gpl.dart`) writes:
  - the header `GIMP Palette`, then `Name: <swatch name>`, `Columns: 0` and `#`;
  - then one line per entry: `R G B<TAB><code> <name>`, with each channel right-aligned in 3 characters;
  - UTF-8 without a BOM and LF line endings.
- **The .ase encoder** (`lib/core/export/swatch_ase.dart`) writes:
  - signature `ASEF`, version 1.0 and a block count;
  - one group-start block named after the swatch, one colour block per entry (name `<code> <name>`, model `RGB `, three big-endian float32 values 0–1, type global), and a group-end block;
  - names as UTF-16BE with a null terminator and a length that counts it.
- **Both palettes:** entries go in swatch order with the pencil `hex`. Both encoders are deterministic and unit tested against hand-computed bytes and text.
- **The PDF sheet** (`lib/features/export/swatch_pdf.dart`):
  - Contents, top to bottom: the swatch name, the photo thumbnail (aspect kept, only when the swatch has one), and a swatch table (colour box, code, name, hex, L*).
  - Then the shopping list section, then the footer `<brand> <system name>, colours approximate` (the same `cardFooter` text as the PNG card).
  - It fits A4 and A5 portrait with 15 mm margins. The table flows onto more pages when needed, and every page carries the footer.
- **No EXIF anywhere:** the photo is decoded and re-encoded before it goes into the PDF. PDF metadata holds only the title and `Pigmento` as creator: no author and no dates beyond what the package requires.
- **Export sheet formats:** PDF (`application/pdf`), ASE (`application/octet-stream`, extension `ase`) and GPL (`text/plain`, extension `gpl`). The file name comes from `exportFileName`. PDF shows an A4/A5 choice, and the choice is remembered (in settings, default A4).
- **Save to gallery** stays PNG-only. The label toggles stay PNG-only.
- **Fonts:** the PDF embeds a font that covers the system's names (e.g. "Payne's grey", accented names). No network font fetch.

**Never:**
- No change to the PNG, CSV and JSON exports.
- No import of .ase or .gpl.
- No network.
- No packages beyond `pdf`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| GPL happy | 3-entry swatch | header, 3 lines `R G B\tcode name`, LF | N/A |
| ASE happy | 3-entry swatch | bytes match hand-computed blocks; block count 5 | N/A |
| Non-ASCII name | "Rouge écarlate" | ASE UTF-16BE correct; GPL UTF-8; PDF renders the glyph | N/A |
| No photo | swatch without thumbnail | PDF without photo area; no crash | N/A |
| Long swatch | 40 entries on A5 | table continues on page 2+; footer on each page | N/A |
| Nothing to buy | shopping section empty | section reads "Nothing to buy" | N/A |
| A5 choice | pick A5, reopen sheet | A5 still selected; PDF page is A5 | N/A |
| Export fails | write throws | existing "Couldn't export" snackbar | caught |

**Decisions (from human):**
- **Shopping section, two lists:**
  - "Not owned": this swatch's entries whose pencil the user does not own (`notOwnedCodes`), shown with code and name.
  - "Would match better": story 13 suggestions (`buildShoppingList`) using only this swatch's `originalHex` targets, the active palette and the catalogue. Each shows code, name and "ΔE a → b".
  - Each list reads "Nothing to buy" when empty. When the swatch belongs to another colour system than the active one, both lists read "Nothing to buy".
- **No Print button:** the PDF goes through Share only. `printing` is not added.
- The spec stays whole despite being over the token guide.

</frozen-after-approval>

## Code Map

- `lib/features/export/export_sheet.dart`:
  - `ExportFormat` enum (label, extension, mimeType, `isPng`): add `pdf`, `ase` and `gpl`.
  - `_bytes()` and `_text()`: route the new formats.
  - `_share()`: the temp folder, `exportFileName` and `exporter.shareFile` flow. Reuse it as is.
  - The strip `SegmentedButton<bool>` is the pattern for the A4/A5 picker.
  - The preview (around line 365) handles non-PNG formats with a text preview. For PDF, show a short summary (e.g. "A4 PDF, 2 pages").
- `lib/features/export/swatch_card_painter.dart:58-60` -- `cardFooter(brand, systemName)`: reuse the text.
- `lib/features/export/export_sheet.dart:52` -- `exportPhotoLoaderProvider` decodes the thumbnail into a `ui.Image`. For the PDF, read the PNG bytes via `toByteData(format: png)`, which also strips EXIF.
- `lib/core/export/swatch_csv.dart` -- the style for core encoders and their tests. `lib/core/export/export_file_name.dart` -- `exportFileName(name, ext)`.
- `lib/core/color/cielab.dart` -- `Lab.fromHex(hex).l` for L*. `lib/core/color/srgb.dart` -- `Srgb.fromHex` for RGB bytes and floats.
- `lib/features/swatches/swatch_card.dart:17-35` -- `ownershipProvider` and `notOwnedCodes(swatch, systemId, codes)`.
- `lib/core/shopping/shopping_list.dart` -- `buildShoppingList`, `ShoppingTarget.fromHex`. `lib/features/pencils/collection_providers.dart` -- `catalogueProvider` and `activePaletteProvider`.
- `lib/data/settings/settings_repository.dart` -- the `exportLabels` setting from story 11 is the pattern for storing the page size. Prefer a key/value setting over a schema change. If a column is unavoidable, migrate v5 → v6 like story 11 did.
- Fonts: check `assets/` and `pubspec.yaml` for a bundled TTF. If there is none, add one font (e.g. Noto Sans Regular/Bold, OFL licence) under `assets/fonts/` with its licence file.
- Tests: `test/core/export/` (CSV/JSON tests), `test/features/export_sheet_test.dart`, `test/helpers/`.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/export/swatch_gpl.dart` and `swatch_ase.dart`, with tests in `test/core/export/`: byte- and text-exact against hand-computed fixtures, non-ASCII names, an empty-name fallback, and determinism.
- [x] `pubspec.yaml`: add `pdf`, plus the font asset if needed.
- [x] `lib/features/export/swatch_pdf.dart`: `Future<Uint8List> buildSwatchPdf(spec)` with page format, swatch, photo PNG bytes, footer and the shopping section.
- [x] `lib/data/settings/settings_repository.dart`: page size setting and provider.
- [x] `lib/features/export/export_sheet.dart`: the new formats, the A4/A5 picker, routing and the preview text.
- [x] `test/features/export_pdf_test.dart` and the export sheet tests:
  - the PDF starts with `%PDF`, has the expected page count for A4 and A5, and contains no `Exif`;
  - sharing each new format passes the right extension and MIME type to the fake exporter;
  - the A4/A5 choice persists.

**Acceptance Criteria:**
- Given a saved swatch, when the user exports GPL and opens it in GIMP or Krita, then the palette lists every entry with its code and name in swatch order.
- Given a swatch with a photo, when the user exports an A4 PDF, then the sheet shows the photo, the swatch table, the shopping section and the approximate-colours footer.

## Implementation Notes

## Spec Change Log

## Review Triage Log

| # | Source | Finding | Verdict | Route | Evidence |
|---|--------|---------|---------|-------|----------|
| 1 | VG, BH | PDF content (footer per page, shopping titles, "Nothing to buy", items) never asserted | medium | patch | Tests check only %PDF, page count, MediaBox, metadata, Exif; deleting the footer callback keeps all green. |
| 2 | VG | Sheet → PDF wiring (footer, notOwned, betterMatches) untested | medium | patch | Sheet tests check name/MIME/size only; no test captures the spec handed to the renderer. |
| 3 | BH | Seven formats in a horizontal scroll; PDF/ASE/GPL off-screen on phones | medium | patch | Implementer confirmed the overflow; tests reach segments via scrolling helpers. |
| 4 | BH, ECH | card goldens changed despite "no change to PNG export" | false | reject | The six goldens screenshot the whole Export sheet (pumpSheet); the exported-card golden `swatch_card_export.png` is unchanged. |
| 5 | BH | diff omits OFL.txt and the spec | false | reject | Deliberately excluded from the review diff (licence text, claims file). |
| 6 | BH, ECH | shopping sections recomputed on every build; malformed originalHex throws | low | reject | One swatch's targets × 120 items is negligible; originalHex is always canonical (Srgb.toHex or validated JSON import). |
| 7 | BH, ECH, VG | preview cache key uses list lengths only; share renders twice | low | reject | Only the "N pages" summary can go stale; the shared file is rendered fresh. |
| 8 | BH, ECH | failed PDF render silent in preview; font load failure cached | low | reject | Bundled asset load and render failures are not realistic; share failure already shows "Couldn't export". |
| 9 | BH, ECH | blank swatch name gives empty PDF title | false | reject | Names are validated non-empty on save and rename (save_swatch_dialog.dart:58, swatch_repository.dart:202). |
| 10 | ECH | palette error / missing collection lists all entries as Not owned | false | reject | PDF export is gated on `shoppingLoaded` (export_sheet.dart:419-423); CollectionMissing cannot co-exist with a saved swatch of the active system in normal use. |
| 11 | ECH | emoji / unsupported glyphs render as boxes | low | reject | Pencil names are ASCII; only user-typed emoji in swatch names; fix adds a fallback font. |
| 12 | ECH | ASE name > 65534 UTF-16 units overflows length | low | reject | Unreachable with real names. |
| 13 | ECH | U+2028/U+0085 not collapsed in GPL names | low | reject | Not typable in normal use. |
| 14 | BH | shopping-section logic lives in a UI file and imports shopping_screen.dart | low | reject | Coupling only; move is more than a direct correction. |
| 15 | BH | no dedicated v5→v6 migration test; textEnum throws on unknown value | low | reject | Existing migration tests run through v5→v6; unknown enum names need a downgrade. |
| 16 | BH | setPdfPageSize failure swallowed; pre-load gating untested | low | reject | Same pattern as export labels (story 11); rare. |
| 17 | BH | GPL `text/plain` / ASE octet-stream may be renamed or pasted by Android share targets | maybe-false | defer | Needs a device check sharing .gpl to Files/Drive/Krita. |
| 18 | BH, VG | OFL licence registration untested | low | defer | VG disposition defer; registration lives in main(), not testable without a refactor. |
| 19 | BH | PDF metadata /CreationDate, /Producer not asserted | low | reject | Spec allows package-required fields. |

## Verification

**Commands:**
- `flutter analyze` -- expected: No issues found
- `flutter test test/core/export test/features/export_pdf_test.dart test/features/export_sheet_test.dart` -- expected: all pass
- `flutter test` -- expected: only the 10 known Windows failures

**Manual checks:**
- Open the exported .gpl in GIMP or Krita and the .ase in Krita or Photoshop.
- Print the A4 and A5 PDFs (or view them at 100 %).
