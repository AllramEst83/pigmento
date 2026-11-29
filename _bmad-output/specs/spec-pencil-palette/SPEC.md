---
id: SPEC-pencil-palette
companions:
  - color-system-model.md
  - photo-extraction.md
  - harmonies.md
  - wheel-browser.md
  - swatches-export.md
  - adaptive-layout.md
  - stack.md
  - architecture-diagrams.md
  - roadmap.md
sources:
  - ../../../docs/Pencil Palette, app spec.md
---

> **Canonical contract.** This SPEC and the files in `companions:` are the complete, preservation-validated contract for what to build, test, and validate. Source documents listed in frontmatter are for traceability — consult them only if you need narrative rationale or prose color this contract intentionally omits.

# Pencil Palette

## Why

Vision plus pain. An illustrator working with coloured pencils wants a reference photo turned into a concrete "use these pencils" list, limited to the pencils they actually own. Generic palette tools return abstract hex values that no pencil box can reproduce. Pencil Palette is a Flutter phone and tablet planning tool that sits beside the paper. It launches with Caran d'Ache Supracolor Soft (120 colours, boxes of 12/18/30/40/80/120), and other ranges are added later as data.

## Capabilities

- **CAP-1**
  - **intent:** User picks a colour system and the box they own once at onboarding, and can change both later in Settings.
  - **success:** A fresh install that picks Supracolor and the 80 box shows exactly those 80 pencils as a grid on phone and tablet. Changing the box in Settings updates every view.
- **CAP-2**
  - **intent:** User maintains their real collection (box plus loose singles minus lost pencils) and can see what they are missing.
  - **success:** Adding or removing a pencil changes the active palette that every match, harmony and wheel view uses. "Show all 120" shows owned, missing and override states per pencil. Rules in `color-system-model.md`.
- **CAP-3**
  - **intent:** User turns a camera or gallery photo into 3 to 12 photo colours with prominence, tuned by the controls in `photo-extraction.md`.
  - **success:** The same photo and settings always give the same palette. Locked swatches survive a count change. Tap-to-pick adds that exact spot.
- **CAP-4**
  - **intent:** Each photo colour is shown beside its nearest owned pencil, with a visible match quality and alternatives.
  - **success:** Matches use CIEDE2000 within the active palette. The top 3 candidates can be swapped in. The grade (Great/Close/Far) is shown. Duplicate-pencil cases follow `photo-extraction.md`.
- **CAP-5**
  - **intent:** From any base (pencil, photo swatch, tapped point), user gets the 7 harmonies in `harmonies.md` as owned pencils.
  - **success:** Every harmony slot is an owned pencil or is marked "no close pencil". The OKLCH/RYB setting changes the complements (RYB red maps to green). A low-chroma base shows a warning.
- **CAP-6**
  - **intent:** User browses owned pencils on a spinnable colour wheel, which is the home screen, with groupings, a harmony overlay and haptic feedback.
  - **success:** Behaviour matches `wheel-browser.md`. Every snap lands on a pencil, ticks are throttled, it stays smooth on a mid-range phone, and it is fully usable with a screen reader and a keyboard.
- **CAP-7**
  - **intent:** User saves, names, edits and organises palettes as swatches in a searchable library.
  - **success:** A swatch keeps the content listed in `swatches-export.md` across app restarts. Reorder, swap from top 3, duplicate and delete all work.
- **CAP-8**
  - **intent:** User exports a swatch for sharing, printing or use in other tools.
  - **success:** All formats in `swatches-export.md` are produced. The PNG card matches the reference-card layout with pen numbers and the "approximate" footer. A JSON export re-imports to an identical swatch.
- **CAP-9**
  - **intent:** User makes a value study: the photo posterised into 3 to 5 value bands, each mapped to a grey or owned pencil.
  - **success:** The chosen band count yields that many bands, and each band shows its mapped owned pencil.
- **CAP-10**
  - **intent:** User sees a shopping list of unowned open-stock pencils that would improve current matches, and marks one owned after buying.
  - **success:** The list shows only unowned pencils that beat the current match. One tap moves a pencil into the collection and re-runs matching.
- **CAP-11**
  - **intent:** The app adapts to phone, foldable and tablet windows in both orientations.
  - **success:** Window classes, navigation and pane counts follow `adaptive-layout.md` at 599/600/839/840 dp widths, including split-screen.

## Constraints

- Colour systems are bundled data (JSON). Adding a pencil range requires zero code change.
- The colour engine (`core/`) is pure Dart with no Flutter imports and no third-party colour package, so it can be unit tested in isolation.
- Everything is stored on the device. No accounts, network sync or backend.
- User-facing results are always owned pencils, never bare hex targets.
- Extraction runs on a background isolate with a fixed seed. The fixture photo must extract in under 1 s on a phone.
- The wheel renders at 60 to 120 fps by rotating via a transform over cached geometry. Haptic ticks are throttled to about 1 per 25 ms. Reduced motion and haptics-off are honoured.
- Hex values are approximations sampled from the printed chart. The app shows a one-line note, and exports carry an "approximate" footer.
- Touch targets are at least 48 dp. The screen reader announces the selected pencil. Tablets support stylus and keyboard, with arrow keys rotating the wheel.
- Dark theme first, with a light theme available.

## Non-goals

- A drawing canvas or painting features.
- Cloud accounts, sync or any server component.
- Exact physical colour reproduction.
- v1.1+ tools (swatch calibration, layering mixer, live pencil finder) and Later tools (usage tracker, reference overlay, colour-blindness preview, compare systems). They are listed in `roadmap.md` but not part of this contract.
- A second colour system in v1. The model must support one, but only Supracolor ships.

## Success signal

- On the user's phone and tablet, with the 80 box selected, the stroller fixture photo produces a sensible 5 to 8 owned-pencil palette in under 1 s. That palette saves as a swatch and exports as a PNG card with pen numbers, names and hex values. Colour-maths unit tests pass against the published CIEDE2000 test pairs.

## Assumptions

- Node is used only for tooling (for example, data conversion scripts). The app has no Node backend.
- `docs/supracolor.json` is the authoritative extraction of `docs/CdA-Supracolour_list.pdf`. The PDF was not readable in this run. JSON box counts were verified (12/18/30/40/80/120).
- PDF and .ase/.gpl export are v1 scope and land in M5 polish.
- The four architecture layers are ui → features → data → core, inferred from the folder structure because the source's layer diagram was not extractable.

## Open Questions

- App name? "Pencil Palette" is a working title.
- Default wheel model: perceptual (OKLCH) or painter's RYB?
- Does a swatch remember the box it was made with, or always re-match to the current collection?
- Is the 2008 chart accurate for current Supracolor boxes? Check against the user's 80 box.
- Which second colour system comes first, to prove the model is system-agnostic?
- Platforms: Android only, or iOS too? Android TV handoff to Drawing Aid later?
- Where is the stroller fixture photo used by the success signal? It is not in `docs/`.
- What are the Delta E thresholds for Great/Close/Far, and the harmony "no close pencil" distance?
- Source photos: stored in app-private storage only? Strip EXIF/location from exports?
