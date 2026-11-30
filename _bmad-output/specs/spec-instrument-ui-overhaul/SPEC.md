---
id: SPEC-instrument-ui-overhaul
companions:
  - ../../../docs/design/design-system/README.md
  - ../../../docs/design/design-system/01-themes.md
  - ../../../docs/design/design-system/02-motion-and-haptics.md
  - ../../../docs/design/design-system/03-screens.md
  - ../../../docs/design/design-system/04-patterns.md
  - ../../../docs/design/design-system/05-handoff.md
  - ../spec-pencil-palette/SPEC.md
sources:
  - ../../../docs/design/design-system/06-open-questions.md
  - ../../../docs/design/design-system/07-code-check.md
---

> **Canonical contract.** This SPEC and the files in `companions:` are the complete, preservation-validated contract for what to build, test, and validate. Source documents listed in frontmatter are for traceability — consult them only if you need narrative rationale or prose color this contract intentionally omits.

# Pigmento: Instrument UI overhaul

## Why

Vision. Pigmento v1 (`SPEC-pencil-palette`) works, but its chrome is a seeded Material theme that is forced to dark. The chrome tints the wheel sectors, sets numbers in Roboto, and signals states with colour alone. For an app whose users are judging pencil colours, that chrome competes with the content. The **Pigmento Instrument** design system (`docs/design/`, 30 Nov 2026) replaces it with graphite chrome that behaves like a measuring tool, so the only colour on screen belongs to real pencils. This spec covers rebuilding every screen to that system, in both themes and at every window class, without changing what the app does.

## Capabilities

- **CAP-1**
  - **intent:** Every chrome colour, text style, spacing, radius and motion value comes from Pigmento tokens. A theme is one file, registered once.
  - **success:** `graphite_dark` and `graphite_light` exist as `PigmentoTokens` with all 48 roles matching `tokens.json`. `buildTheme` is the only place tokens become `ThemeData`. A contract test runs over every registered theme and fails on: surface chroma > 0.010, primary chroma > 0.04, non-white paper, any README contrast pair below its minimum, or a missing role.
- **CAP-2**
  - **intent:** The user can choose System, Dark or Light in Settings. Settings is regrouped into Pencils, Wheel, Display and Help.
  - **success:** Each Theme row shows a preview chip, the choice applies immediately with a 200 ms cross-fade (none under reduced motion), and it survives a restart because it is stored in the settings table (new `themeId` column plus migration). A fresh install opens in Dark. On medium and expanded, Settings shows two section columns.
- **CAP-3**
  - **intent:** The UI is set in Noto Sans, and every pen number, hex, L*, ΔE, percentage and angle is in Noto Sans Mono with tabular figures.
  - **success:** Both families are registered in `pubspec.yaml` and bundled. Noto Sans Mono is listed in the licence registry. No numeric datum in the UI renders in Roboto or proportional digits. Pen numbers keep leading zeros.
- **CAP-4**
  - **intent:** Shared components and six custom glyphs carry every state in the README state matrix as a colour plus a glyph plus a word.
  - **success:** `ui/components/` provides PencilSwatch, GradeBadge, ApproxNote, NoticeBanner, EmptyState, SkeletonList, ThemeSelector, HarmonySlotCard and MatchRow. `PigmentoGlyph` draws wheel, grade-great, grade-close, grade-far, not-owned and pointer. Every matrix state is still identifiable in a greyscale screenshot.
- **CAP-5**
  - **intent:** The shell (navigation and app bar) follows the graphite style at every window class.
  - **success:** The bottom bar (compact), rail (medium) and extended rail with the "Pigmento" wordmark (expanded) use a `primary` indicator and `surface-container-low` ground. The app bar shows a hairline only when content scrolls under it. A dot badge on a destination flags a non-empty shopping list or a swatch with pencils that are no longer owned.
- **CAP-6**
  - **intent:** The Wheel reads as a polar measuring chart: harmonies are visible geometry and their results are visible pencils.
  - **success:** The wheel draws radial bars, labelled rings, rim ticks and family spokes, with no saturated sector tints. Neutrals sit on a fixed ring of arcs that does not rotate with the wheel, and a tap selects one. The centre readout shows the pen number in `data-large`, and the app bar carries a Model badge. The harmony picker stays a chip row (None, Complementary, Analogous, Split, Triadic, Tetradic, Square, Mono), with the analogous-spread and mono-step sliders below it. There is no diagram sheet. HarmonySlots show each result pencil with its grade or "No close pencil". Medium uses a 320 dp side panel. Expanded shows controls · wheel · slots. All wheel states in `03-screens.md` render.
- **CAP-7**
  - **intent:** On Extract, every match can be read (name, grade, lock) without horizontal scrolling. Controls stay reachable without covering the photo.
  - **success:** Compact shows photo · quick chips · a vertical MatchRow list, with Controls as a persistent sheet that has a peek header. A permission-denied state offers Open settings and Gallery. Medium and expanded follow template 1, with MatchRows under the photo on medium. Photo markers, the loupe ring, the value-study bands and the system cropper (through its Android UI settings) are themed. Every control and behaviour from `extract_controls.dart` and `swatch_strip.dart` is kept.
- **CAP-8**
  - **intent:** The Swatches library is restyled and becomes list plus detail on wider windows.
  - **success:** Search, the All/Photo/Harmony/Picks chips and SwatchCards use tokens. The empty, no-results and error states use their exact copy from `03-screens.md`. On medium and expanded, a list pane (min 320) sits beside a detail pane that shows "Select a swatch" when nothing is selected. The selection survives a change of window class. The Save swatch dialog shows a strip preview above the Name field.
- **CAP-9**
  - **intent:** Swatch detail shows its pencils on a paper mat and puts recovery actions where the problem is shown.
  - **success:** A paper-mat hero strip shows the pencils. The not-owned banner holds "Re-match to my pencils". Swap is an inline row instead of a sheet. Export is the filled action. Every existing action and its undo snackbar still works.
- **CAP-10**
  - **intent:** The export sheet and the exported artwork follow the system. The artwork itself stays the same in every theme.
  - **success:** The sheet is restyled with every format and option unchanged. Card and PDF artwork use mono pen numbers on `paper`, with labels under the colour chips (no L* flip). The footer carries the "Pigmento" wordmark and the 16 dp app icon at bottom left, beside "Caran d'Ache Supracolor Soft, colours approximate". Golden images match whichever app theme is active.
- **CAP-11**
  - **intent:** My pencils and the Shopping list are restyled to the tile and row states of the system.
  - **success:** Tiles show the owned, missing (dashed, hollow, "Missing") and Measured states. The header reads "x of 120 owned". The pencil sheet is restyled. Shopping rows show dashed swatches for missing pencils, and their copy and undo are unchanged. Tiles also show Single (plus badge) for pencils in `UserCollection.added` and Lost (55 % fill, slashed circle in `grade-far`) for pencils in `UserCollection.removed`. Each state carries its caption and its semantics label.
- **CAP-12**
  - **intent:** Onboarding, the walkthrough and the splash screen match the system.
  - **success:** Onboarding shows a "1 of 2" indicator, systems as radio cards with a colour strip, and boxes as a 2-column grid with the count in `data-large` plus a pencil strip. The walkthrough uses section rows with destination icons and a close button top-left. If loading passes 400 ms, the splash shows the icon, a 2 dp progress bar and "Loading your collection…".
- **CAP-13**
  - **intent:** Empty, loading and error states look and behave the same everywhere.
  - **success:** Every "Could not …" error appears as an EmptyState with a Retry action. Loading uses skeletons or the shimmer, which becomes static text under reduced motion. Each empty state has one line and one action. The approximate note uses the ApproxNote pattern wherever chart hex values appear.
- **CAP-14**
  - **intent:** The overhaul keeps or raises accessibility, and motion and haptics follow the system's vocabulary.
  - **success:** At 200 % font scale, no pen number is truncated. Every existing TalkBack label survives. Focus rings are 2 dp. Reduced motion follows the `02-motion-and-haptics.md` table. Haptic events match the vocabulary, with `mediumImpact` when the selection crosses a hue family, and the Haptics switch silences them. The wheel and lists are fully usable from a keyboard. Page Up/Down on the wheel moves by hue family and Home goes to the first pen number.

## Constraints

- The pencil colours are the only hue on screen. Surfaces stay at OKLCH chroma ≤ 0.010 and `primary` at ≤ 0.04. `familyTints`, `temperatureTints` and any decorative tint are removed. `error` red is never a grade.
- Values come from `docs/design/design-system/tokens.json` and `05-handoff.md`, never from screenshots. Where an artboard in `docs/design/screens/` disagrees with the written spec, the text wins.
- Widgets read semantic tokens only. No raw `Color(0x…)` appears outside `lib/ui/themes/`. Pencil colours are data and are exempt.
- On screens marked "restyle only", behaviour, copy and semantics labels do not change. `core/wheel/wheel_layout.dart`, `wheel_spin.dart`, and the matching and harmony maths stay unchanged.
- Every state that matters pairs a colour with a glyph and a word. The README contrast table holds at WCAG 2.2 AA in both themes.
- Work follows the order in `05-handoff.md` §8, and each step leaves the app shippable. Check each file path there against the code before starting.
- Copy is British English and sentence case. Pen number comes before name ("070 Scarlet"). Grades read as a word, then ΔE in mono ("Great 4.7"). Swatches never get drop shadows.
- Fonts and icons are bundled. Nothing is fetched at runtime.
- Any screen added in this work uses one of the three templates in `04-patterns.md`.
- All constraints of `SPEC-pencil-palette` still apply (Android only, offline, on-device processing, accessibility).

## Non-goals

- The v1.1 and later features in `04-patterns.md` (calibration, layering mixer, live finder, colour-vision preview). This work only leaves room for them.
- Named themes beyond `graphite_dark` and `graphite_light`.
- Any change to colour maths, matching thresholds, wheel layout maths (`wheel_layout.dart`) or spin physics. Drawing the neutrals as fixed arcs is a change to the painter only.
- An edit mode with multi-select in My pencils. It is a new interaction, so it is deferred. PencilTile keeps its Selected state ready for it.
- A diagram sheet for the harmony picker.
- A new top-level destination. The app keeps four (Wheel, Extract, Swatches, My pencils), with Settings and Help in the app bar.
- Switching to Material Symbols icons. Material Icons stay.

## Success signal

- On the user's Android phone (compact) and an emulated medium and expanded window, every screen in `03-screens.md`, including its empty, loading and error states, matches the design system in both Dark and Light. Next to the graphite chrome, only the pencils carry colour.
- In CI, the theme contract test, the updated wheel and swatch-card goldens, and a check that finds no raw colour literals outside the theme files all pass.

## Assumptions

- With the neutrals on a fixed ring of arcs, Previous/Next, the keyboard and TalkBack still reach them. The selected arc gets the pointer ring, and the readout shows that pencil.
