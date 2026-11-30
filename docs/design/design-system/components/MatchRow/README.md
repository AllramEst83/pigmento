# MatchRow

One extracted photo colour beside its matched owned pencil, with grade, prominence, lock and a route to the top-3 alternatives.

## Anatomy
1. Index (`data-small`), matching the photo marker number.
2. Match pair: photo colour on top, pencil below (36 × 44 dp, `swatch-divider`).
3. Pen number (`data-medium`) + name (`title-small`).
4. GradeBadge (tag) + prominence % (`data-small`).
5. Lock IconButton (48 dp): `lock_open` / `lock`.
6. Tap row → expands top-3 alternatives (see Swatch detail's swap row); long-press → drag to reorder.

## Sizes
Min height 58 dp; grows with font scale. Full width; 16 dp start padding, 4 dp end (IconButton supplies its own).

## States
- **Default**, **pressed** (state layer), **focus** (ring around the row).
- **Locked**: closed padlock in `on-surface`; locked rows survive re-extraction and count changes.
- **Duplicate** (two photo colours → one pencil): two half-width pairs, index "6+7", and a line "Matches 2 photo colours · alt 063 English red". The pencil is listed once.
- **Far**: no extra styling beyond the tag; the alternatives are offered proactively.
- **Expanded**: alternatives row below on `surface-container-low`, current choice outlined in `primary`.
- **Loading**: skeleton row (EmptyState › loading).

## Dark and light
Same structure; only tokens change.

## Flutter
A `Material` + `InkWell` row, not `ListTile` (ListTile's leading slot is too narrow for the pair). Lives in `features/extract/swatch_strip.dart` as `SwatchStripItem`. Semantics: "Colour 2, sky glow, matched to 493 Granite rose, close match, delta E 7.6, 22 percent. Unlocked."

## Use it when
- The Extract result list (compact and medium) and the swatch strip pane (expanded).

## Don't use it when
- For saved swatch entries (use the Swatch detail row: no grade lock, has reorder and note).
- For harmony results (use HarmonySlot).

## On a new screen
Give it a `MatchResult` (photo colour, prominence, top-3 candidates with ΔE, chosen index, locked). Sort is the parent's job.
