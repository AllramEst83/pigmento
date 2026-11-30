# Notes

Inline notes and banners: the quiet "approximate" line, warnings (low chroma, not owned), information, and errors.

## Anatomy
- **Approximate note**: `≈` in `data-small` + one line `body-small` `on-surface-variant`. No border, no icon box. Text variants: "Hex values are approximate, sampled from the printed chart" (full), "Hex approximate" (tight).
- **Warning banner**: 1 dp `grade-far` border, `warning-container`, triangle or slashed glyph, bold lead + one sentence, optional outlined action.
- **Info banner**: `outline-variant` border, `surface-container-low`, `info` glyph.
- **Error banner**: `error-container`, `on-error-container`, `role=alert`.

## Sizes
Full width of the content column, `radius-md`, padding 10/12. Text wraps; never truncates.

## States
- Approximate: always visible once per screen that shows hex values (Wheel readout area, Extract list footer, Swatch detail footer, My pencils header, export footers). The app already says "Colours are approximate, sampled from the printed chart" on My pencils; use that sentence everywhere. Never dismissible.
- Low-chroma warning: when base chroma < `lowChromaLimit` (0.04, `match_thresholds.dart`); copy as in the app: "This pencil is nearly neutral, so hue harmonies are unreliable. Try a value-based scheme." Not dismissible while the base is selected.
- Not-owned banner: when a saved swatch has entries outside the active palette; disappears after Re-match.
- Info: dismissible with a close icon button when it is educational.

## Dark and light
Warning uses blue/orange family tokens valid in both themes; all text pairs ≥ 4.5:1.

## Flutter
`ApproxNote({bool compact})`, `NoticeBanner({NoticeKind kind, String lead, String body, Widget? action})`. Not `MaterialBanner` (it pushes the app bar area and animates).

## Use it when
- To state a limitation or a risk that affects the result on screen.

## Don't use it when
- For success (snackbar) or for blocking failures (EmptyState error).
- Stacked: at most one banner per screen; the most severe wins.

## On a new screen
Place banners directly under the app bar or above the list they refer to; place the approximate note at the end of the content.
