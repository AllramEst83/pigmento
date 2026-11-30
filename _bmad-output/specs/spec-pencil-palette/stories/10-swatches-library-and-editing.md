---
title: 'Swatches library and editing'
type: 'feature'
created: '2026-11-30'
status: 'done'
baseline_commit: 'e2ab02e13219ba7577a9efc78b7d9c89858644da'
route: 'dispatch'
review_loop_iteration: 0
context:
  - '{project-root}/_bmad-output/specs/spec-pencil-palette/swatches-export.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The Extract and Wheel results vanish when the user moves on; nothing can be saved. CAP-7 needs named swatches kept in a searchable library and editable as snapshots of the pencils chosen.

**Approach:**
- Store swatches with drift (schema v4).
- Save them from three places:
  - the Extract strip;
  - the Wheel's harmony overlay;
  - a new Wheel "Picks" tray filled by long-press.
- The Swatches tab lists them, with search and filters. A detail screen edits them.
- A swatch is a snapshot. Flags and "Re-match to my pencils" compare it with the current collection without ever changing it on their own.

## Boundaries & Constraints

**Always:**
- A swatch stores everything it shows:
  - name, created/updated dates, system id, source (photo / harmony / picks), harmony type, and an optional thumbnail;
  - ordered entries with code, name, hex, optional original colour hex, optional note, and the top-3 candidates (code, name, hex, ΔE) captured at save time.
- Collection or palette changes never write to swatch tables.
- Only user actions write to swatches: save, rename, reorder, swap, note, delete entry, duplicate, delete, re-match and undo. Each one is a single transaction.
- **Thumbnails:**
  - A photo swatch gets its own thumbnail, re-encoded at no more than 512 px with no EXIF, at `<app support>/swatches/<id>.jpg`. It never points at the Extract tab's last-photo file.
  - Deleting a swatch removes its thumbnail once the undo window closes.
- **Flags:** "Not owned" appears only when the swatch's system is the active system and its code is missing from `activePaletteProvider`.
- **Re-match:**
  - Each entry's original colour (or its hex when there is none) is matched against the active palette.
  - It replaces the entries in one transaction.
  - A snackbar offers Undo, which restores the previous entries exactly.
- **Accessibility:** touch targets are at least 48 dp. Reordering also works without dragging, through move up/down actions.

**Never:**
- No export or share; that is story 11.
- No shopping list, which is story 13, and no swatch import.
- No change to the extraction, matching or harmony maths.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Save from Extract | strip with 6 swatches, then "Save", then a name | swatch: source photo, 6 entries in strip order with original colours and top-3, thumbnail stored | empty strip: Save disabled |
| Save harmony | Wheel with Triadic shown, then "Save harmony" | entries are the base plus the slots, harmony type Triadic, original colour = each target; no-close-pencil slots get the note "No close pencil" | harmony None: no button |
| Picks tray | long-press 3 wheel dots, then Save | tray chips appear in order, each removable; Save names and stores a picks swatch, then the tray clears | long-press of a pencil already in the tray: no duplicate; tray empty: no Save |
| Default name | save dialog | prefilled "Photo 30 Nov 14:05" / "Triadic 30 Nov 14:05" / "Picks 30 Nov 14:05", editable | blank name: Save disabled |
| Persist | save, then restart | the library and every field are kept | N/A |
| Library | 3 swatches | newest first; card shows thumbnail or colour strip, name, date, entry count, a "not owned" badge if any | none: empty state pointing to Extract and Wheel |
| Search | text "sky" / "120" / "olive" | matches name, entry code or entry name (case-insensitive) | no hits: "No swatches match" |
| Filter | chips All / Photo / Harmony / Picks / Not owned | narrows the list; combines with search | N/A |
| Reorder | drag entry 3 to 1, or the move-up action | new order persisted | N/A |
| Swap | entry, then candidate 2 | the entry becomes that pencil (code, name, hex) | N/A |
| Note | edit note "for shadows" | persisted; shown under the entry | N/A |
| Delete entry | delete action | removed, with an undo snackbar | last entry: allowed; the swatch shows an empty state |
| Rename | tap title, edit | persisted | blank: rejected |
| Duplicate | Duplicate | a new swatch "Name (copy)" with copied entries and its own thumbnail copy; opens it | N/A |
| Delete swatch | Delete | removed from the library; Undo restores it with the same id, entries and thumbnail | N/A |
| Snapshot | remove an owned pencil used in a swatch | the swatch is unchanged; that entry shows "Not owned" | N/A |
| Re-match | Re-match | entries matched to the current palette; Undo restores the exact previous entries | swatch system ≠ active system: button disabled with the note "Made with <system name>" |
| Upgrade | v3 database | migrates to v4; existing settings and collection kept | N/A |

**Decisions (from human):**
- Long-press on a Wheel pencil adds it to a "Picks" tray under the Wheel (removable chips). "Save as swatch" names and stores it, then the tray clears. The tray is in memory only.

</frozen-after-approval>

## Code Map

- `lib/data/db/app_database.dart`:
  - schema v3 with the `MigrationStrategy` pattern (`if (from < 3)`);
  - add `Swatches` and `SwatchEntries` tables (entry primary key is swatchId + position; candidates as JSON text);
  - v4 adds them with `m.createTable`;
  - regenerate with build_runner.
- `lib/data/settings/settings_repository.dart` / `lib/data/collection/collection_repository.dart`: the repository and provider pattern for `lib/data/swatches/swatch_repository.dart`. Put pure models in `lib/core/model/swatch.dart` (plain Dart).
- **Extract:**
  - `lib/features/extract/extract_controller.dart`: `extractViewProvider` gives `ExtractView.swatches` (`ExtractSwatch`: `colors`, `pencil`, `candidates`) and `ExtractState` → `photo.display` (`ui.Image`) for the thumbnail.
  - `extract_store.dart` / `photo_loader.dart` show how to encode the JPEG on an isolate.
  - The Save button goes in `swatch_strip.dart` or `extract_controls.dart`.
- **Wheel:**
  - `lib/features/wheel/wheel_controller.dart` `wheelHarmonyProvider` (`HarmonyResult`: `baseSlot`, `slots`, `targetOkLch`, `candidate`, `noClosePencil`) and `wheelHarmonyTypeProvider`.
  - `wheel_screen.dart`: `WheelInteraction` (`onTapUp` and `_spin`) and `WheelGeometry` hit-testing. Add `onLongPress` there, respecting the haptics setting via `WheelHaptics`.
- **Matching:** `lib/core/matching/matcher.dart` `Matcher.match(lab, count: 3)`, used by save (for picks) and by re-match.
- **Swatches screen and routing:** `lib/features/swatches/swatches_screen.dart` is a placeholder. `lib/app/router.dart` + `routes.dart`: add `/swatches/:id` under the swatches branch.
- **Tests:** `test/helpers/collection_harness.dart`, `extract_harness.dart`, `wheel_harness.dart`, and `test/data/settings/settings_repository_test.dart` (copy its migration test).

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/model/swatch.dart` -- `Swatch`, `SwatchEntry`, `SwatchCandidate`, `SwatchSource`
- [x] `lib/data/db/app_database.dart` (+ generated) -- tables and the v4 migration
- [x] `lib/data/swatches/swatch_repository.dart` -- watch all, watch one, create (with thumbnail bytes), rename, reorder, swap, set note, delete entry and restore it, duplicate, delete and restore, replace entries (re-match and undo), thumbnail files through an injectable directory; providers
- [x] `lib/features/swatches/swatch_builders.dart` -- build entries from the extract view, a harmony result, and picks (matched top-3)
- [x] `lib/features/extract/*` -- Save button, name dialog, thumbnail encoding
- [x] `lib/features/wheel/*` -- Save harmony button; long-press → `wheelPicksProvider` tray with chips and Save
- [x] `lib/features/swatches/swatches_screen.dart`, `swatch_card.dart`, `swatch_detail_screen.dart`, `save_swatch_dialog.dart`; `lib/app/router.dart` -- library, search, filters, detail editing, flags, re-match, undo snackbars
- [x] `test/data/swatches/swatch_repository_test.dart` -- CRUD, undo, snapshot (a collection change leaves rows unchanged), v3→v4 migration, thumbnail file lifecycle
- [x] `test/features/swatches_test.dart` -- the library, search, filter and detail rows
- [x] `test/features/swatch_saving_test.dart` -- the save-from-Extract, harmony and Picks rows

**Acceptance Criteria:**
- Given a saved swatch, when an owned pencil in it is removed, then its rows in the database are byte-identical before and after, and the detail flags that entry.
- Given Re-match followed by Undo, when the swatch is read back, then the entries equal the pre-re-match entries exactly.

## Implementation Notes

## Spec Change Log

## Review Triage Log

| # | Layer | Finding | Verdict | Evidence | Route |
|---|-------|---------|---------|----------|-------|
| 1 | blind, edge, verif-gap | The Picks tray survives a system change, so a swatch mixes systems | medium | `wheelPicksProvider` never watches `activeSystemProvider`; `saveSwatch` reads the system id at save time | patch |
| 2 | blind, edge, verif-gap | Save with no active system fails silently; a thumbnail failure fails the whole save | medium | `systemId == null` returns null after the dialog; `image.clone()` sits outside the try | patch |
| 3 | blind, edge | Detail-screen writes and undos have no error handling | medium | e.g. Undo after the swatch was deleted throws `StateError` unhandled | patch |
| 4 | blind, edge | Reorder snaps back, keys are by position, stale indices, repo RangeError | medium | `ValueKey('entry-$i')`; the move only shows after the stream re-emits | patch |
| 5 | blind | Re-match keeps a stale "No close pencil" note | medium | `rematchEntries` copies notes unchanged | patch |
| 6 | blind, edge | One malformed candidates row breaks the whole library | low | direct: try/catch to empty candidates | patch |
| 7 | verif-gap | UI delete never checked to purge the thumbnail | medium | the only UI delete test uses a picks swatch and Undo | patch |
| 8 | verif-gap | Real `/swatches/:id` route, the View action and the not-found state are untested | medium | tests use a hand-copied router | patch |
| 9 | verif-gap | Extract Save not checked at 700/1000 dp | medium | only the 400 dp layout is tested | patch |
| 10 | verif-gap | Save-failure snackbar and `create` rollback are untested | medium | every create succeeds in tests | patch |
| 11 | verif-gap | Screen-reader "Add to picks" action is untested | medium | only long-press is tested | patch |
| 12 | blind, edge | Thumbnails orphaned if the app dies during the delete snackbar | low | rare; the cleanup is a new startup sweep | reject |
| 13 | blind | No foreign key or cascade on entries | low | a single write path deletes entries in the same transaction | reject |
| 14 | blind | Harmony slots with a null candidate are dropped | low | null only with an empty palette, where nothing can be saved | reject |
| 15 | blind | Raw error text in the load-error states | low | local DB errors only; same pattern as earlier stories | reject |
| 16 | blind | Dates use an English month table | low | the app is English-only in v1 | reject |
| 17 | blind | Thumbnail encode runs even when the dialog is cancelled | low | one 512 px encode; harmless | reject |
| 18 | blind | Implementation Notes empty while in-review | low | the fix edits this build's spec | reject |

## Design Notes

- **Top-3 for harmony and picks:** `Matcher.match` on the target (or on the pencil's own Lab for picks), taken at save time.
- **Picks swatches:** the original colour is null, so a re-match uses the entry hex.
- **Delete with undo:** keep the deleted `Swatch` in memory. Undo re-inserts it with the same id. The thumbnail file is removed only after the snackbar closes without Undo.
- **Detail layout:** the detail screen is a pushed route at every width. The library grid uses `maxCrossAxisExtent` of about 320.

## Verification

**Commands:**
- `dart run build_runner build --delete-conflicting-outputs` -- expected: succeeds
- `flutter analyze` -- expected: No issues found
- `flutter test` -- expected: all tests pass
