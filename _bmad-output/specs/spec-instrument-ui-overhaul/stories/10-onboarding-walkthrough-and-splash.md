---
title: 'Onboarding, walkthrough and splash'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: '714cf33'
context:
  - '{project-root}/docs/design/design-system/03-screens.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Onboarding is a list of stock cards with no sense of progress. The walkthrough uses plain expansion tiles. The splash is an empty scaffold however long loading takes (SPEC CAP-12).

**Approach:** Onboarding gets a "1 OF 2" overline with a two-part bar, systems as large radio cards with a colour strip, and boxes as a 2-column grid of radio cards with the size in `data-large` and a strip of that box's pencils. The walkthrough has section rows with a destination icon (the wheel glyph for Wheel), hairlines and a close button top-left. After 400 ms, the splash shows the wheel mark, a 2 dp bar and "Loading your collection…". Errors use EmptyState with Retry.

## Boundaries & Constraints

**Always:** The two onboarding steps, their copy, the single-system shortcut, stale-data preselection and the walkthrough auto-open stay as they are. The walkthrough coverage test keeps passing.

**Never:** Make the calibration card do anything.

</frozen-after-approval>

## Code Map

- `lib/features/onboarding/onboarding_screen.dart` -- `_StepIndicator`, `_ChoiceCard` (radio card), `_Strip`, `_SystemStrip`, `_sample`.
- `lib/features/walkthrough/walkthrough_screen.dart` -- section row styling, Close always as the leading action.
- `lib/app/router.dart` -- `_SplashScreen` with `splashProgressDelay` and `splashLoadingText`.

## Tasks & Acceptance

**Execution:**
- [x] Onboarding, walkthrough, splash; `test/app/splash_test.dart`; walkthrough test closes with Close.

**Acceptance Criteria:**
- Given loading takes longer than 400 ms, when the splash shows, then it reads "Loading your collection…" with a progress bar.

## Implementation Notes

- The Android 12 system splash with the "Step 3" icon is not part of this change: that icon is not in the repo. The Flutter splash uses the wheel glyph.
- With reduced motion, the splash bar stands still (value 0.5).
- Review: inline self-review only (unattended run). Full suite: 780 passed.

## Spec Change Log

## Review Triage Log

## Verification

**Commands:**
- `flutter analyze` -- no issues
- `flutter test` -- 780 passed
