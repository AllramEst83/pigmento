# Pencil Palette, app spec

Nov 28, 2026 · @Kay Wiberg

## Overview

Pencil Palette is a Flutter app for phone and tablet that turns photos into colour swatches made only from the pencils you actually own. It starts with Caran d'Ache Supracolor Soft, but the colour data is pluggable so other ranges (Luminance, Polychromos, Prismacolor, paints, markers) can be added later as data, not code.

**Goals**

- Pick your colour system and the box you own (for Supracolor: 12, 18, 30, 40, 80 or 120).
- Extract a palette from a photo and map every colour to the nearest owned pencil.
- Build harmonies (complementary, analogous, triadic and so on) from any pencil, still limited to owned pencils.
- Browse the whole set on a rotating colour wheel with haptic ticks.
- Export swatches as an image or file with pencil numbers, names and hex values.

**Non-goals for v1**

- A drawing canvas. The app is a planning tool beside the paper, not a painting app.
- Cloud accounts or sync. Everything is stored on the device.
- Exact physical colour reproduction. Screen colours are approximations, and the app says so.

**Primary user:** an illustrator working with coloured pencils who wants a reference photo turned into a concrete "use these pencils" list.

## Colour system model

Every colour source is a **colour system** loaded from a bundled JSON file, so adding a new pencil range is a data task. Supracolor Soft ships first with all 120 colours, and box membership is already extracted from the official chart (12, 18, 30, 40, 80 and 120 boxes, counts verified).

| Entity | Key fields | Notes |
| --- | --- | --- |
| ColorSystem | id, brand, name, medium, version, attribution | e.g. `cda-supracolor-soft`, medium = watercolour pencil |
| ColorItem | code, name, hex, lab (cached), lightfastness?, tags | `code` is the pen number shown everywhere, e.g. 010 |
| ColorSet | id, label, size, codes\[\] | the boxes, e.g. "Box of 80" |
| UserCollection | systemId, baseSetId, added\[\], removed\[\] | your actual pencils: a box plus loose singles minus lost ones |
| ColorOverride | systemId, code, hex, source | your own swatch-scanned values replace the chart values |

Example entry from the extracted data:

```json
{"code": "010", "name": "Yellow", "hex": "#FBC81E", "boxes": [120, 80, 40, 30, 18]}
```

**Rules**

- All matching works on the *active palette* = the chosen set, plus added singles, minus removed pencils.
- Onboarding asks for system and box once. Settings can change it later, and a "show all 120" toggle lets you see what you are missing.
- Hex values are approximations sampled from the printed chart. The app shows a one-line note and offers a calibration flow (see Suggested tools).
- The source chart is from 2008. Check it against current Caran d'Ache boxes before release, since sets have changed over time.

## Photo extraction and matching

A photo becomes 3 to 12 photo colours, and each one is shown next to the nearest pencil you own, with a match score so poor matches are visible.

1. **Pick:** camera or gallery (`image_picker`), then optional crop to the area you care about.
2. **Normalise:** downscale to about 256 px on the long side, apply EXIF rotation, and optionally white balance by tapping something neutral in the photo.
3. **Extract:** k-means++ in OKLab on an isolate, with a fixed seed so the same photo gives the same palette. Discard near-duplicate clusters and report each cluster's share of the image (prominence).
4. **Match:** nearest pencil by CIEDE2000 within the active palette. Keep the top 3 candidates so the user can swap.
5. **Show:** the photo with markers where each colour sits, plus a strip of swatches: photo colour on top, pencil below, pencil code and name, and Delta E as Great, Close or Far.

**Controls** (inspired by your Palette & MoodBoard screen, adapted to pencils)

- Number of colours: 3 to 12 slider.
- Sort by: prominence, lightness, hue, or pen number.
- Mode: *Dominant* (largest areas) or *Distinct* (spread across hue, so small accents survive).
- Mood filters: Original, Pastel, Muted, Vivid, Dark. Each shifts the photo colours in OKLCH before matching, so the result is still real pencils.
- Value check: greyscale toggle on photo and swatches, showing L\* per pencil.
- Tap-to-pick: tap anywhere on the photo to add that exact spot as an extra colour.
- Lock a swatch: locked colours survive re-extraction when you change the count.

**Edge cases**

- Two photo colours matching the same pencil: show it once with both photo colours, and offer the next-best pencil as an alternative.
- Large images on low-end phones: always run on a background isolate and show a progress shimmer.

## Harmonies

Pick any base colour (a pencil, a photo swatch or a tapped point) and the app returns the harmony as owned pencils, never as abstract hex.

| Harmony | Hue offsets from base |
| --- | --- |
| Complementary | 180° |
| Analogous | −30°, +30° (adjustable 15° to 45°) |
| Split complementary | 150°, 210° |
| Triadic | 120°, 240° |
| Tetradic (rectangle) | 60°, 180°, 240° |
| Square | 90°, 180°, 270° |
| Monochromatic | same hue, 3 to 5 lightness steps |

- **Wheel model:** a setting switches between *Perceptual* (OKLCH hue) and *Painter's RYB* (the red, yellow, blue wheel on your physical wheels). RYB gives the complements artists expect, like red to green and yellow to violet.
- **Snapping:** each target hue keeps the base's lightness and chroma, then snaps to the nearest owned pencil. If nothing is within a set distance, the slot is marked "no close pencil" and suggests a two-pencil layer instead (see Suggested tools).
- **Neutrals:** greys, browns and blacks have weak hue. When the base chroma is very low, the app warns that harmonies are unreliable and suggests value-based schemes instead.

## Colour wheel browser

The wheel is the app's home screen: every owned pencil is a dot or segment placed by hue, and the user spins it with a finger like the physical wheels in your photos.

**Layout**

- Angle = hue. Radius = chroma in *Hue rings* mode, or lightness in *Value rings* mode.
- A fixed pointer at the top (12 o'clock) selects whatever sits under it. The selected pencil shows large in the centre with code, name, hex and L\*.
- A harmony overlay (triangle, rectangle, line) is drawn from the centre and rotates with the selection, like the dial on your first wheel.
- Neutrals (greys, browns, black, white) sit in a separate inner disc or a strip below, since they have no reliable hue.

**Groupings** (chip row above the wheel)

- By hue family: yellows, oranges, reds, violets, blues, greens, browns, greys.
- Warm vs cool halves.
- By box: highlight what is in the 12, 18, 30 or 40 box, dim the rest. Useful for "what do I gain by upgrading".
- By pen number order, which follows Caran d'Ache's own colour ordering.
- Owned vs missing (when "show all 120" is on).

**Interaction and haptics**

- Drag to rotate with momentum, using a friction simulation, then snap to the nearest pencil.
- One light haptic tick (`HapticFeedback.selectionClick`) each time a new pencil passes the pointer. Throttle to about 1 tick per 25 ms so fast spins don't buzz continuously.
- A stronger tick when snapping settles, and when crossing between hue families.
- Tap a dot to rotate it to the pointer. Long-press to add it to the current swatch.
- Respect the system setting for reduced motion and allow haptics off in Settings.
- Accessibility: the selected pencil is announced by screen readers, and rotation can also be done with buttons or a keyboard on tablets.

**Rendering:** one `CustomPainter` with cached geometry, rebuilt only when the palette or grouping changes. Rotation is a transform, so spinning stays at 60 to 120 fps.

## Swatches and export

A swatch is a saved, named palette of pencils that can be exported as an image like your reference card, or as data.

**Swatch content**

- Name, created date, colour system, source photo (optional thumbnail), harmony type if any.
- Ordered list of entries: pen code, name, hex, optional original photo colour, optional note (e.g. "for shadows").
- Swatches can be edited: reorder by drag, swap a pencil from the top 3 candidates, delete, duplicate.

**Export formats**

| Format | Contents | Use |
| --- | --- | --- |
| PNG card | photo on top, colour strip below with pen number, name, hex and L\* | sharing, pinning beside the drawing |
| PNG strip | colour strip only, horizontal or vertical | quick reference |
| PDF | A4 or A5 sheet: photo, swatches, a shopping list of missing pencils | printing |
| CSV | code, name, hex, L\*, photo hex, Delta E | spreadsheets |
| JSON | full swatch, importable back into the app | backup, sharing with another user |
| .ase / .gpl | Adobe Swatch Exchange and GIMP palette | Procreate, Photoshop, Krita |

**Card design rules**

- Labels toggle like your reference screen: pen number (default on), name, HEX, RGB, L\*.
- Text colour flips between dark and light based on swatch lightness, so labels stay readable.
- Hex is the chart approximation, so the card footer shows "Caran d'Ache Supracolor Soft, colours approximate".
- Share through the system share sheet (`share_plus`) and save to the gallery.

## Suggested tools

These fit the app's scope and solve real problems pencil artists hit. Priority is a suggestion for when each could land.

| Tool | What it does | Priority |
| --- | --- | --- |
| Swatch calibration | Photograph your own hand-made swatch sheet next to a printed grey card. The app reads each square and saves real values as overrides, dry and wet (watercolour) separately. | v1.1 |
| Layering mixer | When no single pencil matches, suggest two-pencil layers (e.g. 140 over 240) using a simple subtractive mix model, labelled as estimates. | v1.1 |
| Value study | Posterise the photo into 3 to 5 value bands and map each band to a grey or a pencil, for planning lights and darks. | v1 |
| Pencil finder | Point the camera at an object live and see the nearest owned pencil, with a crosshair. | v1.1 |
| Shopping list | Pencils that would improve matches but are not owned, sold as open stock. One tap to add to "owned" after buying. | v1 |
| Usage tracker | Mark pencils as running low; a list shows which to restock. | Later |
| Reference overlay | Show the photo with a grid and the matched pencil per grid cell, for drawing from reference. Pairs with your Drawing Aid TV app. | Later |
| Colour blindness preview | Show the swatch as seen with protanopia, deuteranopia and tritanopia. | Later |
| Compare systems | Once a second system exists, translate a swatch from Supracolor to another range. | Later |

## Phone and tablet layout

One codebase, three window classes using Material 3 breakpoints, decided by width rather than device type so split-screen and foldables work too.

| Window class | Width | Navigation | Layout |
| --- | --- | --- | --- |
| Compact (phone) | under 600 dp | bottom navigation bar | one pane; settings in a bottom sheet like your reference screen |
| Medium (small tablet, foldable, phone landscape) | 600 to 839 dp | navigation rail | two panes: photo or wheel left, swatch list right |
| Expanded (tablet) | 840 dp and up | navigation rail, extended | three panes: controls panel, photo or wheel, swatch strip |

**Main screens**

1. **Onboarding:** pick colour system, pick box, optional calibration prompt.
2. **Wheel:** spin and browse, harmony overlay, grouping chips.
3. **Extract:** photo, controls, matched swatch strip.
4. **Swatches:** library grid of saved palettes, search and filter.
5. **Swatch detail:** edit, reorder, export.
6. **My pencils:** the collection, with owned, missing and override states per pencil.
7. **Settings:** system and box, wheel model (OKLCH or RYB), haptics, labels, theme.

**Rules**

- Both orientations on all sizes. The wheel stays square and is sized to the shortest side.
- Controls panel is a bottom sheet on phones and a permanent side panel on tablets, from the same widget.
- Dark theme first, since it keeps colours easier to judge, with a light theme available.
- Touch targets at least 48 dp. Tablets also support a stylus and a keyboard (arrows rotate the wheel).

## Architecture

Four layers with dependencies pointing down only, so the colour engine can be unit tested without Flutter and reused for a second colour system unchanged.

&#91;embedded content: app layers · 4 layers, dependencies point down\]

The Core layer is the heart: if it is correct and tested, the screens are just views on top of it.

**Packages**

| Need | Package |
| --- | --- |
| State | `flutter_riverpod` |
| Navigation | `go_router` (shell route with bar or rail) |
| Local storage | `drift` (SQLite) for swatches and collection |
| Immutable models | `freezed`, `json_serializable` |
| Photo input | `image_picker`, `image_cropper`, `image` (decode and resize) |
| Live camera (later) | `camera` |
| Export | `pdf`, `printing`, `share_plus`, `path_provider` |
| Haptics | built-in `HapticFeedback` |
| Colour maths | own code in `core/color/` (OKLab, OKLCH, CIEDE2000, RYB mapping), no dependency |

**Folder structure** (feature-first)

```
lib/
  core/
    color/        oklab.dart, ciede2000.dart, ryb.dart
    extraction/   kmeans.dart, extractor.dart (isolate)
    matching/     matcher.dart
    harmony/      harmony_engine.dart
  data/
    systems/      color_system_repository.dart
    db/           app_database.dart (drift)
    export/       png_card.dart, pdf_sheet.dart, csv.dart, ase.dart
  features/
    onboarding/ wheel/ extract/ swatches/ pencils/ settings/
  ui/
    adaptive_scaffold.dart, breakpoints.dart, theme.dart
assets/
  systems/cda_supracolor_soft.json
test/
  core/           golden tests for wheel, unit tests for colour maths
```

**Testing:** unit tests for colour maths against published CIEDE2000 test pairs, deterministic extraction tests on fixture photos, and golden tests for the wheel and the export card on phone and tablet sizes.

## Milestones

Build the colour engine first, since every screen depends on it, then the wheel, then photos. Each milestone ends with something usable on your phone.

1. **M0, Foundation:** project setup, adaptive scaffold with bar or rail, theme, Supracolor JSON loaded, onboarding for system and box. *Done when:* the app shows your 80 pencils as a grid on phone and tablet.
2. **M1, Colour engine:** OKLab and CIEDE2000, matcher, harmony engine with OKLCH and RYB modes, all unit tested. *Done when:* tests pass and a debug screen matches any hex to a pencil.
3. **M2, Wheel:** rotating wheel with momentum, snap, haptic ticks, groupings and harmony overlay. *Done when:* spinning feels smooth on a mid-range phone and every tick lands on a pencil.
4. **M3, Photo extraction:** picker, crop, extraction on an isolate, matched strip, controls sheet. *Done when:* the stroller photo gives a sensible 5 to 8 pencil palette in under 1 second.
5. **M4, Swatches and export:** save, edit, library, PNG card, CSV and JSON. *Done when:* a card like your reference image exports with pen numbers.
6. **M5, Polish and v1.1 tools:** value study, shopping list, PDF, .ase, then calibration and layering mixer.

## Open questions

- [ ] App name: Pencil Palette is a working title.
- [ ] Default wheel model: perceptual (OKLCH) or painter's RYB?
- [ ] Should a swatch remember which box it was made with, or always re-match to the current collection?
- [ ] Is the 2008 chart still accurate for current Supracolor boxes? Check against your 80 box.
- [ ] Second colour system to add first, to prove the model is truly system-agnostic.
- [ ] Platforms: Android only at first, or iOS too? Android TV handoff to Drawing Aid later?
