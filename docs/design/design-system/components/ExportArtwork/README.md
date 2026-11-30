# ExportArtwork

The printed look of PNG cards and PDF sheets: always on white `paper`, pen numbers in mono, and one small brand footer with the "approximate" line.

## Anatomy
- **PNG card** (1080 × 1350 px, 4:5): photo top (cover-crop, 52 %), swatch name `title-medium`, a row of equal columns: colour block, pen number (`data-medium`), name (`body-small`), and the toggled labels (hex, RGB, L*) in `data-small` `on-paper-variant`. Text never sits on the colour; it sits on paper below it, so no flip logic is needed **[NEW]**. Today `swatch_card_painter.dart` prints the labels on each chip and flips them dark or light at an L* threshold (`darkLabelAboveLightness`); that stays valid if you prefer it, and only the chip label layout changes.
- **PNG strip**: columns only, horizontal (1080 × 360) or vertical (360 × n·180).
- **PDF A4 / A5** (`swatch_pdf.dart`): header with name and date, photo, a table (swatch 18 mm, pen number, name, hex, L*, ΔE), then "Shopping list" of missing pencils that would improve matches, footer on every page.
- **Footer**: today `<brand> <system name>, colours approximate` in #555555 on a 64 px band. **[NEW]** brand: app icon 16 dp (monochrome `on-paper`), "Pigmento" `title-small`, right-aligned "Caran d'Ache Supracolor Soft, colours approximate" `body-small` `on-paper-variant`, above a hairline.

## Sizes
Margins 4 % of width; column gap 0.5 %; up to 12 columns (two rows past 8).

## States
- With photo, without photo (strip grows to fill), with note per entry (italic `body-small` under the name).

## Dark and light
Identical in every theme: exports ignore the app theme.

## Flutter
`swatch_card_painter.dart` (PNG, `CustomPainter` → `PictureRecorder`), `swatch_pdf.dart` (`pdf` package, Noto Sans + Noto Sans Mono embedded). Update the goldens in `test/goldens/`.

## Use it when
- Every image or document leaving the app.

## Don't use it when
- On screen as UI (the swatch detail hero borrows only the paper mat, not the layout).

## On a new screen
Keep the footer text exactly; use the colour system's own name for other ranges.
