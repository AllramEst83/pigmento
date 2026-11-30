---
title: 'Shared components and the navigation shell'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: '305462c'
context:
  - '{project-root}/docs/design/design-system/README.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Each screen draws its own swatches, grades, notices and empty states, so the "never colour alone" states and the token rules are not shared. The shell still has stock navigation (SPEC CAP-4, CAP-5, and the building blocks of CAP-13).

**Approach:** Build `lib/ui/components/` from the component READMEs: PencilSwatch, GradeBadge, ApproxNote, NoticeBanner, EmptyState and SkeletonList, MatchRow, HarmonySlotCard, and ControlsSection/ControlsPanel. ThemeSelector was done in story 2. Restyle the shell: wheel glyph, extended-rail wordmark, nav hairline, an app-bar hairline when content scrolls under it, and dot badges. Four destinations stay.

## Boundaries & Constraints

**Always:** Components read tokens only. Every grade or ownership state carries a glyph and a word. Swatches are excluded from semantics unless they are the only label. The existing shell behaviour stays: re-tap returns to root, Help, Settings, and Shopping list on My pencils.

**Never:** Wire components into feature screens (later stories). Add a fifth destination.

</frozen-after-approval>

## Code Map

- `lib/ui/components/*.dart` -- new components; feature wiring happens in stories 4–11.
- `lib/ui/adaptive_scaffold.dart` -- now a ConsumerStatefulWidget; reads `navBadgesProvider`.
- `lib/app/nav_badges.dart` -- dots from `shoppingListProvider` (non-empty) and swatches with `notOwnedCodes`.

## Tasks & Acceptance

**Execution:**
- [x] Components + `test/ui/components_test.dart`.
- [x] Shell restyle + badges + tests in `test/ui/adaptive_scaffold_test.dart`.

**Acceptance Criteria:**
- Given expanded width, when the shell shows, then the rail is extended with the "Pigmento" wordmark.
- Given a saved swatch with a pencil the user does not own, when the shell shows, then Swatches carries a dot announced in words.

## Implementation Notes

- `AppDestination.icon` is now a Widget, so Wheel can use `PigmentoGlyph(wheel)`.
- App-bar hairline: the shell listens for depth-0 vertical ScrollNotifications and colours a 1 dp `bottom` strip. The strip resets on branch change. Pushed screens (Settings, Swatch detail) keep a plain AppBar and get the hairline in their own stories if needed.
- The extended rail uses a `primaryContainer` indicator and is 220 dp wide (`Sizes.railExtended`). The bottom bar has a 1 dp top hairline.
- Dots use Material `Badge(smallSize: 6)` in `on-surface`, wrapped in Semantics text. The My pencils dot shows whenever the shopping list has suggestions, because the app does not track whether a suggestion has been seen.
- MatchRow and HarmonySlotCard take plain values (code, name, colours, grade, ΔE), so the Extract and Wheel stories can map their own models onto them.
- Review: inline self-review only (unattended run). Full suite: 767 passed.

## Spec Change Log

## Review Triage Log

| Finding | Verdict | Evidence |
|---|---|---|
| The shell now watches `shoppingListProvider`, so the list is computed even when My pencils is hidden | low, accepted | It is a Provider and only recomputes when the palette, catalogue, swatches or Extract result change, never per frame. |

## Verification

**Commands:**
- `flutter analyze` -- expected: no issues (passed)
- `flutter test` -- expected: all pass (767 passed)
