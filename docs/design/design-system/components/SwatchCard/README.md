# SwatchCard

A saved swatch in the library grid: a full-bleed strip of its pencils, the name, metadata and pen numbers, plus a flag when a pencil is no longer owned.

## Anatomy
- Strip 72 dp: equal segments separated by 1 dp `outline-variant` (`radius-none` inside, card `radius-md`). With a source photo **[NEW]**: the left third shows the photo thumbnail.
- Name `title-small`, meta `body-small` ("Triadic · 3 pencils", "Photo · 6 pencils · 30 Nov").
- Pen numbers `data-xsmall` (first four + "…").
- Not-owned flag (exists: `not-owned-badge`, "Not owned"): slashed glyph + "Not owned" in `grade-far`.
- Meta as in the app: `<date> · <n> colours`; the source (Photo, Harmony, Picks) leads.

## Sizes
Grid `maxCrossAxisExtent: 200`: 2 columns on compact, 3–4 medium, 5–6 expanded. Card height ≈ 160.

## States
- Default, pressed, focus, selected (multi-select: 2 dp `primary` ring + check badge), flagged.

## Dark and light
Card on `surface-container-low` with `outline-variant` border in both themes; the strip is the content.

## Flutter
`SwatchCard` (`features/swatches/swatch_card.dart`) = `Card(elevation 0, shape: RoundedRectangleBorder(radiusMd, side outlineVariant))` + `InkWell`. `cardTheme` sets `color surfaceContainerLow`, `surfaceTintColor transparent`.

## Use it when
- Swatches library. Filter chips as in the app: All · Photo · Harmony · Picks; search "Search name, code or pencil".

## Don't use it when
- For harmony results that are not saved yet (they appear as slots).

## On a new screen
Tap → Swatch detail (push on compact, detail pane on medium/expanded). Long-press → multi-select.
