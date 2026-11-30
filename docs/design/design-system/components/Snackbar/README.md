# Snackbar

A short floating message at the bottom that confirms an action and offers Undo for anything reversible.

## Anatomy
- Text `body-medium` in `inverse-on-surface` on `inverse-surface`, `radius-md`, `elevation-1`.
- One action max, `label-large` in `inverse-primary` with the `undo` icon.

## Sizes
Floating, 16 dp from the edges and 8 dp above the nav bar or bottom sheet peek; max width 560 on medium and expanded (left-aligned in the content pane).

## States
- Shown 4 s (8 s when it has Undo; indefinite while TalkBack is on, until dismissed).
- Messages in the app today: "Deleted “Harbour at dusk”" · Undo, "Re-matched to your pencils" · Undo, "Removed 070" · Undo, "Marked 015 Olive yellow owned" · Undo, "Saved “Harbour at dusk”" · View, "Added 070 Scarlet to picks" (announcement), "Saved to gallery", "Allow photo access to save to the gallery", "Could not save: …" (errors). Keep the wording; this component only restyles them.

## Dark and light
Inverse surfaces flip per theme; all pairs ≥ 4.5:1.

## Flutter
`ScaffoldMessenger.showSnackBar` with `snackBarTheme` (`behavior floating`, `backgroundColor inverseSurface`, `contentTextStyle bodyMedium.copyWith(color: inverseOnSurface)`, `actionTextColor inversePrimary`, `shape RoundedRectangleBorder(radiusMd)`). Undo restores from an in-memory snapshot held by the feature controller.

## Use it when
- After delete, re-match, add to swatch, mark owned, export done.

## Don't use it when
- Errors that block work (use an EmptyState error or a banner).
- More than one action.

## On a new screen
Every destructive single-item action gets a snackbar with Undo instead of a confirmation dialog.
