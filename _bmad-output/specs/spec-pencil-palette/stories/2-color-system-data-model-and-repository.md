---
title: 'Colour system data model and repository'
type: 'feature'
created: '2026-11-29'
status: 'done'
baseline_commit: 'aff69d6e75c9a4269e25e655cad42814963e622f'
route: 'dispatch'
review_loop_iteration: 0
context:
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/color-system-model.md'
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/stack.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The app has no colour data. Onboarding, the collection, matching and the wheel all need pencils loaded from bundled data. Adding a new pencil range must not need any code change.

**Approach:** Define the five models from `color-system-model.md` as immutable, JSON-serialisable types. A committed generator script turns `docs/supracolor.json` into the bundled asset `assets/systems/cda_supracolor_soft.json`, which adds system metadata and the ColorSets derived from `boxes`. A repository discovers and loads every `assets/systems/*.json` and validates it. A synthetic fixture system, with a different code format and different box sizes, proves that nothing assumes Supracolor.

## Boundaries & Constraints

**Always:** Models are pure Dart in `lib/core/model/` (no Flutter imports), using `freezed` + `json_serializable` per `stack.md`. Generated `*.freezed.dart` / `*.g.dart` files are committed. Items keep the source file order, which is pen-number order. The repository finds systems through the asset manifest (`AssetManifest.loadFromAssetBundle`) by listing `assets/systems/*.json`, so dropping in a new file is the whole change. The active-palette rule (set + added − removed, with overrides superseding the chart hex) is one pure function in core. Code is compared as an opaque string everywhere.

**Never:** No Supracolor-specific constants, code formats (`\d{3}`) or box sizes in `lib/`. No drift, onboarding, UI screens or Riverpod collection state (story 3). No Lab/OKLab conversion or cached `lab` value; story 4 adds the colour maths and caches lab on top of these models. No edits to `docs/supracolor.json`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Supracolor load | bundled `cda-supracolor-soft` | 120 items in pen order; sets of size 12/18/30/40/80/120, each `codes.length == size` | N/A |
| Fixture load | synthetic system (codes like `S-07`, boxes 6/15) | loads through the same code path; sets 6 and 15 | N/A |
| Discovery | asset manifest with two system files | `listSystems()` returns both summaries (id, brand, name) | N/A |
| Active palette | 12 set, added `[X]`, removed `[Y∈set]` | 12 − 1 + 1 items in system order; X included, Y excluded | N/A |
| Added already in set / removed not owned | duplicates or no-ops | no duplicates; no error | N/A |
| Override | override hex for code in palette | that item's effective hex is the override; others unchanged | N/A |
| Unknown code | collection/override/set references a code not in the system | ignored in the palette; the set case fails validation | set: `FormatException` naming the system id and code |
| Invalid asset | duplicate code, bad hex, `size != codes.length`, unknown set code | load fails | `FormatException` naming the system id and the problem |
| Unknown system id | `loadSystem('nope')` | — | `ArgumentError` / typed not-found error |

</frozen-after-approval>

## Code Map

- `docs/supracolor.json`: the source, an array of 120 `{code, name, hex, boxes[]}`. Already checked: box counts are 12/18/30/40/80/120, codes are unique 3-digit strings, and hex values are uppercase `#RRGGBB`. Read it but never edit it.
- `lib/core/`: empty `.gitkeep` folders from story 1. Add `lib/core/model/` beside them.
- `lib/data/systems/.gitkeep`: the repository goes here.
- `assets/systems/.gitkeep`: the generated asset goes here, and `pubspec.yaml` must register `assets/systems/` under `flutter: assets:`.
- `pubspec.yaml`: runtime dependencies are `material_ui`, `flutter_riverpod` and `go_router`. Add `freezed_annotation` and `json_annotation`, plus dev `build_runner`, `freezed` and `json_serializable`.
- Import convention: Flutter 3.50 uses `package:material_ui/material_ui.dart`. Core files import neither it nor `package:flutter/*`.
- Riverpod providers live next to their feature (see `lib/app/router.dart` `routerProvider`).

## Tasks & Acceptance

**Execution:**
- [x] `pubspec.yaml` -- add freezed/json deps; register `assets/systems/` -- models + bundled data
- [x] `lib/core/model/color_system.dart` (+ generated) -- `ColorSystem` (id, brand, name, medium, version, attribution, items, sets), `ColorItem` (code, name, hex, lightfastness?, tags default `[]`), `ColorSet` (id, label, size, codes) -- the system shape
- [x] `lib/core/model/user_collection.dart` (+ generated) -- `UserCollection` (systemId, baseSetId, added, removed), `ColorOverride` (systemId, code, hex, source) -- user-owned state shapes for story 3 / v1.1
- [x] `lib/core/model/active_palette.dart` -- `List<ColorItem> activePalette(ColorSystem, UserCollection, Iterable<ColorOverride>)` -- the one place the rule lives
- [x] `tool/generate_systems.dart` -- reads `docs/supracolor.json`, writes `assets/systems/cda_supracolor_soft.json` with metadata (id `cda-supracolor-soft`, brand Caran d'Ache, name Supracolor Soft, medium watercolour pencil, version from source date, attribution to the 2008 chart) and sets `box-12`…`box-120` labelled "Box of N", sorted by size; fail if derived counts ≠ size -- reproducible asset
- [x] `assets/systems/cda_supracolor_soft.json` -- generated output, committed -- bundled data
- [x] `lib/data/systems/color_system_repository.dart` -- `ColorSystemRepository(AssetBundle)`: `listSystems()`, `loadSystem(id)` with validation and caching; `colorSystemRepositoryProvider` -- system-agnostic loading
- [x] `test/fixtures/systems/synthetic_test_system.json` -- ~15 items, codes `S-01`… , sets of 6 and 15 -- system-agnostic proof
- [x] `test/core/model/active_palette_test.dart` -- matrix rows: active palette, duplicates/no-ops, override, unknown codes -- rule coverage
- [x] `test/data/systems/color_system_repository_test.dart` -- fake `AssetBundle` serving the real asset + fixture + broken variants; covers load, discovery, invalid-asset and unknown-id rows -- loader coverage
- [x] `test/data/systems/supracolor_asset_test.dart` -- asset equals fresh generator output from `docs/supracolor.json`; counts 12/18/30/40/80/120 -- asset never drifts from source

**Acceptance Criteria:**
- Given the `lib/` sources, when searched case-insensitively for `supracolor`, then there are no matches. A review of the code also finds no 3-digit code pattern and no box-size literal.
- Given `dart run tool/generate_systems.dart` is re-run, when diffing, then the committed asset is unchanged.
- Given a new valid `assets/systems/x.json` file is added, when the app runs, then `listSystems()` includes it with no code change.

## Implementation Notes

## Spec Change Log

## Review Triage Log

| # | Layer | Finding | Verdict | Evidence | Route |
|---|-------|---------|---------|----------|-------|
| 1 | blind, edge | Validator lives in a Flutter file, so the generator never validates its output (duplicate source codes or repeated box sizes can offset a missing member) | medium | `tool/generate_systems.dart` only checks counts; `entry.boxes` is not deduped | patch |
| 2 | edge, verif-gap | `catchError` rethrows with `throw e`, losing the stack trace | low | `_loadAll` in the repository; a direct correction | patch |
| 3 | verif-gap, blind | Retry after a failed load is untested | medium | deleting `_systems = null` leaves all tests green; one transient failure would disable every system | patch |
| 4 | verif-gap, blind | 'Last override wins' is untested | low | no test passes two overrides for the same code | patch |
| 5 | verif-gap | Validation branches (duplicate set id or set code, empty id, empty items, empty code) are untested | medium | removing the checks leaves all tests green | patch |
| 6 | verif-gap, blind | Subdirectory exclusion and path ordering of `listSystems` are untested | low | no producer or consumer of either yet | defer |
| 7 | blind, edge | Override hex is not validated before `copyWith` | low | overrides have no producer until v1.1 calibration; the fix adds a guard | reject |
| 8 | blind | Mixed-case hex is accepted and not normalised | low | the source is uppercase; downstream hex parsing is case-insensitive | reject |
| 9 | blind, edge | Missing checks: empty set id or label, size <= 0, no sets | low | no bundled file triggers these; the fix adds guards | reject |
| 10 | blind, edge | One bad bundled file blocks every system | low | the frozen matrix says the load fails; the bundled assets load in the `rootBundle` test, so a bad file fails CI before it ships | reject |
| 11 | blind | `ColorSystemNotFoundError extends ArgumentError` | false | the frozen matrix specifies `ArgumentError` / a typed not-found error | reject |
| 12 | blind | An unknown `baseSetId` silently drops the box | low | set ids are generated deterministically as `box-<size>`; a stale id is unlikely | reject |
| 13 | blind | Diff omits the asset, the generated code and the lock file | false | left out on purpose; the asset-equals-generator test and the build_runner idempotence check cover them | reject |
| 14 | blind | Implementation Notes are empty | low | the fix edits this build's spec | reject |
| 15 | blind | Generator paths are relative to the cwd | low | verification always runs from the repo root | reject |
| 16 | blind | `added`/`removed` are Lists but mean sets | low | `activePalette` dedupes; persistence arrives in story 3 | reject |
| 17 | edge | An empty system id gives an unclear error | low | an edge case of a rejected input; cosmetic | reject |
| 18 | edge | An upper-case `.JSON` extension is skipped | low | asset naming convention is lowercase | reject |
| 19 | edge | The broken-box test assumes `source[0]` is in box 12 | low | 001 White is in every box; this only changes if the source is re-extracted | reject |
| 20 | edge | `version` is hard-coded to `2008-chart` | false | the source has no date field; the Design Notes give `2008-chart` | reject |

## Design Notes

Asset shape (excerpt):

```json
{"id": "cda-supracolor-soft", "brand": "Caran d'Ache", "name": "Supracolor Soft",
 "medium": "watercolour pencil", "version": "2008-chart", "attribution": "…",
 "items": [{"code": "001", "name": "White", "hex": "#FFFFFF", "tags": []}],
 "sets": [{"id": "box-12", "label": "Box of 12", "size": 12, "codes": ["001", "…"]}]}
```

## Verification

**Commands:**
- `dart run build_runner build --delete-conflicting-outputs` -- expected: succeeds, no diff in committed generated files
- `dart run tool/generate_systems.dart && git diff --exit-code assets/` -- expected: exit 0
- `flutter analyze` -- expected: No issues found
- `flutter test` -- expected: all tests pass
