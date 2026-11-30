---
title: 'Extract with match list and controls peek sheet'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: 'edf58f0'
context:
  - '{project-root}/docs/design/design-system/components/MatchRow/README.md'
  - '{project-root}/docs/design/design-system/components/ControlsPanel/README.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** On a phone, matches sit in a sideways strip of 136 dp cards, and Controls is a modal sheet the user has to open and dismiss. A denied camera permission shows nothing (SPEC CAP-7, decision Q4).

**Approach:** On compact, show the photo (45 %), quick chips (Value check, Value study), a vertical MatchRow list ending in the approximate note, and a persistent controls sheet. The sheet has a pinned peek header with a drag handle, the summary "N colours · Mode · Mood", Clear and Save. The peek snaps to half and to 90 %. Medium shows MatchRows under the photo with the controls panel beside them. Expanded keeps the restyled strip cards. When Android denies the camera or photos, an EmptyState offers Open settings and Choose from gallery.

## Boundaries & Constraints

**Always:** Every behaviour of `extract_controls.dart` and `swatch_strip.dart` is kept: locks, next best, the top-3 sheet with Harmony, value check, value study, white balance, Clear with undo, and the loupe. Arming the neutral spot tucks the sheet away so the photo can be tapped.

**Never:** Change extraction, matching or storage.

</frozen-after-approval>

## Code Map

- `lib/features/extract/extract_screen.dart` -- layouts, `_PeekHeader`, `_QuickChips`, `_SidePanel`, `_AccessDeniedState`.
- `lib/features/extract/swatch_strip.dart` -- `MatchList` and `MatchListItem` (keys `swatch-N`, `swatch-body-N`, `photo-colour-N-i`, `split-N` kept); `SwatchCard` and candidate tiles restyled.
- `lib/features/extract/extract_controls.dart` -- `header`/`onArmNeutralSpot`; overline headings; `photoAccessDeniedProvider`; `pickPhoto` handles `PickOutcome.denied`.
- `lib/features/extract/photo_source.dart` -- `PhotoAccessDenied` from image_picker's `*_access_denied`; `openAppSettings()` over the `pigmento/settings` channel.
- `android/.../MainActivity.kt` -- opens `ACTION_APPLICATION_DETAILS_SETTINGS`.
- `lib/ui/components/match_row.dart` -- adds `valueText`, `photoKeys` and a nullable grade.

## Tasks & Acceptance

**Execution:**
- [x] Match list, peek sheet, quick chips, layouts, denied state.
- [x] Tests: layout, sheet (always there, tap opens and tucks, drag tucks never away, slider keeps it open), denied state; the existing tests are kept with updated finders.

**Acceptance Criteria:**
- Given a photo on compact, when the matches show, then every match's pen number, name, grade and lock are visible without sideways scrolling.

## Implementation Notes

- The peek header is pinned above the controls' list. Dragging it moves the sheet with `DraggableScrollableController`, and a fling or release snaps it to peek, half or full. Dragging the list from its top also drags the sheet (DraggableScrollableSheet).
- The device-test-fixes "dismiss Controls" behaviour is replaced. The sheet cannot be dismissed, only tucked to its peek. The old dismissal tests were rewritten as persistent-sheet tests.
- Clear and Save ride in the peek on compact rather than in an app-bar overflow. That keeps Clear on the Extract screen as `extract_clear_test` expects across widths.
- GradeBadge now scales down instead of overflowing in narrow cards. The grade tag reads uppercase (`label-small`), so one test finder now uses `toUpperCase()`.
- Coloured panels use `Material` instead of a coloured `DecoratedBox` so that ink and ListTiles paint correctly. The same fix applies to ControlsPanel and the wheel's slot strip.
- Black and white inks over the photo (markers, loupe) are kept on purpose: they must read on any photo colour.
- The cropper keeps the device-test-fixes dark settings.
- `openAppSettings` can only be checked on a device: this host has no Android SDK.
- Review: inline self-review only (unattended run). Full suite: 776 passed.

## Spec Change Log

## Review Triage Log

| Finding | Verdict | Evidence |
|---|---|---|
| Clear is not in the app-bar overflow as the design suggests | low, kept | It sits in the peek next to Save, reachable in one tap. Moving it into the shell would couple the shell to Extract state. |

## Verification

**Commands:**
- `flutter analyze` -- no issues
- `flutter test` -- 776 passed
