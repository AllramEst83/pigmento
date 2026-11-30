# Colour system model

Every colour source is a **colour system** loaded from a bundled JSON file (`assets/systems/<id>.json`). Supracolor Soft ships first: `docs/supracolor.json` (120 items, extracted from `docs/CdA-Supracolour_list.pdf`, box counts verified).

| Entity | Key fields | Notes |
| --- | --- | --- |
| ColorSystem | id, brand, name, medium, version, attribution | e.g. `cda-supracolor-soft`, medium = watercolour pencil |
| ColorItem | code, name, hex, lab (cached), lightfastness?, tags | `code` is the pen number shown everywhere, e.g. `010` |
| ColorSet | id, label, size, codes[] | the boxes, e.g. "Box of 80" |
| UserCollection | systemId, baseSetId, added[], removed[] | real pencils: a box plus loose singles minus lost ones |
| ColorOverride | systemId, code, hex, source | user-measured values replace chart values (written by v1.1 calibration; model exists in v1) |

Source entry shape (current file; the bundled asset must add system metadata and derive ColorSets from `boxes`):

```json
{"code": "010", "name": "Yellow", "hex": "#FBC81E", "boxes": [120, 80, 40, 30, 18]}
```

## Rules

- **Active palette** = chosen set + added singles − removed pencils. All matching, harmonies and the wheel use it.
- When an override exists, it supersedes the chart hex everywhere.
- Onboarding asks for system and box once. Settings can change them. "Show all 120" reveals missing pencils.
- Pen-number order follows Caran d'Ache's own colour ordering.
- The source chart is from 2008. Current box sizes (12/18/30/40/80/120) were confirmed on carandache.com. Before release, verify per-box membership against the user's 80 box. Fixes are data-only.
- v1 tests include a synthetic fixture system with a different code format and box sizes, to prove nothing assumes Supracolor. Faber-Castell Polychromos is the first real addition after v1.
