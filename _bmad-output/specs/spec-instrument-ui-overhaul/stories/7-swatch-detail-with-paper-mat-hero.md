---
title: 'Swatch detail with paper-mat hero'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: '9ec1ea5'
context:
  - '{project-root}/docs/design/design-system/03-screens.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Swatch detail shows its pencils only as list rows. Re-match sits apart from the not-owned problem it fixes, and swapping a pencil opens a separate sheet (SPEC CAP-9).

**Approach:** Add a paper-mat hero strip with the pen numbers under the colours. The not-owned banner (glyph, "N pencils are no longer in your collection.") holds Re-match; without it, Re-match is an outlined button. Tapping an entry (or choosing Swap pencil) opens an inline swap row of candidates with ΔE, the current one outlined. Export is the filled action. Rows use PencilSwatch (with the photo pair), mono pen numbers and hex, and a `warning-container` row for pencils not owned.

## Boundaries & Constraints

**Always:** Rename, duplicate, delete with undo, re-match with undo, notes, move up/down, drag reorder and swap all keep working, with the same keys and snackbars.

**Never:** Put text on pencil colours.

</frozen-after-approval>

## Code Map

- `lib/features/swatches/swatch_detail_screen.dart` -- `_Header`, `_PaperHero`, `_EntryTile`, `_SwapRow`/`_SwapChoice`; `_swapOpen` state; the app-bar Export icon is replaced by the filled button (key `swatch-export` kept).

## Tasks & Acceptance

**Execution:**
- [x] Hero, banner with Re-match, inline swap, rows, approximate note footer, EmptyState error.
- [x] Tests: new design test; the drag handle finder uses `drag_indicator`.

**Acceptance Criteria:**
- Given a swatch with a pencil not owned, when its detail opens, then a banner says so and holds Re-match.

## Implementation Notes

- The inline swap replaces the modal sheet, and the keys `swap-candidate-N` are kept. Choosing a candidate closes the row.
- Review: inline self-review only (unattended run). Full suite: 778 passed.

## Spec Change Log

## Review Triage Log

## Verification

**Commands:**
- `flutter analyze` -- no issues
- `flutter test` -- 778 passed
