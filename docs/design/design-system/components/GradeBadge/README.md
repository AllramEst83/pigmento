# GradeBadge

Shows how well a pencil matches a photo colour with a glyph, a word and the ΔE00 value, so the grade never depends on colour.

## Anatomy
- Glyph (`PigmentoGlyph.gradeGreat | gradeClose | gradeFar`), 14 dp in the tag, 16 dp inline.
- Word: Great / Close / Far (`label-small` in the tag, `label-medium` inline).
- ΔE00 in `data-xsmall`, one decimal.
- Tag variant: 1 dp border in the grade colour, `radius-sm`, height 22 dp, padding 6.

## Sizes
Tag 22 dp tall; inline 20 dp. Neither is a touch target by itself.

## States
| Grade | ΔE00 | Token | Glyph |
| --- | --- | --- | --- |
| Great | ≤ 5 | `grade-great` | circle + check |
| Close | > 5 and ≤ 10 | `grade-close` | circle + double wave |
| Far | > 10 | `grade-far` | triangle + ! |

Thresholds are tunable constants in `core/matching` (photo-extraction.md); the badge reads the grade, never recomputes it.

## Dark and light
Blue / neutral / orange, all ≥ 4.5:1 on `surface`, `surface-container-low` and `warning-container` in both themes.

## Flutter
`GradeBadge({required MatchGrade grade, required double deltaE, GradeBadgeVariant variant = tag})`, a `DecoratedBox` + `Row`. Semantics label: "Close match, delta E 7.6".

## Use it when
- Every photo↔pencil match (MatchRow, swatch strip, CSV/ PDF exports use the same words).
- Harmony slots show ΔE without a grade (they are targets, not matches): use plain `data-xsmall` there.

## Don't use it when
- To mean anything other than match quality (warnings use Notes; not-owned uses the slashed glyph).
- With the word removed to save space: use the inline variant, never glyph-only.

## On a new screen
Use the tag inside rows with other text; use inline in dense tablet strips. Never recolour it.
