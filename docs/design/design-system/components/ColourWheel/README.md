# ColourWheel

The home screen: every owned pencil on a spinnable polar chart, in hue order on the active model and evenly spaced (radius = chroma or lightness), with a fixed pointer at 12 o'clock and a centre readout.

## Anatomy
From the centre out:
1. **Readout disc** (radius 0.36 R, `surface-container-low`, `outline-variant` hairline): swatch 44 dp, pen number `data-large`, name `title-small`, hex and L* `data-small`. Upright; never rotates.
2. **Neutral ring** (0.40–0.47 R): the pencils `hue_family.dart` classifies as grey (OKLCH chroma < 0.04) or brown (RYB hue 15–105°, L < 0.6, chroma < 0.12), as arc segments ordered by lightness, dark at 8 o'clock to light at 4 o'clock, gap at 6 o'clock labelled "N". Tappable like any pencil. Static **[NEW]**: today `WheelGeometry` draws them as a ring of dots inside the rotating layer; they have no hue, so turning them carries no meaning.
3. **Chart band** (0.54–0.90 R; the app's outer ring is 0.55–1.0 R): five rings in `wheel-grid`, ring scale labels at 7 o'clock in `data-xsmall` (`C 0 … max`, chroma relative to the most chromatic pencil, or `L 0 … 1`, OKLCH lightness), one rim tick per pencil slot, and a spoke at every hue-family boundary. The spokes replace the saturated `familyTints` sector fills in `wheel_painter.dart`, which tint the chrome **[NEW]**.
4. **Pencil bars**: one short radial bar per pencil, 0.034 × size long, 0.019 × size wide, round caps, with a 1.2 dp `surface` knock-out. Angles are **evenly spaced in hue order**, exactly as `WheelLayout.build` does (slot i at i × 360 / n), so bars never collide and every snap lands on a pencil; the price is that the angle between two pencils is their rank distance, not their hue difference. Bars replace the app's round dots **[NEW]**.
5. **Harmony overlay** (`harmony_overlay_painter.dart`): line, polygon or rings through the base and the slot pencils, 1.5 dp `overlay-stroke` (replaces the black and white double ring), `overlay-fill`; dashed spokes from the readout edge; slot rings 1.6 dp `on-surface` with pen number labels; a no-close slot keeps the app's dashed ring with a cross on its nearest pencil, in `grade-far`.
6. **Rim ticks** (0.955–0.975 R) in `wheel-tick`, one per slot, so the spacing reads as "one step = one pencil".
7. **Pointer**: filled triangle in `wheel-pointer` at 12 o'clock.

## Sizes
Square, sized to the shortest side of its pane minus margins: 380 dp on a 412 dp phone, 300 dp minimum (below that, the ring labels hide), 640 dp maximum. Hit-testing picks the nearest bar within 24 dp, so every pencil has a 48 dp target even at 120 dense bars.

## States
- **Hue rings** (radius = OKLCH chroma) and **Value rings** (radius = L*): a SegmentedButton under the wheel; switching animates bar radii 200 ms.
- **Model**: Painter's RYB (default) or Perceptual OKLCH, shown in the app bar as `Model RYB` / `Model OKLCH`. Angles are the active model's hue, so complements sit opposite.
- **Grouping** (ChipRow above, labels as in `wheel_screen.dart`): Hue family (default) · Warm/cool (warm half then cool half; one dashed diameter at the split) · By box (a second chip row picks the box; pencils outside it at `opacity-missing`) · Pen order (slots in pen-number order; angle stops meaning hue) · Owned/missing (owned first, then missing as hollow dashed bars at `opacity-missing`).
- **Harmony** (a ChipRow in the app: None · Complementary · Analogous · Split · Triadic · Tetradic · Square · Mono). On compact this system moves it into a sheet with diagrams **[NEW]**; on medium and expanded it stays a list in the side panel.
- **Picks**: long-press a pencil (or the "Add to picks" screen-reader action) adds it to the Picks tray under the wheel; the tray saves as a swatch. While a harmony is shown, the action under the wheel is "Save harmony".
- **Selected**: the bar under the pointer gets the selection ring and its label; the readout updates.
- **Dragging / flinging**: overlay and labels hide while velocity > 0 (only bars rotate), and reappear on settle.
- **Low-chroma base** (chroma < `lowChromaLimit`, 0.04): the readout shows a `grade-far` triangle and the Notes warning appears under the slots.
- **Empty** (no chromatic pencils): readout says "No colourful pencils to show" (the app's `wheelEmptyHint`); the band shows the grid only.
- **Focus**: the whole wheel is one focus stop with a `focus-ring` circle; arrows rotate it.

## Dark and light
Grid, ticks and readout follow tokens; bars are pencil colours in both themes. The knock-out stroke uses `surface`, so it adapts.

## Flutter
Existing files: `core/wheel/wheel_layout.dart` (geometry, unchanged), `features/wheel/wheel_geometry.dart`, `wheel_painter.dart` (restyle: bars, rings, ticks, family spokes; drop `familyTints`; read colours from `PigmentoColors` through `WheelStyle`), `harmony_overlay_painter.dart` (colours from tokens), `wheel_centre.dart` (readout), `wheel_spin.dart` (unchanged physics), `wheel_haptics.dart`, `wheel_screen.dart` (chip rows, Picks tray, panes per window class: today it has one layout for every width). The picture is recorded once per size and replayed; Rotation: `Transform.rotate` on a `RepaintBoundary`; the readout, pointer and labels are a separate upright layer. `GestureDetector` for drag and tap, `Focus` + `Shortcuts` for keys, `Semantics(liveRegion)` announcing "070 Scarlet, hex DB1F26, lightness 47". 60–120 fps: no per-frame layout, no shadows or blur.

## Use it when
- The Wheel destination. A smaller, non-interactive copy (240 dp) may appear in onboarding and the walkthrough.

## Don't use it when
- As a general colour picker for arbitrary hex values (results must be pencils).
- Inside a scroll view on compact (it competes with the scroll gesture); it sits in a fixed area.

## On a new screen
Give it the active palette, model, ring mode, grouping and harmony. Long-press adds to Picks; the screen owns saving.
