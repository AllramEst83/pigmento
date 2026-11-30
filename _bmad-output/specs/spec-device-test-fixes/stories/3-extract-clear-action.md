---
title: 'Clear action on the Extract screen'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'oneshot'
review_loop_iteration: 0
baseline_commit: '1078db1'
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Extract can only be reset by importing another photo (CAP-3).

**Approach:** A visible Clear action returns Extract to its empty state and deletes the stored last extract so it does not reopen after a restart; a snackbar Undo brings it back (SPEC assumption). Saved swatches are never touched.

</frozen-after-approval>

## Implementation Notes

- `ExtractStore.clear()` added (file store deletes photo + settings through its write queue; `MemoryExtractStore` fake updated).
- `ExtractController.clear()` bumps the pick token and generation (drops in-flight loads/extractions), keeps the removed state in a `_ClearedExtract` snapshot (the display image is not disposed while undoable), resets to the empty state keeping preferences (count, mode, mood, sort, value settings; locks and white balance go, as with a new photo), and queues store load-then-clear so an undo can store the photo bytes again. Returns a clear id.
- `undoClear()` restores the snapshot, re-stores photo + settings, and re-extracts if the clear had interrupted an extraction. `discardClear([id])` disposes the snapshot; the id stops an older snackbar's close from discarding a newer clear. A new photo discards any snapshot.
- UI: `ExtractClearButton` (`lib/features/extract/extract_clear.dart`, icon `delete_sweep_outlined`, tooltip "Clear photo", 48 dp) beside Save in compact and medium layouts, under Save in expanded. Snackbar "Photo cleared" with Undo, `persist: false` like the app's other undo snackbars.
- Preferences survive within the session; after a restart with nothing stored they are back to defaults, because preferences were only ever persisted with an extract (pre-existing design, unchanged).
- Tests: `test/features/extract_clear_test.dart` — all three widths, undo, no reopen after restart, swatches untouched, new photo after clear, clear → undo → clear → undo.
- Review: subagent review layers skipped (unattended run); inline self-review added the re-extract on undo. Known edge, not fixed: two clears queued faster than the store writes run can leave the second clear's undo unable to re-store the photo (the in-memory undo still works; only the restart copy is lost).
