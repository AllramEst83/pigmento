---
title: 'My pencils and Shopping list'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: '18dde99'
context:
  - '{project-root}/docs/design/design-system/components/PencilTile/README.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Pencil tiles only show owned or missing, and the override badge is an unlabelled icon. Singles bought loose and box pencils that were lost look like any other tile (SPEC CAP-11, decision Q9).

**Approach:** Tiles show a 64 dp PencilSwatch, a mono pen number, the name and a caption: Owned (when Show all is on), Missing (a dashed outline in the pencil's own colour), Single (plus badge, from `UserCollection.added`), Lost (55 % fill with a slashed badge in `grade-far`, from `removed`), and Measured (diamond). Tile height grows with the text scale. The header keeps "x of 120 owned" and uses ApproxNote. The pencil sheet is restyled. Shopping rows show a dashed swatch for the pencil not yet owned, with mono numbers, and use EmptyState for their messages.

## Boundaries & Constraints

**Always:** Tapping a tile still opens the sheet and never toggles ownership. The shopping copy, Mark owned and its undo are unchanged.

**Never:** Add an edit mode (deferred).

</frozen-after-approval>

## Code Map

- `lib/features/pencils/pencil_tile.dart` -- `PencilTileState`, `pencilStateCaption`, `pencilTileHeight`, badges.
- `lib/features/pencils/pencils_screen.dart` -- state per code from `collection.added`/`removed`; grid `mainAxisExtent` follows the text scale; sheet restyle; EmptyState error.
- `lib/features/shopping/shopping_screen.dart` -- missing-state PencilSwatch, mono text, EmptyState messages.

## Tasks & Acceptance

**Execution:**
- [x] Tiles, header, sheet, shopping rows; Lost/Single test; walkthrough item for the states.

**Acceptance Criteria:**
- Given a box pencil removed from the collection, when Show all is on, then its tile reads "Lost" with a slashed badge.

## Implementation Notes

- The pencils test view grew to 4400 dp tall to build all 120 taller tiles.
- Semantics labels keep "code name, owned/missing" and append ", single", ", lost" or ", measured colour".
- Review: inline self-review only (unattended run). Full suite: 779 passed.

## Spec Change Log

## Review Triage Log

## Verification

**Commands:**
- `flutter analyze` -- no issues
- `flutter test` -- 779 passed
