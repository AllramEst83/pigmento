# HarmonySlot

One position of a harmony (base or offset) resolved to an owned pencil, or clearly marked "No close pencil".

## Anatomy
- Role overline (`label-small`): BASE, +60°, +180°…
- ΔE to the ideal target (`data-xsmall`), absent for the base.
- Swatch bar (full width × 28 dp).
- Pen number + name.
- No-close variant: dashed `grade-far` outline, × glyph, "No close pencil", "nearest 071 at 22.8".

## Sizes
Compact: 3–5 slots share the row (`Expanded`), min 72 dp wide; more than 4 slots wrap to a second row. Tablet strip: full width, stacked. Monochromatic shows 3–5 slots by lightness instead of offsets.

## States
- **Default**, **pressed** (opens the pencil in the wheel), **long-press** (add to Picks, snap haptic), **focus**.
- **No close pencil**: ΔE to nearest > 15 (harmonies.md). v1 shows the marker only; v1.1 adds "Try a layer" (layering mixer).
- **Loading**: never; harmonies are synchronous.

## Dark and light
Card is `surface-container-low` with `outline-variant` border; the dashed state uses `grade-far` in both themes.

## Flutter
`HarmonySlotCard({required HarmonySlot slot})` with `slot.pencil`, `slot.deltaE`, `slot.role`, `slot.isNoClose`. In a `Row` of `Expanded` on compact, a `Column` on the expanded strip.

## Use it when
- Under the wheel and in the expanded right pane. The app currently gives harmony results as a screen-reader sentence and the overlay only; slots are the visible form of that list **[NEW]**.

## Don't use it when
- For extraction matches (MatchRow).
- To show a colour the user does not own (missing pencils never fill a slot; the shopping list covers that).

## On a new screen
Generate slots with the harmony engine; never place a slot without a pencil or the explicit no-close marker.
