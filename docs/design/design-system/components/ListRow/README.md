# ListRow

The settings and list row family: radio rows (including the theme selector), switch rows and navigation rows, all 56–64 dp with full-row tap targets.

## Anatomy
- Leading control (radio 20 dp in a 48 dp slot) or none.
- Title `title-small`, subtitle `body-small` `on-surface-variant`.
- Trailing: Switch, chevron, value text, or a 72 × 40 preview (theme selector).
- Section overline `label-small` above groups; `outline-variant` dividers.

## Sizes
Min height 56 (one line) / 64 (two lines); grows with font scale.

## States
- Enabled, hover, focus (ring around the row), pressed, selected (radio filled), disabled (38 %).
- **Theme selector [NEW control]**: System · Dark · Light (+ future named themes after a divider). Each preview shows the theme's `surface`, a 5-pencil strip (010 030 070 140 220) and a `primary` bar; System shows half dark, half light.

## Dark and light
Radio and switch use `primary`; switch off-state uses `outline` (3:1).

## Flutter
Existing rows in `settings_screen.dart`: Colour system, Box, Wheel model, Haptics ("Ticks as the wheel turns"), Walkthrough, Debug (removed before release). New: Theme. `ListTile`, `RadioListTile<String>`, `SwitchListTile` with `listTileTheme` (`minVerticalPadding 8`, `titleTextStyle titleSmall`, `subtitleTextStyle bodySmall`), `radioTheme`, `switchTheme` (`thumbColor`, `trackColor`, `trackOutlineColor outline`). Theme selector = `ThemeSelector` built from `pigmentoThemes` in `settings_screen.dart`.

## Use it when
- Settings, onboarding choices (system, box), export format list.

## Don't use it when
- For pencils (PencilTile) or swatches (SwatchCard).

## On a new screen
Group rows under an overline; put the most-used setting first.
