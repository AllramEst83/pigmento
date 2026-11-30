# Code check (30 Nov 2026)

Every claim in this system was checked against `C:\\Users\\kaywi\\dev\\pigmento\\lib` (about 21,000 lines, 96 Dart files). This page lists what the code already does, where the design follows it, and where the design deliberately differs.

## Already in the code (the design only restyles)

| Area | What exists | Where |
| --- | --- | --- |
| Theme | Graphite seed `#5F6670`, neutral variant, dark forced | `ui/theme.dart`, `app/app.dart` |
| Theme test | Material 3, brightness, primary near-grey | `test/ui/theme_test.dart` |
| Shell | 4 destinations; Settings, Help, Shopping list in the app bar | `ui/adaptive_scaffold.dart` |
| Wheel geometry | Hue order on the RYB or OKLCH wheel, evenly spaced; ring 0.55–1.0 R; radius = chroma / max chroma or OKLCH L; neutrals on a ring at 0.43 R | `core/wheel/wheel_layout.dart` |
| Families | Six chromatic RYB bands from 330°, plus grey and brown | `core/wheel/hue_family.dart` |
| Groupings | Hue family, Warm/cool, By box, Pen order, Owned/missing | `wheel_screen.dart` |
| Harmonies | Seven + None; analogous 15–45 (default 30); mono 3–5 (default 3); no close pencil above ΔE 15; low chroma below 0.04 | `core/harmony/harmony_engine.dart`, `core/matching/match_thresholds.dart` |
| Grades | Great ≤ 5, Close ≤ 10, Far > 10 | `match_thresholds.dart` |
| Spin | Friction drag 0.05, spring hand-off at 60°/s, max 2400°/s, step 300 ms | `wheel_spin.dart` |
| Haptics | slot `selectionClick`, family and settle `lightImpact`, pick `mediumImpact`, 25 ms gap | `wheel_haptics.dart` |
| Picks | Long-press to the Picks tray, Save as swatch; Save harmony | `wheel_screen.dart` |
| Extract | Compact/medium/expanded layouts, controls panel 320, strip cards 136, loupe, white balance spot, value check, value study (3–5 bands), Clear | `features/extract/` |
| Swatches | Search, chips All/Photo/Harmony/Picks, not-owned badge | `swatches_screen.dart`, `swatch_card.dart` |
| Swatch detail | Rename, duplicate, delete + undo, re-match + undo, notes, move up/down, drag reorder, swap from candidates | `swatch_detail_screen.dart` |
| Export | Card, Strip, CSV, JSON, PDF (A4/A5), ASE, GPL; labels Number/Name/HEX/RGB/L*; preview; gallery and share; "colours approximate" footer | `features/export/` |
| My pencils | "x of 120 owned", Show all, override badge, pencil sheet with "I own this" | `features/pencils/` |
| Shopping list | Improvements with ΔE before → after, Mark owned + undo | `features/shopping/` |
| Settings | Colour system, Box, Wheel model, Haptics, Walkthrough, Debug | `settings_screen.dart` |
| Onboarding | Two steps and an inert calibration card | `onboarding_screen.dart` |

## Corrected in this system after the check

- The wheel spaces pencils evenly in hue order. The first draft placed them at their exact hue angle; mockups, the ColourWheel component and the docs now follow the code.
- Neutral rule, `lowChromaLimit` 0.04, haptic calls, spin constants, panel widths (320, 152), onboarding steps (two), the Picks name, every chip label and empty-state sentence now match the code.
- Noto Sans is not yet the UI font (only the PDF embeds it): registering it is listed as a change.
- Icons are Material Icons today; Material Symbols is an optional upgrade.
- Export options, labels and page size stay in the export sheet, as in the code (the first draft put labels in Settings).

## Deliberate differences

See *Open questions* 1–9 and the [NEW] list. Each one names the file it touches in *Implementation handoff*.
