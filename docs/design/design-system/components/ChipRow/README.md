# ChipRow

A single horizontal row of filter or choice chips for groupings and quick toggles, scrolled sideways on compact and wrapped in side panels.

## Anatomy
- Chip: 32 dp tall (48 dp touch target via padding), `radius-md`, 1 dp `outline`, label `label-medium` (12/16 bold) in sentence case, optional 16 dp leading icon.
- Selected: filled `primary` with `on-primary` label and a leading check.
- Row: 8 dp gap, 16 dp start and end padding, fades nothing (no gradient edge).

## Sizes
Height 32; min width 48. On compact the row scrolls; on medium and expanded inside a panel it wraps.

## States
- Enabled, hover (state layer 8 %), focus (ring), pressed (12 %), selected (filled + check), disabled (`opacity-disabled`, no border change).
- Single-choice rows (groupings) use `ChoiceChip`; independent toggles (Value check, Tap to pick) use `FilterChip` with an icon.

## Dark and light
Border `outline` passes 3:1 in both themes.

## Flutter
`ChoiceChip` / `FilterChip` styled by `chipTheme` (`side: BorderSide(color: outline)`, `selectedColor: primary`, `checkmarkColor: onPrimary`, `shape: RoundedRectangleBorder(radiusMd)`, `labelStyle: labelMedium`). Row = `SingleChildScrollView(scrollDirection: horizontal)` on compact, `Wrap` elsewhere.

## Use it when
- Wheel groupings, Extract quick toggles, Swatches filters (by system, has photo, harmony type).

## Don't use it when
- More than 8 options (use a menu).
- Actions that change data (use buttons).

## On a new screen
Keep labels to 1–2 words. Put the row directly under the app bar or at the top of a panel section with a `label-small` overline.
