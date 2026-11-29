---
title: 'Onboarding and My pencils collection'
type: 'feature'
created: '2026-11-29'
status: 'done'
baseline_commit: '63c89dc0702d8b68393a950ccd3d4918915334cb'
route: 'dispatch'
review_loop_iteration: 0
context:
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/color-system-model.md'
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/adaptive-layout.md'
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/stack.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The app knows the colour systems, but not which pencils the user owns. Every later feature (matching, harmonies, wheel) has to work from the user's real pencils (CAP-1, CAP-2).

**Approach:** On first launch, onboarding asks for the system and then the box. The choice is saved on the device with drift. Settings can change the system and the box later. The My pencils tab shows the collection as a grid. "Show all" also shows missing pencils, and each pencil's owned or missing state can be changed. A single Riverpod provider, `activePaletteProvider`, exposes the active palette, so later features read only that.

## Boundaries & Constraints

**Always:** The palette comes from `activePalette()` (`lib/core/model/active_palette.dart`) and is never re-derived. Everything is stored with drift on the device, and the state survives a restart. Nothing assumes Supracolor: systems, boxes and labels come from `ColorSystemRepository`. Touch targets are at least 48 dp. Every pencil tile has a semantics label with code, name and owned state. The grid works on both phone and tablet widths, and on compact screens it fills the screen. The one-line note "Colours are approximate, sampled from the printed chart" is shown on My pencils.

**Never:**
- No colour maths, matching or wheel.
- No calibration flow. An inert "Calibration — coming later" card may appear in onboarding.
- No theme or haptics settings yet.
- No network.
- No editing of override hex values. Overrides are read and shown only.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| First launch | empty database | onboarding is shown instead of the shell; it can't be skipped | N/A |
| Finish onboarding | pick the system, then the 80 box | the collection is saved; the shell opens on Wheel; My pencils shows exactly 80 tiles in pen order | N/A |
| Relaunch | collection saved | the shell opens directly; the same 80 pencils show | N/A |
| Remove an owned pencil | mark `010` as not owned | 79 tiles; `activePaletteProvider` no longer has `010`; this survives a restart | N/A |
| Add a single | in show-all, mark a missing pencil as owned | the tile turns owned; the palette grows by 1 | N/A |
| Toggle back | re-add a pencil from the box that was removed, or remove an added single | it returns to the box baseline; nothing is left in the stored changes | N/A |
| Show all | toggle on | every pencil in the system shows; missing ones look visibly different; the owned count is shown, e.g. "80 of 120 owned" | N/A |
| Override | an override row exists for an owned code | the tile uses the override hex and shows an override badge | N/A |
| Change box | Settings: 80 → 40 | every view updates at once to 40 ± the user's changes | N/A |
| Change system | Settings: pick another system, then a box | the new system's collection becomes active; the earlier system's collection stays stored | N/A |
| Stale data | saved system id or box id no longer bundled | onboarding is shown again, pre-selecting what still exists | no crash |

**Decisions (from human):**
- Box change keeps the user's changes: added singles and removed pencils carry over onto the new box. Changes that no longer differ from the new box are dropped as no-ops by the toggle-back rule.
- Ownership: tapping a tile opens a bottom sheet with a large swatch, code, name, hex (override hex if one exists, marked as such) and an "I own this" switch. Tiles never toggle on tap.
- Show all: one grid in pen order. Missing pencils are dimmed, with a dashed outline. Owned pencils look the same as when show-all is off.

</frozen-after-approval>

## Code Map

- `lib/core/model/user_collection.dart`: `UserCollection` (`systemId`, nullable `baseSetId`, `added`, `removed`) and `ColorOverride`. Reuse them unchanged.
- `lib/core/model/active_palette.dart`: `activePalette(system, collection, overrides)` throws if `systemId` doesn't match. Each override replaces the hex in its returned item.
- `lib/data/systems/color_system_repository.dart`: `colorSystemRepositoryProvider`, `listSystems()`, `loadSystem(id)` and `ColorSystemNotFoundError`.
- `lib/app/router.dart` + `routes.dart`: shell branches and `/settings`. Add `/onboarding` outside the shell, plus a redirect that depends on whether a collection exists.
- `lib/features/pencils/pencils_screen.dart` and `lib/features/settings/settings_screen.dart`: these are placeholders to replace. `lib/features/onboarding/` is empty.
- Imports: UI files use `package:material_ui/material_ui.dart`, not `flutter/material.dart`. Core stays pure Dart.
- Host: system `libsqlite3.so.0` is present (aarch64), so drift's `NativeDatabase.memory()` works in `flutter test`.

## Tasks & Acceptance

**Execution:**
- [x] `pubspec.yaml` -- add `drift`, `drift_flutter`, dev `drift_dev` -- persistence per stack.md
- [x] `lib/data/db/app_database.dart` (+ generated) -- schema v1: `app_settings` (single row: active system id), `collections` (system id PK, base set id), `collection_changes` (system id, code, kind added|removed; PK system id+code), `color_overrides` (system id, code, hex, source; PK system id+code); `appDatabaseProvider` -- per-code rows make duplicates impossible
- [x] `lib/data/collection/collection_repository.dart` -- read/write `UserCollection` and overrides; `setOwned(code, bool)` applying the toggle-back rules; `setBase(systemId, setId)` keeping changes (Decisions); streams for reactivity -- the only writer of collection state
- [x] `lib/features/pencils/collection_providers.dart` -- `activeSystemProvider`, `userCollectionProvider`, `overridesProvider`, `activePaletteProvider` (`AsyncValue<List<ColorItem>>`), `showAllProvider` -- the single palette source later features consume
- [x] `lib/features/onboarding/onboarding_screen.dart` -- system step (auto-selected when there is only one), box step (sets as cards with labels), inert calibration card, Finish -- CAP-1
- [x] `lib/app/router.dart`, `routes.dart` -- `/onboarding` route, plus a redirect: no valid collection → `/onboarding`; collection exists and on `/onboarding` → `/wheel` -- first-launch gating
- [x] `lib/features/pencils/pencils_screen.dart` + `pencil_tile.dart` -- grid (`maxCrossAxisExtent` ≈ 112), owned count, show-all toggle, approximate note, detail bottom sheet with "I own this" switch, dimmed dashed missing tiles (Decisions), override badge -- CAP-2
- [x] `lib/features/settings/settings_screen.dart` -- "Colour system" and "Box" list tiles opening pickers that call the collection repository -- CAP-1 change later
- [x] `test/data/collection/collection_repository_test.dart` -- in-memory drift; covers the remove, add, toggle-back, change-box, change-system and persistence rows -- rules
- [x] `test/features/onboarding_flow_test.dart` -- widget tests with in-memory db + fixture/real systems: first launch → onboarding → pick 80 → 80 tiles at 400 dp and 1000 dp widths; relaunch skips onboarding; stale id returns to onboarding -- M0 done-check
- [x] `test/features/pencils_screen_test.dart` -- show-all count text and missing styling, toggling ownership updates count and `activePaletteProvider`, override badge, semantics label -- UI rows

**Acceptance Criteria:**
- Given a fresh install, when the user picks the system and the 80 box, then My pencils shows exactly 80 pencils as a grid at phone (400 dp) and tablet (1000 dp) widths.
- Given any change to the box or the collection, when another screen reads `activePaletteProvider`, then it sees the new palette with no restart.

## Implementation Notes

## Spec Change Log

## Review Triage Log

| # | Layer | Finding | Verdict | Evidence | Route |
|---|-------|---------|---------|----------|-------|
| 1 | edge, blind | Ownership switch fires `setOwned` unawaited with no error handling; read-then-write is outside a transaction | medium | `pencils_screen.dart:176` has no await/catch; `setOwned` reads the collection and writes without `_db.transaction` | patch |
| 2 | edge, blind, verif-gap | Android back on the onboarding box step exits instead of stepping back; Back is untested | low | only the AppBar `BackButton` handles it, and there is no `PopScope`; this matters once more than one system ships | patch |
| 3 | verif-gap, blind | Error and loading branches of `collectionGateRedirect` are untested | medium | deleting the error arm strands users on the blank splash and all tests stay green | patch |
| 4 | verif-gap, blind | The router error-arm comment claims onboarding shows load errors | low | `OnboardingScreen` never reads the status error; a direct correction | patch |
| 5 | verif-gap | Show-all override hex mapping is untested | medium | replacing the mapping with chart items leaves all tests green | patch |
| 6 | blind | The 'Show all' switch has no accessible label | medium | a bare `Switch` beside a separate `Text`; screen readers announce an unlabelled switch | patch |
| 7 | blind | Fixed-aspect tiles may overflow at large text scale | maybe-false | the tile stacks a swatch and two text lines in a fixed height; to be settled by a widget test at 2.0 scale | patch |
| 8 | blind | Test teardown is not registered with `addTearDown` | low | a failing test leaves the DB open, which cascades into other tests; a direct correction | patch |
| 9 | blind | Settings shows 'Singles only' while loading | low | `setLabel ?? 'Singles only'`; a direct correction | patch |
| 10 | verif-gap | The 'Could not save' snackbar paths are untested | low | forcing it needs a fake repository; the choices come from already-loaded systems | defer |
| 11 | edge, blind | `_changeSystem` in Settings has no try/catch | low | it only reads systems that are already loaded; the fix adds a guard | reject |
| 12 | edge, blind | `colorFromHex` crashes on a malformed hex | low | chart hex is validated at load; nothing writes overrides until v1.1 | reject |
| 13 | edge | A system with zero sets leaves onboarding stuck | low | every bundled system has sets; the fix adds a guard | reject |
| 14 | edge | An error carrying a previous value hides behind stale data (router and My pencils) | maybe-false | needs a provider that errors after a ready state; no producer was shown; low even if true | reject |
| 15 | edge | The detail sheet stays empty if its item disappears | low | needs the collection to vanish while the sheet is open | reject |
| 16 | blind | A transient system/collection mismatch during a system switch redirects to onboarding | false | Riverpod marks dependents dirty synchronously and `.future` gives the new values; the test 'Settings: changing the system keeps the earlier collection' passes the exact flow | reject |
| 17 | blind | No migration strategy, schema dump or foreign keys | low | schema v1 has no migrations to run yet | reject |
| 18 | blind | Orphan change rows for dropped codes are never pruned | low | `activePalette` ignores unknown codes | reject |
| 19 | blind | Sheet dismissal in tests uses `tapAt` | low | works at the pinned view sizes | reject |
| 20 | blind | The splash screen is blank | low | shown only while the local DB opens | reject |
| 21 | blind | Spec notes are empty | low | the fix edits this build's spec | reject |
| 22 | blind | The generated DB file is excluded from the diff | false | left out on purpose; build_runner regenerates it during verification | reject |
| 23 | verif-gap | Dead `systemId != system.id` check | low | harmless | reject |

## Verification

**Commands:**
- `dart run build_runner build --delete-conflicting-outputs` -- expected: succeeds
- `flutter analyze` -- expected: No issues found
- `flutter test` -- expected: all tests pass
