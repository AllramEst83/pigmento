---
title: 'Swatches library, list-detail and save dialog'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: '4c95ea5'
context:
  - '{project-root}/docs/design/design-system/components/SwatchCard/README.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The library's empty, no-results and error states are bare text. The not-owned badge uses the error red. On wide windows the detail is pushed over the list, and the save dialog shows no colours (SPEC CAP-8).

**Approach:** Restyle the cards. The not-owned badge becomes a slashed glyph with "Not owned" in `grade-far` on `warning-container`. The states use EmptyState (Retry on error, Clear search on no results). On medium and expanded, the list pane (40 %, 320–480) sits beside a detail pane that reads "Select a swatch" when nothing is selected. The save dialog shows a strip preview above Name.

## Boundaries & Constraints

**Always:** Search, filters, routes and every detail action work as before. Compact behaviour is unchanged.

**Never:** Use the error colour for "Not owned".

</frozen-after-approval>

## Code Map

- `lib/features/swatches/swatches_screen.dart` -- `SwatchRoute` (compact: detail; wide: library with selection), panes, states.
- `lib/app/router.dart` -- `/swatches/:id` builds `SwatchRoute`, so the selection is the route and survives a window-class change.
- `lib/features/swatches/swatch_card.dart` -- `NotOwnedBadge`, strip dividers, selected card outline.
- `lib/features/swatches/save_swatch_dialog.dart` -- `entries` preview (`save-strip-preview`).

## Tasks & Acceptance

**Execution:**
- [x] Restyle, states, list-detail, save preview.
- [x] Tests: grid test adapted to the list pane; a list-detail test in `adaptive_scaffold_test.dart` covers 1000 → 700 → 400 dp.

**Acceptance Criteria:**
- Given a wide window, when a card is tapped, then its detail opens beside the list, and it stays selected when the window narrows to medium.

## Implementation Notes

- The panes follow the window class from `MediaQuery`, as the shell does, not the pane's own width. In tests the rail is wider (the test font is wide), and the route and the panes must agree.
- In the wide detail pane, the detail's back arrow pops to `/swatches`, which shows "Select a swatch". Delete also returns there. Duplicate selects the copy.
- Review: inline self-review only (unattended run). Full suite: 777 passed.

## Spec Change Log

## Review Triage Log

## Verification

**Commands:**
- `flutter analyze` -- no issues
- `flutter test` -- 777 passed
