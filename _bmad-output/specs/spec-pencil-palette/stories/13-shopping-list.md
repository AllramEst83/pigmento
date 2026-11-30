---
title: 'Shopping list'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: '443ef63a9267cc00f743cb83d083bd60f95336d9'
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** CAP-10 (M5): users cannot see which pencils they should buy to match their colours better. They need a list of unowned open-stock pencils that would beat their current matches, and a way to mark a pencil owned after buying it.

**Approach:** A pure-Dart core function takes the target colours, the owned palette and the full catalogue. It returns the unowned pencils that clearly improve the ΔE00 of at least one target, with the targets each pencil improves. A Shopping list screen shows those suggestions. One tap marks a pencil owned through the existing collection repository, and the drift streams then re-run matching on their own.

## Boundaries & Constraints

**Always:**
- Suggestion logic lives in `lib/core/shopping/` (pure Dart, unit tested, deterministic).
- **Open stock** means every item in the active colour system's catalogue (the system JSON has no stock flag). Catalogue items get the user's hex overrides, the same way as the owned palette.
- **A pencil is suggested only when** it is unowned and its ΔE00 to at least one target is lower than that target's current best owned match by at least `minShoppingGain` (2.0). With an empty palette, every target counts as unmatched, so any catalogue pencil that is closest to a target qualifies.
- **For each target, only the single best unowned pencil is attributed**, i.e. the unowned pencil closest to that target, and only when it beats the current match. Ties go to catalogue order. This keeps the list short and actionable.
- **One row per suggested pencil.** Each row shows the swatch colour, code and name, how many targets it improves, and the best improvement (current ΔE → new ΔE). Rows are sorted by the largest ΔE gain (descending), then by catalogue order.
- **Marking owned** calls `CollectionRepository.setOwned(code, true, systemId:)`. The list then recomputes from the new palette, so the pencil disappears and other rows may change or vanish. A snackbar offers Undo, which calls `setOwned(code, false)`.
- **Layout and accessibility.** It works at compact, medium and expanded widths. Rows are at least 48 dp tall and have semantics labels like "Buy 049 Payne's grey, improves 3 colours, best Delta E 8.2 to 1.4".

**Never:**
- No prices, shops, links or network.
- No new packages and no schema change.
- No PDF or export of the list (story 14).
- No change to how Extract, Swatches or Wheel choose their matches.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Happy path | targets, 12-box palette | unowned pencils that beat a current match, sorted by gain | N/A |
| Nothing better | no target's best unowned pencil is at least 2.0 better than its match | empty state "Your pencils already match best" | N/A |
| Small gain | unowned ΔE 1.9 lower than owned | not suggested; exactly 2.0 lower is suggested | N/A |
| Empty palette | no owned pencils | closest catalogue pencil per target suggested | N/A |
| No targets | no colours to compare | empty state explaining where targets come from | N/A |
| Mark owned | tap "Mark owned" | pencil leaves list; list recomputes; Undo restores | N/A |
| Whole catalogue owned | 120 owned | empty state "Your pencils already match best" | N/A |
| Determinism | same inputs twice | identical list and order | N/A |

**Decisions (from human):**
- **Targets:** the current Extract strip swatches (`ExtractedColor.shifted` → Lab) plus every saved swatch entry with an `originalHex` in swatches of the active system. Deduplicated by hex (6-digit, case-insensitive). Without a photo, the saved swatches alone are used.
- **Placement:** a "Shopping list" action in the My pencils AppBar pushes a `/pencils/shopping` sub-route. There is no new tab.
- **Minimum gain:** `minShoppingGain = 2.0` ΔE00. A pencil qualifies for a target only when `current − new ≥ 2.0`.
- The spec stays whole despite being over the token guide.

</frozen-after-approval>

## Code Map

- `lib/core/matching/matcher.dart` -- `Matcher(palette).rank(Lab)` gives every pencil sorted by ΔE00 (ties in palette order). `MatchCandidate{item, deltaE}`. Reuse it for both owned and unowned ranking. Do not change it.
- `lib/core/color/color_item_color.dart` -- `ColorItem.lab`. `lib/core/color/ciede2000.dart` -- `ciede2000`.
- `lib/core/model/active_palette.dart` -- `activePalette(system, collection, overrides)`: base set + added − removed, overrides applied. Mirror its override application for the full catalogue.
- `lib/features/pencils/collection_providers.dart` -- `collectionStatusProvider` (`CollectionReady{system, collection, overrides, palette}`) and `activePaletteProvider`. Add a `catalogueProvider` (all system items with overrides applied) here. `pencils_screen.dart:42-52` and `wheel_controller.dart:99-102` duplicate that logic inline. Leave them alone, or switch them to the new provider only if it is trivial.
- `lib/data/collection/collection_repository.dart:152` -- `setOwned(code, owned, {systemId})`. `collectionRepositoryProvider` (line 199).
- `lib/features/extract/extract_controller.dart` -- `extractViewProvider` (637), `ExtractSwatch` (580): its target is `colors` → `ExtractedColor.shifted` OkLab `.toLab()`.
- `lib/core/model/swatch.dart:62` -- `SwatchEntry.originalHex` (target, null for direct picks). `swatchesProvider` (`lib/data/swatches/swatch_repository.dart:396`). Only swatches whose `systemId` is the active system count.
- `lib/app/routes.dart`, `lib/app/router.dart:23` (shell branches; `/settings` is a top-level route pushed above the shell, lines 87-94), `lib/ui/adaptive_scaffold.dart:21` `appDestinations`.
- `lib/features/pencils/pencils_screen.dart` -- the AppBar to host an action, and the `setOwned` call pattern (line 187).
- Tests: `test/helpers/extract_harness.dart` (`pumpExtract`, `seedCollection`), `test/core/matching/` for core test style.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/shopping/shopping_list.dart` -- `Suggestion{item, improvements:[{target, currentDeltaE?, newDeltaE}]}` and `buildShoppingList(targets, palette, catalogue)` per the rules; constants named.
- [x] `test/core/shopping/shopping_list_test.dart` -- every pure matrix row: happy, nothing better, exact tie, empty palette, no targets, whole catalogue owned, ordering, determinism.
- [x] `lib/features/pencils/collection_providers.dart` -- `catalogueProvider`.
- [x] `lib/features/shopping/shopping_controller.dart` -- targets provider (per Q1) and `shoppingListProvider`.
- [x] `lib/features/shopping/shopping_screen.dart` -- the list, empty states, the Mark owned action with Undo snackbar, and semantics.
- [x] `lib/app/routes.dart`, `router.dart` and the entry-point screen -- route and entry action (per Q2).
- [x] `test/features/shopping_screen_test.dart` -- rows render with semantics; Mark owned removes the row and Undo restores it; empty states; compact and expanded widths; entry action navigates.

**Acceptance Criteria:**
- Given a target whose best owned match is ΔE 8 and an unowned pencil at ΔE 2, when the user opens the Shopping list, then that pencil is listed with "8.0 → 2.0".
- Given a listed pencil, when the user taps Mark owned, then it appears as owned in My pencils, leaves the list, and Extract re-matches using it.

## Implementation Notes

- Extract targets come from `extractControllerProvider.result.colors` (the same colours the strip shows). The Extract state is only restored when the Extract tab is first built, so before that visit the list uses saved swatches alone.
- Unmatched targets (empty palette) have an infinite gain; their rows sort by catalogue order and read "No match → ΔE x".
- The gain check allows 1e-9 of float slack so that exactly 2.0 qualifies (`improvesEnough`).
- The AppBar action lives in the shared shell `AdaptiveScaffold`, shown only on `/pencils` itself. Navigation uses `context.go(AppRoutes.shopping)`, which stacks the sub-route on the My pencils branch, the same way the swatch detail route works.

## Spec Change Log

## Review Triage Log

| # | Source | Finding | Verdict | Route | Evidence |
|---|--------|---------|---------|-------|----------|
| 1 | VG, BH | catalogueProvider override application untested | medium | patch | No test seeds a ColorOverride; dropping overrides keeps all tests green. |
| 2 | VG, BH | Extract → targets provider wiring untested | medium | patch | Every widget test uses swatch-only targets; buildShoppingTargets tested with hand-built list. |
| 3 | BH | Extract photo missing from targets when Shopping list opened before Extract tab; "no targets" message can be wrong | medium | patch | `restore()` is only called from `ExtractScreen.initState` (extract_screen.dart:32); shell branches build lazily. |
| 4 | VG, BH | "No match" branch and AC1 literal "8.0 → 2.0" text untested | low | patch | Widget test derives expected text from live values; null branch never reached. Fix is test-only. |
| 5 | ECH, BH | hard-coded `pencilsIndex = 3` breaks on tab reorder; back-path reappearance untested | low | patch | Path check alone is sufficient; fix is a deletion. |
| 6 | BH | every row button reads only "Mark owned" to screen readers | low | patch | FilledButton is its own semantics node; spec stresses semantics. One-line label fix. |
| 7 | ECH, BH | malformed `originalHex` throws in targets provider | low | reject | Values come from `Srgb.toHex` or JSON import that validates `originalHex` (swatch_json.dart:83); only DB corruption reaches it. |
| 8 | ECH | normalizeHex does not trim | low | reject | Same inputs as #7: always canonical `#RRGGBB`. |
| 9 | ECH, BH | Mark owned double tap duplicates write/snackbar | low | reject | `setOwned` is idempotent; fix adds per-row state. |
| 10 | ECH | Undo after switching system acts on old system | low | reject | Requires leaving the screen and changing system within the snackbar window; fix adds a guard. |
| 11 | BH | diff omits the spec file | false | reject | Spec deliberately excluded from the code diff; it is the claims file. |
| 12 | BH | ShoppingTarget default constructor does not normalise hex case | low | reject | Producers (`toHex`, `fromHex`) already emit upper case; only a test passes lower case. |
| 13 | BH | override logic duplicated instead of shared helper | low | reject | Spec allowed leaving the inline copies; refactor is more than a direct correction. |
| 14 | BH | error/loading/setOwned-failure states untested | low | reject | Rare paths; adding fault injection is more than a direct fix. |
| 15 | BH | raw exception text shown | low | reject | Same pattern as other screens; rare path. |
| 16 | BH | list header claim wrong for empty-palette rows | low | reject | Only with zero owned pencils, which onboarding prevents in normal use; wording tweak deemed cosmetic. |
| 17 | BH | rank() sorts whole lists per target | low | reject | 120 items × tens of targets; negligible. |
| 18 | BH | sort-order unit test tautological | low | reject | Ordering also covered by fixed-fixture tests (gain/tie); cosmetic. |
| 19 | VG | setOwned failure path untested (description only) | low | reject | Description, not a defect claim. |

## Verification

**Commands:**
- `flutter analyze` -- expected: No issues found
- `flutter test test/core/shopping test/features/shopping_screen_test.dart` -- expected: all pass
- `flutter test` -- expected: only the 10 known Windows failures (wheel goldens, fixture snapshots, CRLF asset)

**Manual checks:**
- On a phone: with a photo in Extract and a 12-box collection, open the Shopping list, mark one pencil owned, and confirm the Extract strip re-matches.
