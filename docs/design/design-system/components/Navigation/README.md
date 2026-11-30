# Navigation

The shell navigation, chosen by window width only: bottom bar (compact), rail (medium), extended rail (expanded), with the same five destinations.

## Anatomy
- Destinations (order fixed): Wheel (custom wheel glyph; today `palette`), Extract (`colorize`), Swatches (`grid_view`), My pencils (`edit`), and Settings (`settings`) **[decision needed, see Open questions]**. Today `adaptive_scaffold.dart` has four destinations, with Settings and Help in the app bar and a Shopping list action on My pencils.
- Indicator: 56 × 30 dp, `radius-md`, `primary` with `on-primary` icon (bar and rail); on the extended rail a full-width 48 dp `primary-container` row.
- Labels always visible (`label-medium` selected bold, `body-small` otherwise).
- Bar: 80 dp, `surface-container-low`, 1 dp `outline-variant` top hairline. Rail: 80 dp wide; extended: 220 dp with the "Pigmento" wordmark (`title-medium`) at the top.

## Sizes
Compact < 600: bar. Medium 600–839: rail. Expanded ≥ 840: extended rail. Never by device type or orientation (breakpoints.dart).

## States
- Enabled, selected, hover, focus (ring around the indicator), pressed.
- Re-tapping the current destination returns to its root (existing `goBranch(initialLocation: true)`).
- Badges **[NEW]**: a 6 dp `on-surface` dot on My pencils when the shopping list has new items; on Swatches when a saved swatch has not-owned pencils. Always with semantics text.

## Dark and light
Indicator inverts with `primary`; bar and rail use `surface-container-low`.

## Flutter
`NavigationBar` + `navigationBarTheme` (`indicatorColor primary`, `indicatorShape RoundedRectangleBorder(radiusMd)`, `iconTheme` selected `onPrimary`, `labelBehavior: alwaysShow`, `height 80`, `surfaceTintColor transparent`). `NavigationRail(extended: …)` + `navigationRailTheme`. Lives in `ui/adaptive_scaffold.dart`.

## Use it when
- The five top-level destinations only.

## Don't use it when
- For in-screen modes (use SegmentedButton) or for Help (stays an app-bar icon).

## On a new screen
New top-level areas need a design decision; prefer a section inside an existing destination (see Patterns).
