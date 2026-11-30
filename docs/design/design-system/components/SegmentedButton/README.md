# SegmentedButton

Two to four mutually exclusive modes shown side by side, used for ring mode, wheel model, extraction mode and sort.

## Anatomy
- Container: 1 dp `outline`, `radius-md` + 1, 1 dp inner padding.
- Segment: `label-medium`; selected = `surface-container-high` fill, bold label and a 14 dp check glyph.
- Equal widths.

## Sizes
Height 36 (48 touch via padding). Max 4 segments on compact; labels ≤ 12 characters.

## States
- Enabled, hover, focus (ring around the segment; ← → move), pressed, selected, disabled (whole control at `opacity-disabled`).

## Dark and light
Selected fill steps up a surface level in both themes; never `primary`, so it does not compete with filled actions.

## Flutter
`SegmentedButton<T>` with `segmentedButtonTheme` (`side outline`, `selectedBackgroundColor surfaceContainerHigh`, `shape RoundedRectangleBorder(radiusMd)`, `showSelectedIcon: true`).

## Use it when
- Hue / Value rings, Painter's RYB / OKLCH, Dominant / Distinct, Sort (Prominence · Lightness · Hue · Pen no.), PDF size (A4 / A5).

## Don't use it when
- Navigation between screens (use the nav bar or tabs).
- On/off (use a Switch).

## On a new screen
Place it full width in panels, or flanked by the wheel's rotate buttons.
