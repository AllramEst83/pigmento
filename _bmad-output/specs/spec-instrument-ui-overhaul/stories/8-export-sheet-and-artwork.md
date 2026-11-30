---
title: 'Export sheet and artwork'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: '06c3e0a'
context:
  - '{project-root}/docs/design/design-system/components/ExportArtwork/README.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Exported cards print labels on the colours, flipping them light or dark. The pen numbers are proportional digits, and the footer carries no brand (SPEC CAP-10, decision Q7).

**Approach:** Card and strip chips become a colour block with the labels under it on paper (pen number in mono SemiBold, name in Noto Sans, hex/RGB/L* in mono `on-paper-variant`). A cell grows when many labels are on. The footer gets a hairline, the wheel mark, "Pigmento", and the system line right-aligned. The PDF embeds Noto Sans Mono for code, hex and L*, and its footer gains the wordmark. The sheet itself is restyled through the theme only.

## Boundaries & Constraints

**Always:** Exports use only the paper roles, so they are identical in every theme. Formats, options, the preview and PNG metadata stripping are unchanged.

**Never:** Put text on a colour block.

</frozen-after-approval>

## Code Map

- `lib/features/export/swatch_card_painter.dart` -- `chipLabelsHeight`, `chipCellHeight`, `_paintChip`, `_paintFooter`; the light/dark flip (`darkLabelsOn`) is removed.
- `lib/features/export/swatch_pdf.dart` -- `SwatchPdfFonts.mono` (optional, falls back to regular), footer row with `pdfWordmark`.

## Tasks & Acceptance

**Execution:**
- [x] Painter, PDF, tests (cell heights, paper inks, render size); goldens regenerated.

**Acceptance Criteria:**
- Given an export with every label on, when it renders, then no text sits on a colour block, and the cell is tall enough that no label is dropped.

## Implementation Notes

- With the default labels (pen number only), the cell height stays 200, so existing layouts do not move.
- Review: inline self-review only (unattended run). Full suite: 778 passed.

## Spec Change Log

## Review Triage Log

## Verification

**Commands:**
- `flutter analyze` -- no issues
- `flutter test` -- 778 passed
