---
title: 'States, accessibility and raw-colour sweep'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: '1528d79'
context:
  - '{project-root}/docs/design/design-system/README.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Several screens still load behind a bare spinner, a few errors are text only, and nothing stops a raw colour literal from creeping back into the chrome (SPEC CAP-13, CAP-14).

**Approach:** Replace spinners on Wheel, My pencils, Swatches, Swatch detail, Shopping and Onboarding with `SkeletonList` and a label. The Shopping error becomes EmptyState with Retry. Remove the raw `Color(0x…)` literals outside the theme files. Add a test that fails on any new one (the pencil-hex parser is the one allowed literal) and a 200 % text-scale pass over the main screens in both themes.

## Boundaries & Constraints

**Always:** Exports use the paper tokens. Reduced motion keeps skeletons static. Existing semantics labels stay.

**Never:** Exempt chrome from the raw-colour check.

</frozen-after-approval>

## Code Map

- `test/ui/raw_colour_test.dart` -- scans `lib/` outside `lib/ui/themes/` and generated files.
- `test/ui/text_scale_test.dart` -- Wheel, Extract, Swatches, My pencils and Settings at 2× text, dark and light, 412 × 915.
- `lib/features/export/swatch_card_painter.dart` -- paper inks from `graphiteLight` tokens.
- `lib/ui/components/theme_selector.dart` -- preview pencils parsed from their chart hexes.

## Tasks & Acceptance

**Execution:**
- [x] Skeletons, Retry, literal cleanup, raw-colour test, text-scale test.

**Acceptance Criteria:**
- Given someone adds `Color(0xFF…)` to a widget, when tests run, then the raw-colour check fails and names the line.

## Implementation Notes

- The debug colour-match screen keeps its spinner and text error: it is removed before release.
- The export sheet's preview spinner is kept: it waits for a render, not for data.
- Inks drawn over the photo use `Colors.black`/`Colors.white` (markers, loupe, cropper scrim) and stay on purpose. The check targets `Color(0x…)` literals.
- Review: inline self-review only (unattended run). Full suite: 791 passed.

## Spec Change Log

## Review Triage Log

## Verification

**Commands:**
- `flutter analyze` -- no issues
- `flutter test` -- 791 passed
