# AppBar

The top bar of every screen: title, optional back, and at most three actions, flat on `surface` with no scroll tint.

## Anatomy
- **Root**: title `title-large` + actions (Help always last; the Wheel adds the model badge).
- **Detail**: back + title + optional subtitle (`body-small`, metadata) + actions.
- **Contextual** (multi-select): close/back + "3 selected" + bulk actions on `surface-container-high`.

## Sizes
Height 64 (taller with subtitle at large font scales, never clipped). Medium and expanded: the bar spans the content panes only, not the rail.

## States
- Default, scrolled (a 1 dp `outline-variant` bottom hairline appears; no colour change), contextual.

## Dark and light
Background `surface`; contextual uses `surface-container-high`.

## Flutter
`AppBar` + `appBarTheme` (`backgroundColor surface`, `surfaceTintColor transparent`, `scrolledUnderElevation 0`, `shape` that draws the hairline when scrolled, `titleTextStyle titleLarge`, `centerTitle false`).

## Use it when
- Every routed screen.

## Don't use it when
- Inside sheets or dialogs (they have their own headers).

## On a new screen
Max three actions; overflow the rest into `more_vert`. Help stays on root screens.
