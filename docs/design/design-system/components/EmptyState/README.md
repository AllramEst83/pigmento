# EmptyState

The shared pattern for empty, loading and error content areas: one glyph, one title, one line, one action.

## Anatomy
- Glyph 28 dp in a 56 dp `outline-variant` square (no illustration).
- Title `title-medium`, body `body-medium` `on-surface-variant`, one button.
- Loading: skeleton rows in `surface-container-highest` with a `shimmer-highlight` band passing every 1200 ms; a text label underneath (also the reduced-motion version).
- Error: same layout with an `error` glyph colour and a Retry button.

## Sizes
Centred in its pane, max width 320. Skeletons mirror the real row heights.

## States
| Where | Glyph | Title | Body | Action |
| --- | --- | --- | --- | --- |
| Extract, no photo | camera | Match a photo to your pencils | Take or choose a reference photo. | Camera · Gallery |
| Swatches, none | swatches | No swatches yet | Save the colours of a photo from Extract, or a harmony or your picks from the Wheel. | Extract · Wheel |
| Swatches, no search results | search | No swatches match | (the search term) | Clear search |
| Wheel, nothing chromatic | wheel | No colourful pencils to show | — | — |
| Shopping list, nothing better | cart | Your pencils already match best | — | — |
| Shopping list, nothing to compare | cart | No colours to compare yet | Pick a photo in Extract or save swatches, and the pencils that would match those colours better show up here. | — |
| Camera/gallery denied | camera (error) | Pigmento can't use the camera | Allow camera access in Android settings, or choose from the gallery. | Open settings · Choose from gallery |
| Load failed | info (error) | Could not load your swatches / pencils / the swatch | the error text | Retry **[NEW]** (today errors are text only) |
| Loading | — | (skeleton) | "Extracting colours…" / "Loading your collection…" | — |

## Dark and light
Same tokens both themes; skeleton contrast is deliberately low.

## Flutter
`EmptyState({required IconData icon, required String title, String? body, List<Widget> actions, bool isError})` and `SkeletonList(rowHeight: 58, count: 6)` (shimmer via a single `AnimationController` + `ShaderMask`-free gradient translate; disabled with reduced motion).

## Use it when
- Any content area with nothing to show yet, while loading, or after a failure.

## Don't use it when
- For whole-app splash (use the system splash).
- For partial results (show what exists, plus a Notes line).

## On a new screen
Write the copy as "what to do next". One primary action; a second only when it is a real alternative.
