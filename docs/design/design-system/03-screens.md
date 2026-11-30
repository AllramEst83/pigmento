# Screens

Every screen in the inventory, at each window class, with its empty, loading and error states. The mockups are on the **Pigmento design directions** canvas, page **Step 2 · Screens** (compact phone 412 × 915, medium 768 × 1024, expanded 1280 × 800, dark unless marked Light). This section is the written spec, checked against `lib/` on 30 Nov 2026. Where a mockup and this text disagree, this text wins. "Today" describes the code; **[NEW]** marks a change.

## Shell (`ui/adaptive_scaffold.dart`)

| Class | Navigation | Panes | App bar |
| --- | --- | --- | --- |
| Compact < 600 | bottom bar | 1; controls in a bottom sheet | 64 dp, actions: (Shopping list on My pencils) · Help · Settings |
| Medium 600–839 | rail | 2 | as compact |
| Expanded ≥ 840 | extended rail with the "Pigmento" wordmark **[NEW]** | 3 | as compact |

Today there are four destinations (Wheel, Extract, Swatches, My pencils); Settings and the walkthrough are pushed on the root navigator from app-bar icons. The mockups show Settings as a fifth destination (open question 1). Split-screen and orientation follow width only (`breakpoints.dart`).

## Splash (`/`)
Today an empty `Scaffold` while the collection gate decides (`collectionGateRedirect`). Design: the Android 12 system splash with the Step 3 icon on `surface` #111214; if loading passes 400 ms, the icon centred with a 2 dp `primary` progress bar and "Loading your collection…" **[NEW]**. Errors already route to onboarding.

## Onboarding (`/onboarding`, `onboarding_screen.dart`)
Two steps, as in the code: **1 · "Which pencils do you have?"** (system list, Next) and **2 · "Which Supracolor Soft box do you own?"** (box sizes, Finish), with the inert calibration card "Calibration, coming later / Measure your own pencils for truer colours." on step 2. Design: a "1 of 2" step indicator, systems as large radio cards with a colour strip, boxes as a 2-column grid of radio cards with the count in `data-large` and the box's pencils as a strip **[NEW visual]**. Errors: "Could not load the colour systems: …" as an EmptyState error.

## Walkthrough (`/walkthrough`, `walkthrough_screen.dart`)
In scope. Opens after setup ("You are set up. Here is how each screen works…", "Start using Pigmento") and from Help or Settings. Design: Settings/forms template; sections as expandable ListRows with a destination icon; the close button top-left.

## Wheel (home, `/wheel`, `wheel_screen.dart`)
- **Compact**: app bar (title, Model badge **[NEW]**, Help, Settings) · grouping ChipRow (Hue family, Warm/cool, By box, Pen order, Owned/missing; By box adds a second chip row of boxes) · wheel · Previous / ring SegmentedButton (Hue rings, Value rings) / Next · Harmony picker · HarmonySlots **[NEW]** · low-chroma warning · Picks tray (chips of picked pencils + "Save as swatch"), or "Save harmony" while a harmony shows.
- Harmony picker: today a ChipRow (None, Complementary, Analogous, Split, Triadic, Tetradic, Square, Mono). Design: a button that opens a sheet with diagrams, the analogous spread and mono-steps sliders **[NEW]**. Either is acceptable; the chip row needs the two sliders added beneath it.
- **Medium / expanded** **[NEW]**: today the wheel screen has one layout for every width. Medium: wheel left, a 320 dp panel right with the harmony list, sliders, slots and Add to picks. Expanded: controls panel · wheel · slots strip.
- **States**: low-chroma base ("This pencil is nearly neutral, so hue harmonies are unreliable. Try a value-based scheme."), no close pencil slot, By box (dimmed), Owned/missing (hollow), empty ("No colourful pencils to show"), load error ("Could not load your pencils: …").

## Extract (`/extract`, `extract_screen.dart`)
- **Empty**: "Match a photo to your pencils" with Camera and Gallery.
- **Permission denied** **[NEW]**: EmptyState error with Open settings + Gallery.
- **Crop**: system cropper (`image_cropper`), themed through its Android UI settings.
- **Working**: the existing shimmer over the photo; the strip shows skeletons.
- **Result, compact**: today photo (expands) · horizontal swatch strip of 136 dp cards · Clear, Save, Controls (tonal). Design: photo · quick chips · a vertical list of MatchRows · Controls as a persistent sheet with a peek header **[NEW]**, so every match shows its name, grade and lock without horizontal scrolling. Keep Clear ("Photo cleared") in the app bar overflow.
- **Controls** (`extract_controls.dart`): Colours 3–12 ("Unlock or remove a colour first" when locks block it), Mode (Dominant, Distinct), Mood (Original, Pastel, Muted, Vivid, Dark), Sort (Prominence, Lightness, Hue, Pen number), Value check, Value study + Bands 3–5, Neutral spot (white balance) with Reset.
- **Strip item** (`swatch_strip.dart`): photo colour(s) over the pencil, L*, grade, lock, split "next best: …" for duplicates, and the top-3 sheet "Choose a pencil" with an "Open on the wheel" Harmony action. MatchRow keeps all of these.
- **Value study** (`value_study_view.dart`): the photo in 3–5 bands, each with its pencil ("same pencil" when two bands share one).
- **Save**: the Save swatch dialog, then "Saved “…”" with View.
- **Medium**: today photo + strip left, controls panel right (320). The mockup shows the match list on the right and controls behind a button; prefer the code's arrangement and put MatchRows under the photo.
- **Expanded**: controls (320) · photo · strip (152) with Save, as in the code; restyled.

## Swatches (`/swatches`, `swatches_screen.dart`)
Search ("Search name, code or pencil", Clear search) · filter chips All, Photo, Harmony, Picks · SwatchCard grid. Empty: "No swatches yet / Save the colours of a photo from Extract, or a harmony or your picks from the Wheel." with Extract and Wheel. No results: "No swatches match". Error: "Could not load your swatches: …". Medium/expanded: list + detail panes **[NEW]**.

## Swatch detail (`/swatches/:id`, `swatch_detail_screen.dart`)
Existing: rename, export, duplicate, delete ("Deleted “…”" + Undo), harmony label or thumbnail, "Re-match to my pencils" ("Re-matched to your pencils" + Undo), "Made with <system>", entries with not-owned flag, note, menu (Swap pencil, Add/Edit note, Move up, Move down, Delete → "Removed 070" + Undo), drag to reorder, the swap list "Swap 070 for" with ΔE. Design: the paper-mat hero strip **[NEW]**, the not-owned banner holding the Re-match button **[NEW placement]**, inline swap row **[NEW]** (today a sheet), Export as the filled action.

## Export sheet (`export_sheet.dart`)
See the ExportSheet component: Card, Strip, CSV, JSON, PDF, ASE, GPL; labels Number, Name, HEX, RGB, L*; A4/A5; Horizontal/Vertical; preview; Save to gallery and Share. Restyle only.

## My pencils (`/pencils`, `pencils_screen.dart`)
"80 of 120 owned" + Show all switch · the approximate note · PencilTile grid · tap opens the pencil sheet (code, name, hex or "measured override; chart …", "I own this" switch). App bar: Shopping list. Single and Lost tile states and edit mode are **[NEW]**.

## Shopping list (`/pencils/shopping`, `shopping_screen.dart`)
Existing and close to the design: "Pencils you do not own that match your colours at least ΔE … better", rows "Improves 2 colours · ΔE 7.6 → 5.6", Mark owned ("Marked … owned" + Undo). Empty: "Your pencils already match best" or "No colours to compare yet". Restyle only.

## Settings (`/settings`, `settings_screen.dart`)
Existing: Colour system, Box, Wheel model (Painter's RYB, Perceptual OKLCH), Haptics, Walkthrough, Debug: colour match (removed before release). **[NEW]**: Display › Theme (System, Dark, Light). Export labels and PDF size stay in the export sheet, where the code keeps and remembers them. Medium/expanded: two columns.

## Cross-cutting
Snackbars keep the app's wording (Snackbar component). Errors are text-only today ("Could not …: $error"); the EmptyState error with Retry is **[NEW]**.
