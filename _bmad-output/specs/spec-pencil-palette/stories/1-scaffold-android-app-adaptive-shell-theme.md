---
title: 'Scaffold the Android app with adaptive shell and theme'
type: 'feature'
created: '2026-11-29'
status: 'ready-for-dev'
route: 'dispatch'
review_loop_iteration: 0
context:
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/stack.md'
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/adaptive-layout.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** There is no app yet. Every later story (colour data, onboarding, wheel, extraction) needs a Flutter Android project with the agreed folder layout, a navigation shell that adapts to window width, and a theme.

**Approach:** Create the Flutter project in the repo root for Android only (`se.codedbykay.pigmento`). Add a `go_router` `StatefulShellRoute` whose scaffold shows a bottom bar, a navigation rail or an extended rail based purely on width (600 / 840 dp). Add a dark-first Material 3 theme with a light variant. Every destination is a placeholder screen. Decisions below settle the tabs, theme mode and seed.

## Boundaries & Constraints

**Always:** Window class comes from the available width only (`MediaQuery.sizeOf(context).width`), never device type or orientation. Compact < 600, Medium 600–839, Expanded ≥ 840. Touch targets ≥ 48 dp (Material defaults). Riverpod `ProviderScope` wraps the app. Folders follow `stack.md`, with an empty `core/`, `data/` and per-feature folders kept in place by `.gitkeep`.

**Never:** No `ios/`, `web/`, `linux/`, `macos/` or `windows/` folders. No colour-system data, drift, freezed, onboarding logic, or pane layouts inside screens (later stories). No persistence of theme choice yet. No device-type checks (`Platform`, shortestSide heuristics).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Compact edge | width 599 dp | `NavigationBar` shown, no rail | N/A |
| Medium low edge | width 600 dp | `NavigationRail` (not extended), no bar | N/A |
| Medium high edge | width 839 dp | `NavigationRail` (not extended) | N/A |
| Expanded edge | width 840 dp | `NavigationRail` with `extended: true` | N/A |
| Resize / split-screen | width changes 840 → 500 while on tab 3 | nav switches to bar; tab 3 stays selected | N/A |
| Tap destination | tap "Swatches" in any nav | route changes to `/swatches`, placeholder shown | N/A |
| Open settings | tap gear in app bar (any width) | `/settings` pushed full-screen above the shell; back returns to previous tab | N/A |

**Decisions (from human):**
- Navigation: four shell tabs (Wheel (home, `/wheel`), Extract, Swatches, My pencils). Settings is a gear `IconButton` in the shell's app bar at every width, and opens `/settings` as a route outside the shell.
- Theme: `themeMode` is always `ThemeMode.dark` for now. `AppTheme.light()` exists and is tested, but nothing selects it until the Settings story.
- Seed: a muted graphite (low-chroma slate grey, e.g. `#5F6670`) passed to `ColorScheme.fromSeed`, so the UI does not tint pencil colours.

</frozen-after-approval>

## Code Map

- Repo root: no Flutter code yet. Only `docs/`, `_bmad*/`, `.agents/`, `.claude/`, `README.md`. There is no root `.gitignore`; `flutter create` will add one, so review it and keep `_bmad*` tracked.
- Toolchain: Flutter 3.50.1 / Dart 3.14.0 at `~/flutter/bin`. No Java or Android SDK on this host (aarch64 Raspberry Pi), so `flutter build apk` cannot run here. Verification is `flutter analyze` plus `flutter test` (host VM, no device needed).
- `_bmad-output/specs/spec-pencil-palette/stack.md`: folder tree and packages. This story adds only `flutter_riverpod` and `go_router`.
- `_bmad-output/specs/spec-pencil-palette/adaptive-layout.md`: breakpoints and nav types. Pane layouts are out of scope here.

## Tasks & Acceptance

**Execution:**
- [ ] repo root -- `flutter create --org se.codedbykay --project-name pigmento --platforms android .` then remove generated counter app/test -- Android-only project with the correct application id
- [ ] `pubspec.yaml` -- add `flutter_riverpod`, `go_router` (latest stable); set description -- shell and state per stack.md
- [ ] `lib/ui/breakpoints.dart` -- `enum WindowClass {compact, medium, expanded}` + `WindowClass windowClassForWidth(double)` with constants 600/840 -- single source of truth for width classes
- [ ] `lib/ui/theme.dart` -- `AppTheme.dark()` / `AppTheme.light()` from one seed via `ColorScheme.fromSeed`, Material 3 -- dark-first theme
- [ ] `lib/ui/adaptive_scaffold.dart` -- takes `StatefulNavigationShell`; builds bar / rail / extended rail from `windowClassForWidth`; destinations list (4 tabs) shared by all three; app bar with settings gear -- CAP-11 navigation
- [ ] `lib/app/router.dart` -- `GoRouter` with `StatefulShellRoute.indexedStack`, one branch per tab, initial `/wheel`; top-level `/settings` route outside the shell -- navigation preserves per-tab state across resizes
- [ ] `lib/features/{wheel,extract,swatches,pencils,settings}/*_screen.dart` -- placeholder screen with title + icon -- destinations to navigate to
- [ ] `lib/main.dart`, `lib/app/app.dart` -- `ProviderScope` → `MaterialApp.router` with both themes and `themeMode: ThemeMode.dark` -- app entry
- [ ] `lib/core/{color,extraction,matching,harmony}/`, `lib/data/{systems,db,export}/`, `lib/features/onboarding/`, `assets/systems/`, `test/core/` -- `.gitkeep` -- folder layout from stack.md
- [ ] `test/ui/breakpoints_test.dart` -- unit-test 0, 599, 600, 839, 840, 1200 -- boundary correctness
- [ ] `test/ui/adaptive_scaffold_test.dart` -- widget tests at 599/600/839/840 dp (set `tester.view.physicalSize` + `devicePixelRatio = 1`) asserting nav widget type and `extended`; resize test keeps selected index; tap test changes route; gear opens Settings -- I/O matrix coverage

**Acceptance Criteria:**
- Given the repo after this story, when listing the root, then `android/` exists and no `ios/` or other platform folder exists, and `android/app/build.gradle(.kts)` has `applicationId = "se.codedbykay.pigmento"`.
- Given the app launches, when no route is specified, then the Wheel placeholder is shown in the dark theme.
- Given `flutter analyze` and `flutter test`, when run, then both pass with zero issues/failures.

## Implementation Notes

## Spec Change Log

## Review Triage Log

## Verification

**Commands:**
- `flutter analyze` -- expected: No issues found
- `flutter test` -- expected: all tests pass
- `grep -rn applicationId android/app/` -- expected: `se.codedbykay.pigmento`

**Manual checks (if no CLI):**
- On a phone/tablet later: rotate and split-screen; nav type follows width.
