# Pigmento Instrument

The design system for **Pigmento**, an offline Android planning tool for coloured-pencil artists (phone, foldable, tablet). The direction is **Instrument**: graphite chrome that behaves like a precise measuring tool, so the only colour on screen belongs to real pencils.

Built from the Pigmento specs (`_bmad-output/specs/spec-pencil-palette/`), the code in `lib/` (checked file by file on 30 Nov 2026, see *Code check*), and the real Caran d'Ache Supracolor Soft data (`assets/systems/cda_supracolor_soft.json`). Every mockup and preview uses real pens: 070 Scarlet, 240 Lemon yellow, 007 Dark grey and so on.

**How to use this system (people and agents).** Read this page first, then the sections in order: *Themes*, *Motion and haptics*, *Screens*, *Patterns*, *Implementation handoff*, *Open questions*, *Code check*. Each component has its own guidelines and live preview. Values come from `tokens.json`, never from screenshots. Items marked **[NEW]** are not in the specs and need Kay's approval; the full list is in *Open questions*.

## Principles

1. **The pencil colours are the content.** Every surface a colour can sit on is neutral graphite (OKLCH chroma ≤ 0.010, checked below). The only accent is `primary`, a near-white (dark) or near-black (light) graphite used for interaction: selection, filled buttons, focus. Nothing is tinted for decoration.
2. **Results are always real pencils.** Wherever a colour appears, its pen number is beside it (`data-medium`, mono), and its name where there is room. A bare hex is never a result; hex is secondary metadata.
3. **Approximate, quietly and always.** Chart hex values are approximations. One pattern everywhere: a `≈` glyph in `data-small` plus one line of `body-small` in `on-surface-variant` (see the *Notes* component). Exports carry the footer "Caran d'Ache Supracolor Soft, colours approximate".
4. **Never colour alone.** Every state that matters has a word and a shape as well as a colour (matrix below). In a colour app this is not optional: users may be judging the very colours we would use as signals.
5. **Measurable, not decorative.** The wheel is a polar chart with labelled rings and degree ticks; harmonies are visible geometry; grades show their ΔE. If a number drives a decision, show it in mono.
6. **Dark first, light equal.** Dark is the default theme and the first token value. Light passes the same checks.

## Content and voice

- British English: colour, grey, centre, favourite. Sentence case everywhere, including buttons ("Re-match to my pencils").
- Lead with the pen number, then the name: **070 Scarlet**. Never "Scarlet (070)".
- Grades are words first: "Great", "Close", "Far", then the ΔE in mono: `Great 4.7`.
- Be literal about what the app knows: "No close pencil" (not "No match"), "No longer in your collection" (not "Missing"), "Colours approximate".
- Numbers: ΔE to one decimal, L* as an integer, percentages as integers, angles with `°`.
- Empty states say what to do next in one line, with one action.

## Never colour alone: the state matrix

| State | Colour token | Shape / glyph | Words |
| --- | --- | --- | --- |
| Match Great (ΔE ≤ 5) | `grade-great` | circle with check | "Great 4.7" |
| Match Close (≤ 10) | `grade-close` | circle with double wave | "Close 7.6" |
| Match Far (> 10) | `grade-far` | triangle with ! | "Far 12.0" |
| No close pencil (ΔE > 15) | `grade-far` | dashed slot outline with × | "No close pencil", nearest pen + ΔE |
| Pencil owned | (none) | solid swatch | — |
| Pencil missing (Show all) | `opacity-missing` | dashed outline, hollow | "Missing" label on tile |
| Pencil lost (removed from box) **[NEW]** | `grade-far` | slashed circle glyph | "Lost" |
| Loose single (added) **[NEW]** | `on-surface` | plus badge | "Single" |
| Colour override (exists in code) | `on-surface` | small diamond badge | "Measured" |
| Swatch entry not owned | `warning-container` row + `opacity-not-owned` | slashed circle | "No longer owned" |
| Selected (wheel, tile, chip) | `wheel-pointer` / `primary` | 1.6 dp ring or filled chip + check | announced by screen reader |
| Locked swatch | `on-surface` | closed padlock vs open | "Locked" (semantics) |
| Low-chroma base (chroma < 0.04) | `grade-far` | triangle | "This pencil is nearly neutral, so hue harmonies are unreliable." |
| Focus | `focus-ring` | 2 dp ring, 2 dp offset | — |

## Colour

Colour roles map 1:1 to Material 3 `ColorScheme` roles, plus a `PigmentoColors` theme extension for what M3 does not cover (swatch wells, paper, grades, warning, wheel). The full list, with values for both themes and a usage note each, is in the Colors view (from `tokens.json`).

- **Surfaces** step up in lightness only (`surface` → `surface-container-highest`). Swatches sit on any of them; a 1 dp `swatch-well` inset hairline keeps white, black and near-surface pencils edged.
- **Interaction** uses `primary` (graphite). Filled = committed action; outlined with `outline` = option; tonal (`primary-container`) = secondary action.
- **Grades and warnings** use a blue/neutral/orange trio that differs in lightness as well as hue, and is always paired with a glyph and word. `error` (red) is reserved for system failures and is never a grade.
- **Paper** (`#FFFFFF`) is the export and print ground in every theme, and the mat of the swatch-detail hero strip. It is the only place a pencil colour sits on white on screen.

### Neutrality check (surfaces behind swatches)

Rule: every surface role must have OKLCH chroma ≤ 0.010. Measured:

| Surface role | Dark chroma | Light chroma |
| --- | --- | --- |
| `surface` | 0.0044 | 0.0017 |
| `surface-dim` | 0.0027 | 0.0046 |
| `surface-container-lowest` | 0.0027 | 0.0000 |
| `surface-container-low` | 0.0042 | 0.0013 |
| `surface-container` | 0.0064 | 0.0034 |
| `surface-container-high` | 0.0085 | 0.0046 |
| `surface-container-highest` | 0.0098 | 0.0052 |

### Contrast (WCAG 2.2 AA)

Body text 4.5:1, large text (≥ 24 px) and control boundaries, focus rings and icons 3:1. All pairs pass in both themes:

| Pair | Foreground | Background | Dark | Light | Needs |
| --- | --- | --- | --- | --- | --- |
| Body text | `on-surface` | `surface` | 15.43 | 16.30 | 4.5:1 |
| Secondary text | `on-surface-variant` | `surface` | 8.32 | 6.99 | 4.5:1 |
| Secondary text on nav, panels | `on-surface-variant` | `surface-container-low` | 7.89 | 7.32 | 4.5:1 |
| Secondary text in sheets | `on-surface-variant` | `surface-container` | 7.25 | 6.68 | 4.5:1 |
| Secondary text on selected rows | `on-surface-variant` | `surface-container-high` | 6.40 | 6.22 | 4.5:1 |
| Control boundary | `outline` | `surface` | 4.34 | 3.79 | 3.0:1 |
| Control boundary in sheets | `outline` | `surface-container` | 3.78 | 3.63 | 3.0:1 |
| Filled button label | `on-primary` | `primary` | 15.24 | 16.36 | 4.5:1 |
| Selected chip / indicator vs ground | `primary` | `surface` | 15.24 | 14.98 | 3.0:1 |
| Tonal button label | `on-primary-container` | `primary-container` | 9.24 | 13.41 | 4.5:1 |
| Great tag | `grade-great` | `surface` | 10.22 | 6.43 | 4.5:1 |
| Close tag | `grade-close` | `surface` | 11.04 | 6.99 | 4.5:1 |
| Far tag | `grade-far` | `surface` | 9.26 | 5.44 | 4.5:1 |
| Great tag on panel | `grade-great` | `surface-container-low` | 9.69 | 6.73 | 4.5:1 |
| Far tag on panel | `grade-far` | `surface-container-low` | 8.78 | 5.69 | 4.5:1 |
| Not-owned label on warning row | `grade-far` | `warning-container` | 7.81 | 5.24 | 4.5:1 |
| Warning body | `on-warning-container` | `warning-container` | 11.71 | 11.81 | 4.5:1 |
| Row text on warning row | `on-surface` | `warning-container` | 13.01 | 15.71 | 4.5:1 |
| Snackbar text | `inverse-on-surface` | `inverse-surface` | 11.35 | 12.21 | 4.5:1 |
| Snackbar Undo | `inverse-primary` | `inverse-surface` | 8.61 | 11.22 | 4.5:1 |
| Error banner | `on-error-container` | `error-container` | 7.24 | 13.26 | 4.5:1 |
| Focus ring | `focus-ring` | `surface` | 10.22 | 6.43 | 3.0:1 |
| Wheel scale labels | `wheel-tick` | `surface` | 8.32 | 6.99 | 4.5:1 |
| Wheel pointer | `wheel-pointer` | `surface` | 15.43 | 16.30 | 3.0:1 |
| Export text | `on-paper` | `paper` | 17.79 | 17.79 | 4.5:1 |
| Export secondary | `on-paper-variant` | `paper` | 7.51 | 7.51 | 4.5:1 |

`wheel-grid` and `outline-variant` are decorative and deliberately below 3:1; they are never the only boundary of a control.

## Typography

Two open-licensed, bundleable families: **Noto Sans** (Regular 400, Bold 700; already in `assets/fonts/` and embedded in the PDF, but **not** registered as a font family in `pubspec.yaml`, so the app UI renders in Roboto today; registering it is part of this system) and **Noto Sans Mono** **[NEW]** (Regular 400 and SemiBold 600, SIL OFL, to bundle in `assets/fonts/`). Mono is used for every pen number, hex, L*, ΔE, percentage and angle, so columns line up and digits never shift while the wheel spins. Sans styles map to Material `TextTheme`; mono styles live in the `PigmentoText` theme extension.

| Style | Font | Size / line | Weight | Tracking | Flutter role | Use |
| --- | --- | --- | --- | --- | --- | --- |
| `display-small` | Noto Sans | 36/44 | 700 | -0.01em | `displaySmall` | Empty-state numerals and onboarding box sizes. |
| `headline-small` | Noto Sans | 24/32 | 700 | -0.01em | `headlineSmall` | Onboarding step titles, dialog titles on expanded. |
| `title-large` | Noto Sans | 20/28 | 700 | -0.01em | `titleLarge` | App bar titles. |
| `title-medium` | Noto Sans | 16/24 | 700 | 0em | `titleMedium` | Section titles, swatch names in cards, dialog titles. |
| `title-small` | Noto Sans | 14/20 | 700 | 0em | `titleSmall` | Pencil names in rows, slot titles. |
| `body-large` | Noto Sans | 16/24 | 400 | 0em | `bodyLarge` | Long text: onboarding copy, empty-state body. |
| `body-medium` | Noto Sans | 14/20 | 400 | 0em | `bodyMedium` | Default body and list text. |
| `body-small` | Noto Sans | 12/16 | 400 | 0em | `bodySmall` | Captions, metadata, the approximate note. |
| `label-large` | Noto Sans | 14/20 | 700 | 0em | `labelLarge` | Buttons. |
| `label-medium` | Noto Sans | 12/16 | 700 | 0em | `labelMedium` | Chips, nav labels (selected), segmented buttons. |
| `label-small` | Noto Sans | 11/16 | 700 | 0.08em | `labelSmall` | OVERLINES in uppercase: section labels like HARMONY, slot roles, grade words in tags. |
| `data-large` | Noto Sans Mono | 22/28 | 600 | 0em | `PigmentoText.dataLarge` | The pen number in the wheel readout and swatch hero. |
| `data-medium` | Noto Sans Mono | 14/20 | 600 | 0em | `PigmentoText.dataMedium` | Pen numbers in rows, tiles, slots. |
| `data-small` | Noto Sans Mono | 12/16 | 400 | 0em | `PigmentoText.dataSmall` | Hex, L*, percentages. |
| `data-xsmall` | Noto Sans Mono | 11/14 | 600 | 0em | `PigmentoText.dataXSmall` | ΔE values inside grade tags, wheel scale labels. |

- All sizes are in sp and scale with the system font size. Layouts are checked at 200 %: rows grow taller, never truncate the pen number; names may ellipsise.
- `label-small` is the only uppercase style, for overlines. Never set body text in caps.
- Pen numbers keep leading zeros (`001`, `009`).

## Spacing, shape, elevation

- **Spacing:** 4 dp base (`space-1` = 4). Screen margins `space-4` (compact) and `space-6` (medium, expanded). Lists use 0 gap and `outline-variant` dividers.
- **Shape:** small radii, square-ish: `radius-sm` 4 for swatches and tags, `radius-md` 6 for buttons, chips, cards, `radius-lg` 12 only for sheets and dialogs. The wheel's bars and the photo are square-edged.
- **Elevation:** tonal, not shadowed. Two shadow levels exist only for floating layers: `elevation-1` (sheet, snackbar, menu) and `elevation-2` (dialog). Material `surfaceTintColor` is set to transparent everywhere so nothing picks up a tint.

## Iconography

- Today the app uses **Material Icons** (outlined set, filled when selected): `palette_outlined`, `colorize_outlined`, `grid_view_outlined`, `edit_outlined`, `settings_outlined`, `help_outline`, `lock`/`lock_open`, `shopping_cart_outlined`, `ios_share`, `photo_camera_outlined`, `photo_library_outlined`, `tune`, `drag_handle`, `check_circle_outline`, `warning_amber_outlined`, `block`, `autorenew` and others. That set is fine and stays the default.
- Optional upgrade **[NEW]**: **Material Symbols Outlined**, weight 300, grade 0, optical size 24, via the bundled `material_symbols_icons` package (offline), for a lighter stroke that matches the hairline chrome. Same names, so it is a find-and-replace.
- Mapping used in the mockups: `palette` → replaced by a custom **wheel** glyph for the Wheel destination, `colorize` (Extract), `grid_view` (Swatches), `edit` (My pencils), `settings`, `help`, `arrow_back`, `more_vert`, `lock`/`lock_open`, `drag_indicator`, `chevron_left/right`, `swap_horiz`, `ios_share`, `photo_camera`, `image`, `tune`, `crop`, `contrast`, `my_location` (tap to pick), `sort`, `search`, `filter_list`, `undo`, `content_copy`, `delete`, `shopping_cart`, `info`.
- **Custom glyphs** **[NEW]** (drawn by one small `CustomPainter`, `PigmentoGlyph`, so they scale and theme like icons): `wheel` (destination), `grade-great` (circle + check), `grade-close` (circle + double wave), `grade-far` (triangle + !), `not-owned` (circle + slash), `pointer` (wheel index). These carry meaning in the state matrix, so they must never be swapped for look-alikes.
- Icons are 24 dp in a 48 dp target; 18 dp inside chips and tags.

## Brand on exports

Exports are printed on `paper`. Today the PNG footer reads `<brand> <system name>, colours approximate` and carries no brand. **[NEW]** The brand appears once, small: the wordmark "Pigmento" in `title-small` with the app icon at 16 dp, bottom-left of the footer, next to "Caran d'Ache Supracolor Soft, colours approximate" in `body-small` `on-paper-variant`. No logo on the photo, no colour behind the wordmark. See the *Export artwork* component.
