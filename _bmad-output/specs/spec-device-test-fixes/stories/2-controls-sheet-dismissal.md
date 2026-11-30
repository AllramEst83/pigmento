---
title: 'Easy dismissal of the Extract Controls pane'
type: 'bugfix'
created: '2026-11-30'
status: 'done'
route: 'oneshot'
review_loop_iteration: 0
baseline_commit: '6930550'
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** On compact widths the Controls sheet only closes by aiming at its small drag handle (CAP-4).

**Approach:** A tap anywhere above the sheet closes it, and dragging down on the sheet body (content at its top) or flinging down closes it; sliders and inner scrolling never close it.

</frozen-after-approval>

## Implementation Notes

- Root cause of "tap above does nothing": Extract lives in a `StatefulShellRoute` branch navigator, while the AppBar belongs to the shell `AdaptiveScaffold`. `showModalBottomSheet` used the branch navigator, so its barrier never covered the app bar the user tapped. Now `useRootNavigator: true`.
- Swipe-down: the sheet body is a `DraggableScrollableSheet` (initial = max = `controlsSheetSize` 0.8, min 0, `snap: true`), with its scroll controller passed to `ExtractControls` (new optional `scrollController`; `shrinkWrap` only when absent, so the side-panel layouts are unchanged). Dragging down at the top shrinks the sheet; releasing snaps to closed (min 0, closes via `shouldCloseOnMinExtent`) or back open. Sliders use horizontal drags, so they win their gesture arena.
- The sheet's list now builds lazily; the existing neutral-spot test scrolls with `scrollUntilVisible` instead of `ensureVisible`.
- Tests added in `test/features/extract_screen_test.dart` (group "compact controls sheet dismissal"): root navigator, tap above closes, long drag closes, short drag snaps back, slider drag keeps it open and changes the count.
- Pre-existing failures unrelated to this story (fail identically at baseline): wheel goldens (6), fixture-photo snapshots (3), supracolor asset generator (1). Logged to deferred-work.
- Review: subagent review layers skipped (unattended run); inline self-review — `Navigator.of(context).pop()` in ExtractControls still pops the sheet (now the root route); snackbars use the app-level ScaffoldMessenger, unaffected.
