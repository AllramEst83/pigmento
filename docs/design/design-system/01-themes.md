# Themes

How a theme is defined, registered, selected and checked. Goal from the brief: **adding a theme means adding one token file.**

## The token schema

A theme is one `PigmentoTokens` value: every colour role in this system (M3 roles plus extension roles), its brightness and identity. Spacing, radius, type, motion and sizes are **shared** across themes and are not part of a theme file.

JSON form (documentation and tooling; the Dart file is the source the app compiles):

```json
{
  "id": "graphite_dark",
  "label": "Dark",
  "brightness": "dark",
  "colors": {
    "surface": "#111214",
    "on-surface": "#E8E9EB",
    "...": "every role in the Colors view, no omissions"
  }
}
```

Required keys: `id` (snake_case, unique), `label` (shown in Settings, British English, sentence case), `brightness` (`dark` | `light`), and **all 48 colour roles**. There are no optional colours: a missing role is a build error, never a silent fallback.

## Naming convention

- Theme ids: `<family>_<brightness>`, e.g. `graphite_dark`, `graphite_light`. A future named theme that exists in one brightness only still carries it: `studio_light`.
- Files: `lib/ui/themes/<id>.dart`, each exporting one `const PigmentoTokens <camelId>`.
- Role names: kebab-case here and in JSON, camelCase in Dart (`surface-container-high` → `surfaceContainerHigh`).

## The registry

`lib/ui/themes/theme_registry.dart` lists every theme once:

```dart
const List<PigmentoThemeSpec> pigmentoThemes = [
  PigmentoThemeSpec(id: 'graphite_dark', label: 'Dark', tokens: graphiteDark),
  PigmentoThemeSpec(id: 'graphite_light', label: 'Light', tokens: graphiteLight),
];

/// The pair used by "System" (follows the OS setting).
const systemPair = (dark: 'graphite_dark', light: 'graphite_light');
```

`buildTheme(PigmentoTokens t)` (in `lib/ui/theme.dart`) is the only place that turns tokens into `ThemeData`: it fills `ColorScheme`, attaches `PigmentoColors` and `PigmentoText`, and sets every component sub-theme. Widgets read semantic tokens only (`Theme.of(context).colorScheme.surface`, `context.pigmento.gradeGreat`), never a raw `Color(0x…)`.

## How to add a theme (checklist)

1. Copy `graphite_dark.dart` to `lib/ui/themes/<id>.dart`, rename the constant, change values.
2. Add one line to `pigmentoThemes`.
3. Run `flutter test test/ui/theme_test.dart`. The existing test checks that both themes are Material 3, have the right brightness and that primary is near-grey (RGB spread < 0.15); this system extends it into a contract over every registered theme **[NEW]**, which fails the build unless the theme meets the rules below.
4. Add golden images for the wheel and the export card in the new theme.

## Rules every theme must meet (enforced by the contract test)

1. **Neutral swatch grounds:** `surface`, `surface-dim`, `surface-container-lowest` … `surface-container-highest` have OKLCH chroma ≤ 0.010. A theme can be warm or cool only within that limit.
2. **Paper stays white:** `paper` = `#FFFFFF`, `on-paper` contrast ≥ 7:1. Exports must not change with the theme.
3. **Contrast:** every pair in the README contrast table at its minimum (4.5:1 text, 3:1 boundaries, focus, icons) in this theme.
4. **Grades are distinguishable without hue:** `grade-great`, `grade-close`, `grade-far` each ≥ 4.5:1 on `surface` and `surface-container-low`, and the glyphs are unchanged.
5. **`error` is not used for grades**, and no role equals a pencil colour within ΔE00 5 of the selected-ring colour (the ring must read on any pencil, so `wheel-pointer` is always the theme's on-surface extreme).
6. **Accent is graphite or very low chroma:** `primary` chroma ≤ 0.04. Hue belongs to pencils.

## Theme choice in Settings [NEW control]

`app.dart` stops hard-coding `ThemeMode.dark` (its comment already says "Dark only until the Settings story adds a theme choice"). The choice is stored next to the existing settings in `data/settings/settings_repository.dart` (Drift settings row; a new `themeId` column and migration). Settings → Appearance gains **Theme**, a radio list (not a dropdown, so each option can show a preview):

| Option | Behaviour |
| --- | --- |
| System | `ThemeMode.system`, using `systemPair` |
| Dark | `graphite_dark` |
| Light | `graphite_light` |
| *(future named themes)* | listed below a divider, each with its brightness in the subtitle |

Each row: radio (48 dp), label `title-small`, subtitle `body-small` ("Follows your phone", "Default"), and a 72 × 40 dp preview chip on the right: that theme's `surface` with a 5-pencil strip (010, 030, 070, 140, 220) and a 2 dp `primary` bar. Selection applies immediately with a 200 ms cross-fade (none with reduced motion) and is stored with the other settings. Default for a fresh install: **Dark** (dark first), not System. See *Settings* in Screens.
