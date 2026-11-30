# ExportSheet

The bottom sheet that turns a swatch into a file: pick a format, set its options, check the preview, then save to the gallery or share.

## Anatomy
- Header: `Export “<name>”` (`title-medium`).
- **Format** ChipRow (single choice, as in `export_sheet.dart`): Card · Strip · CSV · JSON · PDF · ASE · GPL.
- **Options** under it, only for the chosen format: Labels FilterChips (Number · Name · HEX · RGB · L*, remembered in settings) for Card and Strip; Horizontal / Vertical SegmentedButton for Strip; A4 / A5 SegmentedButton for PDF (remembered).
- **Preview**: the real card or strip image on `paper`; for PDF a one-line summary ("A4 PDF, 1 page"); for CSV, JSON, GPL a mono text preview (`data-small`) on `surface-container-low`; for ASE "Adobe Swatch Exchange, 6 colours".
- **Actions**: Save to gallery (outlined, images only) and Share (filled).
- ApproxNote: exports carry the "colours approximate" footer.

## Sizes
Compact: modal sheet up to 90 % height, scrolls. Medium/expanded: the same sheet, max width 560, centred **[NEW: a side sheet was considered and dropped to stay close to the code]**.

## States
- Default; exporting (Share shows a 16 dp progress ring, width kept); saved ("Saved to gallery" snackbar); gallery permission missing ("Allow photo access to save to the gallery"); failed ("Could not save: …").

## Dark and light
Sheet `surface-container`, `radius-lg`; previews always on paper.

## Flutter
Existing `features/export/export_sheet.dart` (formats, labels, page size, orientation, preview, gallery, share already work). Restyle only: `bottomSheetTheme`, ChoiceChip / FilterChip themes, the preview frame and the two buttons. Files are built off the UI isolate; EXIF stripped (unchanged).

## Use it when
- From Swatch detail (Export).

## Don't use it when
- For saving a swatch (Save dialog) or sharing the app.

## On a new screen
Keep the format order and the remembered options.
