# Swatches and export

## Swatch content

- Name, created date, colour system, optional source-photo thumbnail, harmony type if any.
- Ordered entries: pen code, name, hex, optional original photo colour, optional note (e.g. "for shadows").
- Edits: drag to reorder, swap from the top 3 candidates, delete, duplicate.
- A swatch is a snapshot. Collection changes never alter it. Entries whose pencil is no longer owned are flagged. "Re-match to my pencils" re-runs matching from the stored photo colours (or entry hex) and can be undone.

## Export formats

| Format | Contents | Use | Milestone |
| --- | --- | --- | --- |
| PNG card | photo on top, colour strip below with pen number, name, hex, L* | sharing, pinning beside the drawing | M4 |
| PNG strip | colour strip only, horizontal or vertical | quick reference | M4 |
| CSV | code, name, hex, L*, photo hex, Delta E | spreadsheets | M4 |
| JSON | full swatch, importable back | backup, sharing with another user | M4 |
| PDF | A4 or A5 sheet: photo, swatches, shopping list of missing pencils | printing | M5 |
| .ase / .gpl | Adobe Swatch Exchange, GIMP palette | Procreate, Photoshop, Krita | M5 |

## Card rules

- Label toggles: pen number (default on), name, HEX, RGB, L*.
- Text colour flips dark or light based on swatch lightness.
- Footer: "Caran d'Ache Supracolor Soft, colours approximate" (use the system's name for other systems).
- Share via the system share sheet and save to the gallery.
- Every export is free of EXIF data. Source photos stay in app-private storage.
