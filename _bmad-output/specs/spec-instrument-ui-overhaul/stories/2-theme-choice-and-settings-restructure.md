---
title: 'Theme choice and Settings restructure'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: '0bb6da48eaad34d4b1094a58aeefc4de304e3f80'
context:
  - '{project-root}/docs/design/design-system/01-themes.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The app is hard-coded to `ThemeMode.dark`. Settings is a flat list with no theme choice (SPEC CAP-2).

**Approach:** Store the theme id in the settings row (schema v8, `theme_id` defaulting to `graphite_dark`, where `system` means follow the OS). `app.dart` resolves the stored id through the registry. Settings gains a ThemeSelector radio list (System, Dark, Light, each with a preview chip) and is regrouped into PENCILS, WHEEL, DISPLAY and HELP. On medium and expanded, the sections sit in two columns.

## Boundaries & Constraints

**Always:** A fresh install opens in Dark. A choice applies immediately with a 200 ms cross-fade, and with no animation when the system's Remove animations setting is on. Existing rows keep their labels, behaviour and keys (`haptics-switch`). The walkthrough documents Theme.

**Never:** Put export options in Settings. Fail on an unknown stored id: fall back to graphite_dark.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fresh install | no settings row | themeId graphite_dark, ThemeMode.dark | — |
| Choose Light | tap Light | stored graphite_light, ThemeMode.light | save error → "Could not save: …" snackbar |
| Choose System | tap System | stored system, ThemeMode.system with systemPair | — |
| Restart | stored graphite_light | app opens Light | — |
| Unknown id | stored "old_theme" | treated as graphite_dark | — |
| Upgrade | v7 database | v8 adds theme_id = graphite_dark, other settings kept | — |

</frozen-after-approval>

## Code Map

- `lib/data/db/app_database.dart` -- AppSettings table, schemaVersion 7 → 8, add `themeId` column + migration step; regenerate `.g.dart` with build_runner.
- `lib/data/settings/settings_repository.dart` -- add watchThemeId/themeId/setThemeId and `themeIdProvider`, following the walkthroughShown/haptics pattern.
- `lib/ui/themes/theme_registry.dart` -- add `ThemeSelection.fromId` (mode, dark/light tokens) and `systemThemeId`.
- `lib/app/app.dart` -- watch themeIdProvider; themeAnimationDuration from platform disableAnimations.
- `lib/ui/components/theme_selector.dart` -- new; RadioGroup rows with a 72×40 preview (surface, pencils 010 030 070 140 220, 2 dp primary bar; System = half dark/half light).
- `lib/features/settings/settings_screen.dart` -- regroup with `label-small` overlines; two columns at ≥ 600 dp.
- `lib/features/walkthrough/walkthrough_content.dart` -- add a Theme item to the Settings section.
- `test/data/settings/settings_repository_test.dart` -- migration tests expect v8.

## Tasks & Acceptance

**Execution:**
- [x] DB column + migration + repo + provider; repository tests for default, set, restart, v7→v8.
- [x] ThemeSelection + app wiring; unit test for fromId incl. unknown.
- [x] ThemeSelector component + Settings regroup + two columns; widget tests (selection persists, sections present, two columns at 800 dp).
- [x] Walkthrough Theme entry.

**Acceptance Criteria:**
- Given Settings, when the user taps Light, then the app switches to the light theme without a restart.

## Implementation Notes

- Schema v8: the new `theme_id` column defaults to `graphite_dark`. `SettingsRepository.themeId/watchThemeId/setThemeId` and `themeIdProvider` were added. The migration tests in both the settings and swatch repository suites now expect v8.
- `ThemeSelection.fromId`, in the theme registry, resolves `system`, any registered id, or an unknown id (which falls back to the dark theme of `systemPair`).
- `app.dart` watches `themeIdProvider`. `themeAnimationDuration` is `Motion.medium`, or zero when the platform's disableAnimations is set. This is read from `platformDispatcher`, because no MediaQuery exists above MaterialApp.
- `ThemeSelector` (`lib/ui/components/theme_selector.dart`) is a RadioGroup with a 72×40 preview built from the five chart hexes. System shows half dark and half light. Future named themes appear after a divider.
- Settings is regrouped into PENCILS, WHEEL, DISPLAY and HELP. Each section starts with a `label-small` overline marked as a semantics header. Navigation rows gained a chevron. At ≥ 600 dp there are two columns: Pencils and Wheel on the left, Display and Help on the right.
- The walkthrough's Settings section has a Theme item.
- Tests: `settings_screen_test.dart` (sections, default, choose Light, two columns, the app follows the stored theme live) and `theme_selection_test.dart`. The repository tests cover the theme default, persistence, restarts and the upgrade.
- Review: inline self-review only (unattended run).

## Spec Change Log

## Review Triage Log

## Verification

**Commands:**
- `flutter analyze` -- expected: no issues
- `flutter test` -- expected: all pass
