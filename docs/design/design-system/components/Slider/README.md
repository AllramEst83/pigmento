# Slider

A discrete slider for the colour count (3–12) and the analogous spread (15–45°), with the current value always printed in mono beside the label.

## Anatomy
- Overline label (`label-small`) and value (`data-medium`) on one line above.
- Track 4 dp: active `primary`, inactive `surface-container-highest`; a 2 dp tick at every step.
- Thumb 20 dp `primary` with a 4 dp `surface` halo.
- Min / max labels (`data-xsmall`) below.

## Sizes
Track height 4, thumb 20, touch height 48. Full width of its panel.

## States
- Enabled, dragging (value label stays above, no floating bubble), focus (ring around the thumb; ← → change one step), disabled (analogous spread when another harmony is active: `opacity-disabled` with the hint "Only for Analogous").
- Each step fires `selectionClick()`.

## Dark and light
Same tokens both themes.

## Flutter
`Slider(divisions: hi - lo)` with `sliderTheme`: `trackHeight 4`, `activeTrackColor primary`, `inactiveTrackColor surfaceContainerHighest`, `thumbColor primary`, `tickMarkShape RoundSliderTickMarkShape(2)`, `showValueIndicator: never` (the value is printed). Wrap in `Semantics(value: "7 colours")`.

## Use it when
- Colour count in Extract controls; analogous spread in Wheel controls; value study bands (3–5).

## Don't use it when
- Continuous values (Pigmento has none).
- Fewer than 3 options: use a SegmentedButton.

## On a new screen
Always print the value; always label min and max.
