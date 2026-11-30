---
title: 'Walkthrough screen grouped by screen'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: 'd183f71'
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Nothing in the app explains what each screen and control does (CAP-2).

**Approach:** A bundled, offline walkthrough with one section per screen (Getting started/onboarding, Wheel, Extract incl. Controls and value study, Swatches incl. detail and export, My pencils incl. shopping list, Settings) explaining every control, including those from stories 1–4. Opens from Settings and from a Help action on each main screen that jumps to that screen's section, and once automatically right after the first onboarding.

**Decisions (from human):** auto-open once after onboarding (yes); grouped by screen.

</frozen-after-approval>

## Implementation Notes

- Content: `lib/features/walkthrough/walkthrough_content.dart` — `WalkthroughSection`s (stable ids in `WalkthroughIds`) of `WalkthroughItem(control, what)`; copy verified against the code (labels, chip options, gestures).
- Screen: `lib/features/walkthrough/walkthrough_screen.dart` — `ExpansionTile` per section, max width 720, target section expanded and scrolled to; each item is one merged semantics node. After setup it shows an intro line and a "Start using Pigmento" button; when it cannot pop (it replaced onboarding) Close/system back go to the Wheel.
- Routing: top-level `/walkthrough` (`?section=<id>`, `?setup=1`), pushed on the root navigator like Settings; the collection gate never redirects it (it opens right after setup, possibly before the new collection has loaded).
- Help: `IconButton` (help_outline, tooltip "Help") in the shell app bar; `walkthroughSectionOfBranch` maps the tab (shopping list → My pencils). Settings: "Walkthrough" tile.
- Auto-open once: new `AppSettings.walkthroughShown` (schema v7, default false). Migration sets it true for existing rows, so installs onboarded before this change (e.g. the user's phone) never get it popped up. `OnboardingScreen._finish` checks it after saving the collection, sets it, then `go`es to the walkthrough. To see it on device: clear app data or reinstall.
- Coverage test (`test/features/walkthrough_coverage_test.dart`): scans `lib/features/**` and the shell for literal tooltips and button/chip/tile labels, maps each source folder to its section, and fails if a label is missing from that section's text; also checks every option of the label enums (groupings, harmonies, modes, moods, sorts, filters, export formats/labels/page sizes, wheel models, destinations). Non-control strings are listed explicitly.
- Other tests: `walkthrough_screen_test.dart` (Help per tab at 400/1000 dp opens and expands the right section, Settings entry, every section renders each item, system back after setup → Wheel, semantics + tap-target guideline), onboarding flow updated (walkthrough after first Finish; not after a re-onboarding), settings repo (flag default/persist, v1/v2 migrations mark it shown), swatch migration tests bumped to v7.
- Review: subagent review layers skipped (unattended run); inline self-review.
