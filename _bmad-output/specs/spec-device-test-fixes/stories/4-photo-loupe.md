---
title: 'Magnifier loupe with crosshair for picking on the photo'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'oneshot'
review_loop_iteration: 0
baseline_commit: 'fc6f38a'
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Tap-to-pick is imprecise because the finger covers the colour being aimed at (CAP-5).

**Approach:** Press and hold on the Extract photo shows a magnifier with a centre crosshair that follows the finger and sits clear of it; releasing over the photo picks the colour under the crosshair, and the colour added equals what the magnifier shows. Also in white-balance pick mode. Tap-to-pick is unchanged.

</frozen-after-approval>

## Implementation Notes

- Precision: tap-to-pick averages a 3×3 window of the 256 px `NormalizedImage` (each cell ≈ 4 display px), too coarse to hit what a magnifier shows. Magnifier picks instead sample a 3×3 window (`fineSampleRadius`) of the full-resolution display image (≤ 1024 px), read once per photo via `toByteData(rawStraightRgba)` into new core `RgbaPixels`. White balance applies through new core `whiteBalanceGains` (refactored out of `whiteBalance`, same maths). If the pixels have not loaded by release, it falls back to the normal sampling.
- `ExtractController.colorAt(x, y, {fine})` is the single source for both the ring colour and the added colour; `tapPhoto` takes optional `fine` and uses it.
- `PhotoView` is now stateful: long-press start/move shows `PhotoLoupe` through a root-overlay `OverlayPortal` (above the strip and the nav bar), positioned by `loupeCenterFor` above the finger with a 40 dp gap, below it near the top, clamped to the screen less system insets. Release off the photo cancels. The loupe is disabled exactly where taps are (value study, unless white balance is armed).
- `PhotoLoupe` (`lib/features/extract/photo_loupe.dart`): 128 dp circle, 5× on-screen magnification (at least 4 dp per display pixel), nearest-neighbour; crosshair arms and a box marking the sampled 3×3 pixels drawn dark-then-light so they read on any colour; an 8 dp ring in the colour a release adds (grey under value check; neutral surface colour in white-balance mode). Value check greys the magnified photo too.
- Tests: `test/core/extraction/fine_sample_test.dart` (window, linear averaging, transparency, edges, gains equal `whiteBalance`), `test/features/photo_loupe_test.dart` (placement incl. edges, hold → loupe clear of finger → release adds exactly the ring colour, release off photo cancels, tap unchanged, white-balance mode).
- Review: subagent review layers skipped (unattended run); inline self-review. Not done: haptic tick on hold start (not asked for).
