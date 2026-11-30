# Dialog

A modal for naming things and for confirmations that cannot simply be undone; everything else uses undo snackbars instead.

## Anatomy
- Title `title-medium`, body `body-medium` in `on-surface-variant`, actions right-aligned (text + filled).
- Save swatch: strip preview of the pencils, a `Name` text field (pre-filled: harmony type + base pen, or "Photo, 30 Nov"), helper line.
- `surface-container-high`, `radius-lg`, `elevation-2`, scrim `scrim` at `opacity-scrim`.

## Sizes
Width 280–400 dp (`min(400, width - 48)`). On compact with the keyboard up, the dialog moves above it.

## States
- Default, field focused (2 dp `primary` border), field error ("Name can't be empty" in `error`, with an icon), saving (filled button shows progress).
- Delete is **not** a dialog in Swatch detail: it deletes immediately with an Undo snackbar. Use the confirmation dialog only for bulk deletes in the library and for "Remove 12 pencils from your collection".

## Dark and light
Same structure; `surface-container-high` per theme.

## Flutter
Existing: `save_swatch_dialog.dart` (Save swatch: Name field, Cancel / Save, then the "Saved “…”" snackbar with View) and the rename dialog in `swatch_detail_screen.dart`. `AlertDialog` + `dialogTheme` (`backgroundColor surfaceContainerHigh`, `surfaceTintColor transparent`, `shape RoundedRectangleBorder(radiusLg)`, `titleTextStyle titleMedium`). `TextField` with `inputDecorationTheme` (`OutlineInputBorder(radiusMd)`, `outline` enabled, `primary` 2 dp focused). Save = `features/swatches/save_swatch_dialog.dart`.

## Use it when
- Naming a swatch, renaming, bulk destructive actions.

## Don't use it when
- Single deletes (undo snackbar), information (Notes), choices with more than 3 options (sheet).

## On a new screen
Keep one field per dialog. The filled action names the verb ("Save", "Delete"), never "OK".
