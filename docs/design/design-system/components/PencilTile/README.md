# PencilTile

A grid tile for one pencil in My pencils and the onboarding box preview, showing its collection state with a word and a badge, not just colour.

## Anatomy
- PencilSwatch (md, full tile width × 64 dp).
- Pen number (`data-medium`), name (`title-small`, one line, ellipsis).
- State caption (`body-small`) and badge in the top-right corner of the swatch.

## Sizes
Tile min width 96 dp, height ≈ 120 dp; grid uses `SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 112)`: 3 columns on a 360 dp phone, 4 on 412, 6–8 on medium, 10+ on expanded. Gap `space-2`.

## States
| State | Visual | Caption |
| --- | --- | --- |
| Owned | solid swatch | "Owned" (hidden unless Show all is on) |
| Missing | dashed outline in pencil colour, no fill, text in `on-surface-variant` | "Missing" |
| Override (exists: `override-badge`, "Measured colour") | diamond badge | "Measured" |
| Loose single **[NEW]** (from `UserCollection.added`) | plus badge | "Single" |
| Lost **[NEW]** (from `UserCollection.removed`) | 55 % fill, slashed circle in `grade-far` | "Lost" |
| Selected (edit mode) | 2 dp `primary` ring + check badge | — |
| Pressed / hover | Material state layer over the whole tile | — |
| Focus | `focus-ring` around the tile | — |

## Dark and light
Swatches identical; badges sit on `surface-container-low`, so they stay legible on any pencil.

## Flutter
`PencilTile` = `InkWell` (radius `radius-md`) → `Column`. As in `pencil_tile.dart`, tapping never toggles ownership: it opens the pencil sheet (`pencils_screen.dart`) with code, name, hex ("measured override; chart …" when overridden) and the "I own this" switch. Edit mode with multi-select is **[NEW]**. Semantics: "070 Scarlet, owned. Double-tap to remove from collection."

## Use it when
- My pencils grid, onboarding box preview, the shopping list detail.

## Don't use it when
- In the wheel or match results (they use bars, rows and slots).
- For anything other than a single pencil.

## On a new screen
Feed it a `PencilEntry` (code, name, colour, state). Put tiles in a max-extent grid; never fix the column count.
