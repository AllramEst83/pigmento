# PencilSwatch

The atom of Pigmento: one pencil colour in a square well with a 1 dp inset hairline, always paired with its pen number somewhere nearby.

## Anatomy
- Fill: the pencil hex (or its override).
- Well: 1 dp inset `swatch-well` hairline, inside the shape so the size never changes.
- Optional overlays: selection ring (1.6 dp `wheel-pointer`, 3 dp gap), focus ring (`focus-ring`), status badge (not owned), split top/bottom for a photo↔pencil pair (`swatch-divider` 1 dp).

## Sizes
| Size | dp | Where |
| --- | --- | --- |
| xs | 16 | inline in text, the Picks tray |
| sm | 24 | chips, alternatives, settings theme previews |
| md | 44 | list rows, harmony slots, tiles |
| lg | 64 | readout on tablet, swatch hero |

Corner `radius-sm` (4). The swatch itself is never smaller than 16 dp; its tap target is the row or tile around it (≥ 48 dp).

## States
- **Default**: solid.
- **Selected**: ring outside, never a change of fill.
- **Focus**: `focus-ring` 2 dp, offset 2.
- **Missing** (in "Show all 120"): no fill, 1.5 dp dashed outline in the pencil colour; label "Missing".
- **Not owned** (in a saved swatch): fill at `opacity-not-owned`, slashed-circle badge in `grade-far`.
- **Photo / pencil pair**: photo colour top 45 %, pencil bottom 55 % (the spec order).
- **Disabled**: does not exist; a swatch is information, not a control.

## Dark and light
Identical fill in both themes (colours are content). Only the hairline alpha changes: `swatch-well` is white 18 % on dark and black 18 % on light, so 001 White keeps an edge on light and 009 Black on dark.

## Flutter
`PencilSwatch({required Color color, double size = 44, PencilSwatchState state, Color? photoColor})`: a `DecoratedBox` with `BoxDecoration(color, borderRadius: radiusSm)` plus a foreground `DecoratedBox` drawing the inset border, and `CustomPaint` for the dashed and slashed states. Wrap in `Semantics(label: "070 Scarlet")` only where no text label is next to it; otherwise `ExcludeSemantics`.

## Use it when
- Any time a pencil colour is shown, at any size.
- The photo↔pencil pair in extraction results.

## Don't use it when
- As a button by itself (wrap it in a tile, row or chip that has text).
- For UI colour previews such as theme options (use a plain `DecoratedBox`; theme previews are not pencils).
- Without a pen number visible on the same screen region.

## On a new screen
Pick the size from the table, put the pen number in `data-medium` to its right or below, and choose the state from the collection model (`owned`, `missing`, `notOwned`). Never set its colour from a theme token.
