# Open questions and [NEW] items

## Decisions (Kay, 30 Nov 2026)

1. Four destinations; Settings and Help stay in the app bar.
2. Neutrals: a fixed ring of arcs, picked by tap.
3. Family spokes and radial bars; `familyTints` dropped.
4. Extract on compact: MatchRow list with a persistent controls peek sheet.
5. Harmony picker: the code's chip row with the analogous-spread and mono-step sliders beneath. No diagram sheet.
6. Family crossing: `mediumImpact`.
7. Export: labels under the chips on paper; Pigmento wordmark in the footer.
8. Default theme: Dark.
9. Single and Lost tile states in v1 (they read the existing `UserCollection.added` / `removed`). Edit mode is later.

Material Icons stay (no Material Symbols). All other [NEW] items are approved. Spec: `_bmad-output/specs/spec-instrument-ui-overhaul/`.

## Decisions needed (original questions)

1. **Fifth destination.** The code has four destinations with Settings and Help in the app bar; the brief lists Settings as a destination; the mockups show five. Recommendation: keep the code's four. Settings is visited rarely, and four labels fit 360 dp phones without truncating "My pencils".
2. **Neutrals on the wheel.** The code rotates the neutral dots with the wheel. The design makes them a static ring of arcs. Approve the static ring, or keep rotating dots?
3. **Wheel marks.** Radial bars instead of round dots, and family spokes instead of the saturated `familyTints` sectors. The spokes are strongly recommended (the tints break "chrome must not tint"); the bars are taste.
4. **Extract on compact.** A vertical MatchRow list plus a persistent controls sheet (design), or the code's horizontal 136 dp strip plus a Controls button?
5. **Harmony picker.** A sheet with diagrams (design), or the code's chip row with the two sliders added?
6. **Family-crossing haptic.** Change from `lightImpact` (the same as settle) to `mediumImpact`?
7. **Export labels.** Under the colour chips on paper (design), or on the chips with the L* flip (code)? And add the Pigmento wordmark to the footer?
8. **Default theme** for fresh installs: Dark (as specified) or System?
9. **Single and Lost** tile states and an edit mode in My pencils: in v1, or later?

## Resolved by the code check

- The neutral rule is the app's own (`hue_family.dart`: grey below OKLCH chroma 0.04; brown at RYB 15–105°, L < 0.6, chroma < 0.12). No data tag is needed. The mockups now use it (14 neutrals in the 80 box).
- The walkthrough is in scope; it is designed.
- `lowChromaLimit` is 0.04 (the design had 0.035).
- The spin physics, step duration (300 ms), tick throttle (25 ms) and the loupe already exist; the design only restyles them.

## [NEW] items (not in the specs or the code)

- Noto Sans registered as the UI font; Noto Sans Mono bundled for all numeric data.
- Optional `material_symbols_icons`; six custom `PigmentoGlyph`s.
- Wheel: bars, rings with scale labels, rim ticks, family spokes, static neutral arcs, the Model badge, visible HarmonySlots, medium/expanded layouts.
- Theme registry, one-file themes, the extended theme test, the theme selector and its settings column.
- Extract: MatchRow list and peek sheet on compact; permission-denied state.
- Swatch detail: the paper-mat hero, the banner placement of Re-match, the inline swap row.
- Swatches: list-detail on medium/expanded.
- Export: labels under chips; brand footer.
- My pencils: Single and Lost states, edit mode.
- Errors as EmptyState with Retry; splash progress after 400 ms.
- Nav dot badges (shopping list, not-owned swatches).
