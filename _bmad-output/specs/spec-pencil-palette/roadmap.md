# Roadmap

## Milestones

Build the engine first, then the wheel, then photos. Each milestone ends with something usable on the phone.

| # | Scope | Done when | CAPs |
| --- | --- | --- | --- |
| M0 | Setup, adaptive scaffold, theme, Supracolor JSON loaded, onboarding | the 80 pencils show as a grid on phone and tablet | 1, 2, 11 |
| M1 | OKLab, CIEDE2000, matcher, harmony engine (OKLCH + RYB), unit tested | tests pass; a debug screen matches any hex to a pencil | 4, 5 |
| M2 | Wheel: momentum, snap, haptics, groupings, harmony overlay | spinning is smooth on a mid-range phone; every tick lands on a pencil | 6 |
| M3 | Picker, crop, isolate extraction, matched strip, controls sheet | the stroller photo gives a sensible 5–8 pencil palette in < 1 s | 3, 4 |
| M4 | Save, edit, library, PNG card, CSV, JSON | a card like the reference image exports with pen numbers | 7, 8 |
| M5 | Value study, shopping list, PDF, .ase/.gpl; then v1.1 calibration and layering mixer | — | 8, 9, 10 |

## Suggested tools beyond v1 (not in contract)

| Tool | What it does | Priority |
| --- | --- | --- |
| Swatch calibration | Photograph a hand-made swatch sheet next to a grey card. Each square's value is saved as an override, dry and wet separately. | v1.1 |
| Layering mixer | Suggest two-pencil layers (e.g. 140 over 240) using a simple subtractive model, labelled as estimates. | v1.1 |
| Pencil finder | Live camera with a crosshair showing the nearest owned pencil. | v1.1 |
| Usage tracker | Mark pencils as running low and get a restock list. | Later |
| Reference overlay | Grid over the photo with the matched pencil per cell. Pairs with the Drawing Aid TV app. | Later |
| Colour-blindness preview | Show the swatch under protanopia, deuteranopia and tritanopia. | Later |
| Compare systems | Translate a swatch to another range. | Later |
