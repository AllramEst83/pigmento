# ControlsPanel

One widget holding a screen's controls, shown as a draggable bottom sheet on compact and as a permanent 320 dp side panel on medium and expanded.

## Anatomy
- Sections, each an overline (`label-small`) + one control: Slider, SegmentedButton, ChipRow, Switch row.
- Sheet form: `radius-lg` top corners, `surface-container`, drag handle 32 × 4 dp, a **peek** header (56–64 dp) that summarises the current settings in one line ("7 colours · Dominant · Original"), `elevation-1`.
- Side form: `surface-container-low`, 1 dp `outline-variant` edge, sections stacked with `space-4` gaps, scrolls independently.

## Sizes
Sheet: peek 64 dp, half 50 %, full 90 % (snap sizes). Side: 320 dp (`size-side-panel`, the app's `controlsPanelWidth`).

## States
- Peek, half, full (sheet); always open (side).
- Disabled sections dim to 38 % with a one-line reason.
- Changes apply live (no Apply button); re-extraction shows the shimmer in the result list, not in the panel.

## Dark and light
Container steps up one surface level from the page in both themes.

## Flutter
`ControlsPanel(sections: [...])` builds a `Column` of sections. Today: `ExtractControls` is already one widget, opened from a tonal "Controls" button as a modal sheet on compact, and placed in a 320 dp `SizedBox` on medium (right) and expanded (left). This system keeps that and adds the peek header **[NEW]**: compact becomes a persistent `DraggableScrollableSheet`, `snapSizes: [peek, .5, .9]`. The **same instance of state** (Riverpod providers) drives both forms, so resizing a window keeps the settings.

## Use it when
- Extract controls, in the order of `extract_controls.dart`: Colours (3–12), Mode, Mood, Sort, Value check, Value study (+ Bands 3–5), Neutral spot (white balance, with Reset). Wheel controls on medium/expanded **[NEW]** (grouping, rings, model, harmony, analogous spread, mono steps).

## Don't use it when
- For one-off choices (use a menu or dialog).
- For actions such as Save or Export (they live in the app bar or bottom action area).

## On a new screen
Define the sections once; let the scaffold decide the form from `windowClassForWidth`.
