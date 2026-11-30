# Pigmento Design System — Brief for the Design Agent

**Repo:** `C:\Users\kaywi\dev\pigmento` (you have **read-only** access. Do not change code. Another agent will build your design in Flutter.)

## 0. Read these first (in order)

1. `_bmad-output/specs/spec-pencil-palette/SPEC.md`: what the app does and its fixed constraints.
2. Its companion specs, in the same folder: `wheel-browser.md`, `harmonies.md`, `photo-extraction.md`, `swatches-export.md`, `adaptive-layout.md`, `color-system-model.md`, `roadmap.md`.
3. `lib/ui/theme.dart`, `lib/ui/adaptive_scaffold.dart`, `lib/ui/breakpoints.dart`, `lib/app/app.dart`, `lib/app/routes.dart`: the current theme and app shell.
4. `lib/features/**`: every screen, sheet and dialog that exists today (see the inventory in §4).
5. `assets/systems/cda_supracolor_soft.json`: the real pencil data (120 colours). Use these real colours, codes and names in mockups. Don't make up colours.
6. The **colour wheel inspiration images** are attached to this conversation. They are not in the repo.

## 1. Product in one paragraph

Pigmento is an Android planning tool (phone, foldable, tablet) for coloured-pencil artists. It shows only the pencils the user **actually owns** (launch range: Caran d'Ache Supracolor Soft). It turns a reference photo into a "use these pencils" list, browses owned pencils on a spinnable colour wheel (the **home screen**), builds harmonies, and saves and exports swatches. It works fully offline, with no accounts. UI copy uses British English ("colour").

## 2. Design principles you must keep

- **The pencil colours are the content. The chrome must not compete with them or tint them.** The current theme deliberately uses a low-chroma graphite seed (`#5F6670`, neutral variant) for this reason. Every theme, including future ones, must keep the surfaces behind swatches neutral enough that colours can be judged accurately. Keep accent colour for interaction, not decoration.
- **Results are always real pencils, never bare hex values.** Wherever a colour appears, show its pen number (and name where space allows).
- **Hex values are approximations.** A one-line "approximate" note appears in the UI, and exports carry an "approximate" footer. Design a quiet, consistent pattern for this.
- **Dark theme first**, with light as an equal-quality second theme.
- **Never rely on colour alone.** This matters even more in a colour app: match grades, owned/missing states, warnings and selection all need a label, icon or shape as well.

## 3. Technical constraints the design must fit

- **Flutter + Material 3**, imported through the `material_ui` package. Riverpod handles state and go_router handles navigation. Express the design as Material 3 **`ColorScheme` roles** plus **`ThemeExtension`s** for anything M3 doesn't cover (for example: match-grade colours, swatch border/well colour, wheel pointer, overlay stroke, "missing" dimming, warning tint).
- **Theme extensibility:** define one token set and a theme registry, so adding a theme means adding one token file. Widgets reference semantic tokens only, never raw colours. Give the naming convention and the token schema (JSON or a table) that each new theme must fill.
- **Theme choice:** `app.dart` currently hard-codes `ThemeMode.dark`. Settings must gain a theme selector (System / Dark / Light, plus future named themes). Design that control.
- **Fonts:** Noto Sans (Regular and Bold) is bundled, and the PDF export uses it. If you propose another typeface, it must be open-licensed and bundleable (no network fonts). Define a type scale mapped to M3 `TextTheme` roles. Pen numbers and hex/L* values need a tabular or monospace treatment.
- **Performance:** the wheel is drawn by one `CustomPainter` over cached geometry and rotates through a transform at 60–120 fps. Your wheel design must be drawable that way: no per-frame layout, no blur or shadow effects per dot while spinning, and no live heavy shaders.
- **Accessibility:** touch targets of at least 48 dp. Keyboard and stylus work on tablets (arrow keys rotate the wheel). Respect system font scaling (check 200%), reduced motion and haptics-off.
- **Out of scope for the design pass:** `lib/features/debug/` (it will be removed before release).

## 4. Full inventory to cover (every screen, sheet, dialog and state)

| Area | Files | Must show |
| --- | --- | --- |
| Shell / navigation | `ui/adaptive_scaffold.dart` | Bottom nav (compact), rail (medium), extended rail (expanded). Destinations: Wheel, Extract, Swatches, My pencils, Settings |
| Splash | `routes.dart` `/` | Loading the collection; Android 12+ system splash (uses the icon) |
| Onboarding | `features/onboarding/` | Pick colour system → pick box (12/18/30/40/80/120) → calibration prompt (inert until v1.1) |
| Wheel (home) | `features/wheel/*` | See §5 |
| Extract | `features/extract/*` | Empty state (camera/gallery), crop, extraction progress shimmer, photo with tap-to-pick, matched swatch strip, controls panel, value-check greyscale, value study view (3–5 bands), save |
| Extract controls | `extract_controls.dart` | Colour count slider (3–12), sort (prominence/lightness/hue/pen no.), mode (Dominant/Distinct), mood filters (Original/Pastel/Muted/Vivid/Dark), value check toggle |
| Swatch strip item | `swatch_strip.dart` | Photo colour beside its matched pencil, match grade **Great ≤5 / Close ≤10 / Far >10** (ΔE00), lock state, top-3 alternatives, duplicate case (one pencil matched to two photo colours) |
| Swatches library | `features/swatches/swatches_screen.dart`, `swatch_card.dart` | Grid, search, filter, empty state |
| Swatch detail | `swatch_detail_screen.dart` | Rename, reorder, swap from top 3, duplicate, delete with undo, "pencil no longer owned" flag, one-tap "Re-match to my pencils" (undoable), export entry |
| Save swatch dialog | `save_swatch_dialog.dart` | Naming and saving |
| Export sheet | `features/export/export_sheet.dart` | PNG card, PNG strip, CSV, JSON, PDF (A4/A5), .ase, .gpl |
| Exported artwork | `swatch_card_painter.dart`, `swatch_pdf.dart` | Branded PNG card and PDF sheet layouts (printed on white, with pen numbers and an "approximate" footer). Define how the brand appears on exports |
| My pencils | `features/pencils/pencils_screen.dart`, `pencil_tile.dart` | Grid; pencil tile states: **owned, missing (in "Show all 120"), override, loose single, lost**; add/remove |
| Shopping list | `features/shopping/` | Unowned pencils that would improve current matches, showing what each improves; "mark owned" |
| Settings | `features/settings/settings_screen.dart` | System and box, wheel model (Painter's RYB / Perceptual OKLCH), haptics, labels, **theme** |
| Cross-cutting | — | Snackbars with undo, confirmation dialogs, empty/error/loading states, low-chroma warning, "no close pencil" marker, "approximate" note, permission-denied (camera/gallery) |

## 5. The colour wheel (redesign, but keep all of this behaviour)

Combine the attached inspiration with the existing logic in `wheel-browser.md`, `harmonies.md` and `lib/features/wheel/`:

- Each **owned** pencil is a dot or segment. **Angle = hue.** Radius = **chroma** ("Hue rings") or **lightness** ("Value rings"). Design both modes.
- A **fixed pointer at 12 o'clock** selects the pencil under it. The centre shows the selection large, with **code, name, hex and L***.
- **Neutrals** (greys, browns, black, white) sit in an inner disc or a strip below the wheel. Choose one and justify it.
- **Harmony overlay** (line / triangle / rectangle / square) is drawn from the centre and rotates with the selection. Seven harmonies: complementary, analogous (adjustable 15–45°), split complementary, triadic, tetradic, square, monochromatic (3–5 lightness steps). Each slot is an owned pencil or is marked **"no close pencil"**. Show a warning for a low-chroma base.
- **Wheel model** RYB vs OKLCH changes the complements. Make the active model visible.
- **Grouping chip row:** hue family, warm/cool, by box (highlight a box's contents and dim the rest), pen-number order, owned vs missing.
- **Gestures:** drag with momentum that snaps to a pencil, tap a dot to rotate it to the pointer, long-press to add it to the current swatch. There are also on-screen rotate buttons, and keyboard arrows.
- The wheel stays square and is sized to the shortest side. It must work at 120 dense dots on a small phone and still look calm at 12.
- Show where the current swatch / harmony result sits next to the wheel at each window size.

## 6. Adaptive layout (from `adaptive-layout.md`)

| Class | Width | Nav | Panes |
| --- | --- | --- | --- |
| Compact | < 600 dp | bottom bar | 1; controls in a bottom sheet |
| Medium | 600–839 dp | rail | 2: photo/wheel + swatch list |
| Expanded | ≥ 840 dp | extended rail | 3: controls + photo/wheel + swatch strip |

The window class depends on **width only**. Support both orientations and split-screen. The controls panel is **one component** that appears as a bottom sheet on compact and as a permanent side panel on larger widths. Specify both forms.

## 7. Deliverables and process

**Step 1: three mockup directions (stop here for my choice).**
Each direction shows **Wheel, Extract (with matched strip) and Swatch detail**, in **both dark and light**, on a **compact phone**, plus one **expanded tablet** frame of the wheel. The three should differ meaningfully (for example tool-like/precise, art-studio/tactile, minimal/gallery), not be three shades of one idea. Each includes its version of the wheel and a short rationale. Wait for my pick before Step 2.

**Step 2: the full design system for the chosen direction.**
1. **Foundations / tokens:** colour roles per theme mapped to M3 `ColorScheme` plus extension tokens, contrast checks (WCAG AA as a minimum), type scale, spacing scale (4 dp base), shape/radius, elevation, iconography (Material Symbols or a custom set), motion (durations, curves, plus reduced-motion fallbacks), and haptic vocabulary (tick / snap / family-crossing).
2. **Theme architecture:** the token schema, how to add a new theme, and the rules a theme must meet (neutral swatch surfaces, contrast).
3. **Components:** for each one, give anatomy, sizes, all states (enabled/hover/focus/pressed/disabled/selected/error), dark and light versions, the Flutter widget or `ThemeData` sub-theme it maps to, **when to use it and when not to**, and how to apply it to a new screen. At minimum: pencil swatch chip/tile, photo↔pencil match row, match-grade badge, swatch card, harmony slot, the wheel and its centre readout, chip rows, sliders, segmented buttons, controls panel (sheet/side), nav bar/rail, app bars, dialogs, snackbars, empty states, warning/"approximate" notes.
4. **Screens:** every item in §4 at compact, medium and expanded, with empty, loading and error states.
5. **Patterns for future screens:** screen templates (list + detail, canvas + controls, settings), how a v1.1 feature would slot in (calibration, layering mixer, live pencil finder, colour-blindness preview), and do/don't examples.
6. **Implementation handoff:** a recommended file layout (for example `lib/ui/tokens/`, `lib/ui/themes/`, `lib/ui/components/`), a token table ready to turn into Dart, and a per-screen change list in implementation order.

**Step 3: app icon.**
An Android **adaptive icon**: separate foreground and background layers on a 108 dp canvas with the key artwork inside the 66 dp safe zone, a **monochrome layer** for Android 13+ themed icons, a 512×512 Play Store version, and the Android 12 splash variant. It must read at 48 px, contain no text, and work on light and dark launchers. Provide the source as SVG.

## 8. Output format

Keep everything self-contained so another agent can implement it without asking questions. Use real Supracolor data in every mockup. Mark anything you invent that is not in the specs as **[NEW]** so I can approve it. List open questions at the end instead of guessing silently.
