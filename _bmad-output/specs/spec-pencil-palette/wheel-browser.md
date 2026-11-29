# Colour wheel browser (home screen)

## Layout

- Each owned pencil is a dot or segment. Angle = hue. Radius = chroma (*Hue rings*) or lightness (*Value rings*).
- A fixed pointer at 12 o'clock selects the pencil under it. The selection shows large in the centre with code, name, hex and L*.
- A harmony overlay (line, triangle, rectangle) is drawn from the centre and rotates with the selection.
- Neutrals (greys, browns, black, white) sit in a separate inner disc or a strip below.
- The wheel stays square and is sized to the shortest side.

## Groupings (chip row)

- Hue family: yellows, oranges, reds, violets, blues, greens, browns, greys.
- Warm vs cool halves.
- By box: highlight the 12/18/30/40 contents and dim the rest ("what an upgrade gains").
- Pen-number order.
- Owned vs missing (when "show all" is on).

## Interaction and haptics

- Drag to rotate, with friction-simulated momentum, then snap to the nearest pencil.
- A light tick (`HapticFeedback.selectionClick`) as each pencil passes the pointer, throttled to about 1 per 25 ms.
- A stronger tick when the snap settles and when crossing hue families.
- Tap a dot to rotate it to the pointer. Long-press to add it to the current swatch.
- Honour reduced motion. Haptics can be turned off in Settings.
- The screen reader announces the selection. Buttons and keyboard arrows also rotate the wheel.

## Rendering

One `CustomPainter` with cached geometry, rebuilt only when the palette or grouping changes. Rotation is a transform.
