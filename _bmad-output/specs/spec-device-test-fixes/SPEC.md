---
id: SPEC-device-test-fixes
companions:
  - ../spec-pencil-palette/SPEC.md
sources: []
---

> **Canonical contract.** This SPEC and the files in `companions:` are the complete, preservation-validated contract for what to build, test, and validate. Source documents listed in frontmatter are for traceability — consult them only if you need narrative rationale or prose color this contract intentionally omits.

# Pigmento: on-device testing fixes

## Why

Pain. Testing the finished v1 (`SPEC-pencil-palette`) on a real phone showed five problems. The crop screen hides the selected aspect ratio. Nothing explains what the screens and controls do. The Extract screen cannot be cleared. The Controls sheet is hard to dismiss. Tap-to-pick is too imprecise because the finger covers the colour being picked. Each one slows down the core loop of turning a photo into a list of pencils.

## Capabilities

- **CAP-1**
  - **intent:** The user can read and select aspect ratios on the crop screen, and the screen's colours match the dark crop UI.
  - **success:** On device, the aspect-ratio pane is dark rather than white. Every ratio label is legible both unselected and selected. The selected ratio is visibly highlighted (it does not turn white on white).
- **CAP-2**
  - **intent:** The user can open a walkthrough that explains every screen and every control, grouped by screen.
  - **success:** The walkthrough has one section each for Onboarding, Wheel, Extract (including value study and Controls), Swatches (library, detail and export), My pencils (including the shopping list) and Settings. Every interactive control on those screens is named and explained. A test lists the screens' controls and fails if one has no walkthrough entry. The walkthrough opens automatically once, right after onboarding finishes, and never opens on its own again.
- **CAP-3**
  - **intent:** The user can clear the Extract screen back to its empty state without importing another image.
  - **success:** A visible clear action removes the photo, the extracted colours and the matches, then shows the empty state. Restarting the app afterwards does not bring the cleared extract back. Saved swatches are unchanged.
- **CAP-4**
  - **intent:** The user can dismiss the Extract Controls pane without aiming at its drag handle.
  - **success:** Tapping anywhere above the pane dismisses it. Swiping down on the pane body dismisses it when its content is scrolled to the top. Sliders and scrolling inside the pane keep working and never dismiss it by accident.
- **CAP-5**
  - **intent:** When the user presses and holds on the Extract photo, a magnifier with a centre crosshair appears so they can aim at the exact colour they want.
  - **success:** Holding shows an enlarged loupe that follows the finger and sits clear of it. The crosshair marks the pixel that will be picked. Releasing picks that exact pixel. Its colour equals the loupe's centre pixel.

## Constraints

- Clear affects only the working extract, including the persisted last extract that the app reopens on launch. It never deletes or alters saved swatches.
- The loupe is never hidden under the finger, including near the screen edges. The crosshair stays visible on any photo colour, light or dark.
- Swipe-to-dismiss must not take slider or scroll drags inside the Controls pane.
- Walkthrough content is bundled and offline. It follows the dark-first theme, is fully readable with a screen reader, and has touch targets of at least 48 dp.
- All existing constraints of `SPEC-pencil-palette` still apply (Android only, on-device only, EXIF stripped, accessibility).
- Delivery is one unattended run. Every story is built back-to-back, from the first to the last, with no review checkpoints and no pauses for human input. When a choice is unresolved, the agent follows the matching assumption below and notes it in the story record. The user tests only after all stories are done.

## Non-goals

- An interactive coach-mark tour or overlay. The walkthrough is a readable screen.
- Replacing the crop library or redesigning the crop flow.
- A loupe on the Wheel screen or anywhere outside the Extract photo.

## Success signal

- On the user's Android phone, one Extract session works without friction. The user crops with a visibly selected ratio, holds to aim at a colour with the loupe and picks it, dismisses Controls by tapping above the pane, clears the screen, and finds every control explained in the walkthrough.

## Assumptions

- Press and hold, then drag, aims the pick. Releasing adds that spot, with the same result as tap-to-pick. Tap-to-pick stays as it is. (The source said "lock onto". The current code has no hold gesture.)
- The walkthrough opens from Settings and from a help action on each main screen. The help action opens straight to that screen's section.
- Clear is undone with a snackbar Undo action rather than guarded by a confirm dialog.
- The loupe also appears in white-balance pick mode, with the same gesture, because picking a neutral spot needs the same precision.
