---
title: 'Readable aspect-ratio pane on the crop screen'
type: 'bugfix'
created: '2026-11-30'
status: 'done'
route: 'oneshot'
review_loop_iteration: 0
baseline_commit: 'ffd5ad14bdc0fe5112c6e1355c917b836bc41922'
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** On device, the crop screen's aspect-ratio pane is white and the selected ratio turns white too, so it disappears (CAP-1).

**Approach:** Make the uCrop aspect-ratio pane dark like the rest of the crop UI, and keep the selected ratio clearly distinct from the unselected ones.

</frozen-after-approval>

## Implementation Notes

- Root cause: uCrop 2.2.11 paints the aspect-ratio/rotate/scale pane with the drawable `ucrop_wrapper_controls_shape`, whose fill is hard-coded `@android:color/white`. The earlier fix (292e888) overrode colour resources only, which this drawable ignores.
- Added `android/app/src/main/res/drawable/ucrop_wrapper_controls_shape.xml` (same name, so the app resource wins the merge) filled with `ucrop_color_widget_background` (#1B1C1F).
- `AspectRatioTextView.setActiveColor` builds its colour list from `activeControlsWidgetColor` (selected; white, set in `photo_source.dart`) and `ucrop_color_widget` (unselected). Dimmed `ucrop_color_widget` to #8E929A and also overrode `ucrop_color_inactive_aspect_ratio`/`ucrop_color_active_aspect_ratio` for the XML selector path. Selected = white label + white dot; unselected = grey.
- Verified: `flutter build apk --debug` succeeds; the packaged drawable is the app override. Visual check is on device (unattended run, user tests at the end).
- Review: subagent review layers skipped (unattended run, no subagent spawning); inline self-review found no issues — change is two Android resource files, no Dart.
