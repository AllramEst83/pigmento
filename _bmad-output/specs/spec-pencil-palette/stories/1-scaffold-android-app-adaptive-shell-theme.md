---
title: 'Scaffold the Android app with adaptive shell and theme'
type: 'feature'
created: '2026-11-29'
status: 'done'
baseline_commit: 'a60fc941535e3000defaf37bbba291d9cfb2e52b'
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
- [x] repo root -- `flutter create --org se.codedbykay --project-name pigmento --platforms android .` then remove generated counter app/test -- Android-only project with the correct application id
- [x] `pubspec.yaml` -- add `flutter_riverpod`, `go_router` (latest stable); set description -- shell and state per stack.md
- [x] `lib/ui/breakpoints.dart` -- `enum WindowClass {compact, medium, expanded}` + `WindowClass windowClassForWidth(double)` with constants 600/840 -- single source of truth for width classes
- [x] `lib/ui/theme.dart` -- `AppTheme.dark()` / `AppTheme.light()` from one seed via `ColorScheme.fromSeed`, Material 3 -- dark-first theme
- [x] `lib/ui/adaptive_scaffold.dart` -- takes `StatefulNavigationShell`; builds bar / rail / extended rail from `windowClassForWidth`; destinations list (4 tabs) shared by all three; app bar with settings gear -- CAP-11 navigation
- [x] `lib/app/router.dart` -- `GoRouter` with `StatefulShellRoute.indexedStack`, one branch per tab, initial `/wheel`; top-level `/settings` route outside the shell -- navigation preserves per-tab state across resizes
- [x] `lib/features/{wheel,extract,swatches,pencils,settings}/*_screen.dart` -- placeholder screen with title + icon -- destinations to navigate to
- [x] `lib/main.dart`, `lib/app/app.dart` -- `ProviderScope` → `MaterialApp.router` with both themes and `themeMode: ThemeMode.dark` -- app entry
- [x] `lib/core/{color,extraction,matching,harmony}/`, `lib/data/{systems,db,export}/`, `lib/features/onboarding/`, `assets/systems/`, `test/core/` -- `.gitkeep` -- folder layout from stack.md
- [x] `test/ui/breakpoints_test.dart` -- unit-test 0, 599, 600, 839, 840, 1200 -- boundary correctness
- [x] `test/ui/adaptive_scaffold_test.dart` -- widget tests at 599/600/839/840 dp (set `tester.view.physicalSize` + `devicePixelRatio = 1`) asserting nav widget type and `extended`; resize test keeps selected index; tap test changes route; gear opens Settings -- I/O matrix coverage

**Acceptance Criteria:**
- Given the repo after this story, when listing the root, then `android/` exists and no `ios/` or other platform folder exists, and `android/app/build.gradle(.kts)` has `applicationId = "se.codedbykay.pigmento"`.
- Given the app launches, when no route is specified, then the Wheel placeholder is shown in the dark theme.
- Given `flutter analyze` and `flutter test`, when run, then both pass with zero issues/failures.

## Implementation Notes

- Flutter 3.50's `flutter create` template imports Material from the `material_ui` package (`package:material_ui/material_ui.dart`) instead of `package:flutter/material.dart`; the app follows the template. The template's unused `cupertino_icons` dependency was removed.
- `ColorScheme.fromSeed` uses `DynamicSchemeVariant.neutral`: the default tonal-spot variant raises primary chroma to ~36, which would turn the graphite seed into a saturated blue and tint the UI.
- Added `lib/ui/placeholder_view.dart` (shared icon + title widget) so the five placeholder screens do not repeat layout code.
- Route paths live in `lib/app/routes.dart` (`AppRoutes`), shared by the router and the scaffold. Android launch/normal window themes and launch backgrounds are dark (`#FF121316`) in both day and night resources, since the app is dark-only; launcher label is "Pigmento".
- `routerProvider` (Riverpod) owns the `GoRouter`; `createRouter()` is exposed for tests. Settings is opened with `context.push('/settings')`, so back returns to the tab it came from.
- Extra tests beyond the task list: `test/ui/theme_test.dart` (both themes, M3, brightness, low chroma) and `test/app/app_test.dart` (launch shows Wheel in dark theme).

## Spec Change Log

## Review Triage Log

| # | Layer | Finding | Verdict | Evidence | Route |
|---|-------|---------|---------|----------|-------|
| 1 | blind, edge | White launch flash: non-night styles use Theme.Light and launch background is white while app is always dark | medium | `values/styles.xml` parent `Theme.Light.NoTitleBar`; `launch_background.xml` uses `@android:color/white` | patch |
| 2 | blind, verif-gap | Tab order ↔ branch order only linked by comment; only Swatches tab is tested, so a reorder passes | medium | grep of `test/` finds no tap on Wheel/Extract/My pencils; swapping branches leaves all 16 tests green | patch |
| 3 | verif-gap | AppBar title never asserted | low | no `AppBar` reference in `test/`; trivial assertion in the test from #2 | patch |
| 4 | blind | Settings path hard-coded `'/settings'` in scaffold despite `AppRoutes.settings` | low | `adaptive_scaffold.dart` push literal; duplicated source of truth will drift if the route is renamed | patch |
| 5 | blind | Launcher label lowercase `pigmento` | low | `AndroidManifest.xml:3` | patch |
| 6 | blind | Unused `cupertino_icons` dependency, against "adds only riverpod + go_router" | low | still in `pubspec.yaml`; direct deletion | patch |
| 7 | blind | Android build unverified; Kotlin plugin/`builtInKotlin=false` combo may not compile | maybe-false | Generated verbatim by Flutter 3.50 template; settle by `flutter build apk` on a host with the Android SDK | defer |
| 8 | blind | Release build signed with debug key; template TODOs remain | low | template default; real before any release | defer |
| 9 | blind | `.metadata` lists `ios/Runner.xcodeproj` | false | tool-managed migration metadata, no `ios/` folder exists and nothing builds from it | reject |
| 10 | blind | Per-tab state across bar↔rail swap untested | maybe-false | branch navigators have GlobalKeys so they reparent; no branch has sub-routes or state yet — only low if true | reject |
| 11 | blind | Re-tap-to-root untested | false | every branch has only a root route; no observable behaviour | reject |
| 12 | blind | Missing 839 tap, compact→expanded resize, labelType checks | low | matrix rows are all covered; extra permutations add tests for unlikely regressions | reject |
| 13 | blind | 48 dp touch targets unchecked | low | only Material default widgets used, which meet 48 dp | reject |
| 14 | blind | App wiring only tested at default size | low | `app_test` covers launch; shell is covered at all widths in scaffold tests | reject |
| 15 | blind | Theme test only checks light primary against seed | low | dark scheme uses the same `_build`; low regression risk | reject |
| 16 | blind | Placeholder titles duplicated (AppBar + body) | low | placeholders only, replaced in later stories | reject |
| 17 | blind | Story file lacks completion evidence | low | fix edits this build's spec | reject |
| 18 | edge | Double-tap gear stacks two Settings pages | low | requires tap within transition; fix adds a guard | reject |
| 19 | edge | Rail overflows at short heights | false | probe widget test at 640×360, 800×320, 900×340 dp rendered with no exception | reject |
| 20 | edge | Back on non-home tab exits app | false | matches Material guidance (Back does not navigate between bottom-nav views) and go_router default; not a defect | reject |
| 21 | edge | Unregistered `/` or stale deep link shows go_router error page | false | `initialLocation` is `/wheel`; no deep links are configured, so `/` is unreachable | reject |

## Verification

**Commands:**
- `flutter analyze` -- expected: No issues found
- `flutter test` -- expected: all tests pass
- `grep -rn applicationId android/app/` -- expected: `se.codedbykay.pigmento`

**Manual checks (if no CLI):**
- On a phone/tablet later: rotate and split-screen; nav type follows width.
