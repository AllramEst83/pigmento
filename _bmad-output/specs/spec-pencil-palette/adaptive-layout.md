# Adaptive layout and screens

Window class is decided by **width**, not device type (Material 3 breakpoints).

| Class | Width | Navigation | Layout |
| --- | --- | --- | --- |
| Compact | < 600 dp | bottom navigation bar | one pane; controls/settings in a bottom sheet |
| Medium | 600–839 dp | navigation rail | two panes: photo or wheel left, swatch list right |
| Expanded | ≥ 840 dp | extended navigation rail | three panes: controls, photo or wheel, swatch strip |

## Screens

1. Onboarding: system, box, optional calibration prompt (the prompt is inert until v1.1).
2. Wheel (home): spin, harmony overlay, grouping chips.
3. Extract: photo, controls, matched strip.
4. Swatches: library grid with search and filter.
5. Swatch detail: edit, reorder, export.
6. My pencils: collection with owned, missing and override states.
7. Settings: system and box, wheel model, haptics, labels, theme.

## Rules

- Both orientations at all sizes.
- The controls panel is one widget: a bottom sheet on compact, a permanent side panel on larger widths.
