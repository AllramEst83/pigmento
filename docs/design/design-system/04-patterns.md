# Patterns

## Screen templates

**1. Canvas + controls** (Wheel, Extract, future live pencil finder). A primary visual canvas, a controls panel and a result strip.
- Compact: canvas on top (max 45 % height), results list below, ControlsPanel as a persistent sheet with a one-line peek.
- Medium: canvas + results side by side; controls in a side sheet from the app bar `tune` action.
- Expanded: controls (320) · canvas · results (the strip pane: 152 for strip cards, 300 for a list).
- Rules: the canvas never scrolls; results do. Changing a control updates results live and never moves the canvas.

**2. List + detail** (Swatches, My pencils + Shopping, Settings sub-pages).
- Compact: list, push detail.
- Medium/expanded: list pane (min 320) + detail pane; empty detail pane shows "Select a swatch" (`body-medium`, `on-surface-variant`).
- Rules: selection survives a window-class change; the back gesture on compact returns to the list scrolled to the item.

**3. Settings / forms** (Settings, Onboarding, Save dialog).
- Sections with `label-small` overlines; ListRows; one filled action at the bottom on forms.
- Medium/expanded: centred column, max 560 (forms) or two section columns (Settings).

## How v1.1 and later features slot in

| Feature | Where | Template | Components | New tokens |
| --- | --- | --- | --- | --- |
| **Swatch calibration** (v1.1) | Onboarding step 3 becomes live; also My pencils overflow "Calibrate" | Canvas + controls (camera capture of the swatch sheet + grey card) | PhotoCanvas (grid overlay), MatchRow-like rows "Chart → Measured ΔE", PencilTile override state | none: overrides use the existing "Measured" badge |
| **Layering mixer** (v1.1) | A "Try a layer" button inside a no-close HarmonySlot and on Far MatchRows | Sheet (compact) / side panel | Two stacked PencilSwatches with a "+" and a result swatch, labelled "estimate", GradeBadge vs the target | none; "estimate" uses the ApproxNote pattern |
| **Live pencil finder** (v1.1) | Extract app bar action "Live" | Canvas + controls (camera preview with centred crosshair) | Readout reused from the wheel centre, GradeBadge | none |
| **Colour-blindness preview** (later) | Swatch detail overflow → "Preview colour vision" | Segmented (Typical · Protan · Deutan · Tritan) above the hero; rows show simulated colour beside the real one | PencilSwatch pair (real top, simulated bottom) | none; simulated colours are content, never tokens |
| Usage tracker, reference overlay, compare systems | My pencils, Extract, Swatch detail | as above | existing | none |

Rule for any new feature: no new top-level destination unless it is used daily; prefer an app-bar action or overflow entry in the destination whose data it uses.

## Do and don't

| Do | Don't |
| --- | --- |
| Show `070 Scarlet` beside every colour | Show a hex or a colour with no pen number |
| Use `primary` (graphite) for the selected chip | Use a pencil colour, or blue, as an accent |
| Put text for a colour on the surface next to it | Print labels on top of pencil colours in the app (exports put them under too) |
| Pair every grade colour with its glyph and word | Signal Far with orange alone |
| Use `swatch-well` on every swatch | Add drop shadows to swatches (they change perceived value) |
| Keep the wheel pane fixed; scroll the results | Put the wheel in a scroll view |
| Use an Undo snackbar for single deletes | Ask "Are you sure?" for every delete |
| Add new screens from the three templates | Invent a fourth layout for one feature |
| Mark limits honestly: "No close pencil", "approximate" | Hide a weak match or round ΔE to look better |
