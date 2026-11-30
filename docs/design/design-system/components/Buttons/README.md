# Buttons

Four button emphases and an icon button, all graphite, so actions never borrow a hue from the pencils.

## Anatomy
- **Filled** (`primary` / `on-primary`): the one committed action per view (Save, Export, Re-match, Add to swatch).
- **Tonal** (`primary-container`): secondary actions beside a filled one.
- **Outlined** (1 dp `outline`): options and cancel-adjacent actions (Add pencil).
- **Text**: low emphasis (Cancel, Skip, Undo in dialogs).
- **Icon button**: 24 dp icon in a 48 dp target, always with a tooltip and semantics label.
- Label `label-large`, optional 18 dp leading icon, `radius-md`.

## Sizes
Height 40 (48 touch), full-width 48 in bottom action areas on compact. Min width 64.

## States
- Enabled, hover (8 % `on-surface` state layer), focus (`focus-ring`), pressed (12 %), disabled (container 12 %, label 38 %), loading (label replaced by a 16 dp progress ring, width kept).

## Dark and light
Filled flips between near-white (dark) and near-black (light); all labels ≥ 4.5:1.

## Flutter
`FilledButton`, `FilledButton.tonal`, `OutlinedButton`, `TextButton`, `IconButton` with their `*ButtonTheme`s setting `shape: RoundedRectangleBorder(radiusMd)`, `minimumSize: Size(64, 40)`, `textStyle: labelLarge`, `tapTargetSize: padded`.

## Use it when
- Any action. One filled button per view at most.

## Don't use it when
- For toggles (Switch, chips) or navigation between destinations.
- With a pencil colour as the container.

## On a new screen
Pick the emphasis by consequence: commit → filled, alternative → tonal/outlined, dismiss → text.
