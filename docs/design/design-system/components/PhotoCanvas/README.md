# PhotoCanvas

The reference photo surface in Extract: numbered markers for each extracted colour, tap-to-pick, a greyscale value check and the value-study view.

## Anatomy
- Photo, fit to width (`radius-sm`, 1 dp `outline` frame) on `surface-dim` letterboxing.
- Markers: 20 dp square `surface-container-low` badges with the index in `data-xsmall`, 1.2 dp `on-surface` border, placed on the pixel the colour came from.
- Tap-to-pick: the existing loupe (`photo_loupe.dart`) shows the sampled pixels enlarged while the finger is down; release adds the colour. Restyle only: 1 dp `outline` ring, crosshair in `on-surface`.
- Neutral spot (white balance, `photo_view.dart`): a banner "Tap a neutral grey or white spot" with Cancel; once set, the controls show "White balance set" and Reset.
- Value check: the photo and every swatch switch to greyscale; rows show L* instead of hex.
- Value study: 3–5 posterised bands, each labelled with its mapped pencil and L* (text flips on the band).

## Sizes
Compact: full content width, max 40 % of the screen height. Medium: left pane. Expanded: centre pane, letterboxed.

## States
- Empty (EmptyState with Camera / Gallery), cropping (system cropper), extracting (the app's "Working" shimmer over the photo + skeleton list), result, value check, value study, error (EmptyState error).

## Dark and light
Frame and markers follow tokens; the photo is never tinted.

## Flutter
`PhotoCanvas` (`features/extract/`), `InteractiveViewer` for pinch-zoom (max 4×), `CustomPaint` for markers, `ColorFiltered(ColorFilter.matrix(luminance))` for value check (cheap; no shader).

## Use it when
- Extract only.

## Don't use it when
- For swatch thumbnails (use a plain cropped image).

## On a new screen
Keep marker numbers in sync with MatchRow indexes after any sort.
