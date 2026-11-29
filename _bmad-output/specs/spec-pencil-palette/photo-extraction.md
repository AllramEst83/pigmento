# Photo extraction and matching

## Pipeline

1. **Pick:** camera or gallery, then optional crop.
2. **Normalise:** downscale to about 256 px on the long side, apply EXIF rotation, and optionally white balance by tapping a neutral spot.
3. **Extract:** k-means++ in OKLab on an isolate with a fixed seed. Drop near-duplicate clusters. Report each cluster's share of the image (prominence).
4. **Match:** nearest pencil by CIEDE2000 within the active palette. Keep the top 3 candidates.
5. **Show:** the photo with a marker where each colour sits, plus a swatch strip. Each swatch shows the photo colour on top, the pencil below, the code and name, and the Delta E grade (Great / Close / Far).

## Match grades (CIEDE2000, tunable constants)

| Grade | ΔE00 |
| --- | --- |
| Great | ≤ 5 |
| Close | > 5 and ≤ 10 |
| Far | > 10 |

Calibration basis (80 box, random sRGB → nearest pencil): p25 5.5, p50 8.1, p75 10.9, p90 14.0.

## Controls

- Colour count: slider from 3 to 12.
- Sort: prominence, lightness, hue, or pen number.
- Mode: *Dominant* (largest areas) or *Distinct* (spread across hue so small accents survive).
- Mood filters: Original, Pastel, Muted, Vivid, Dark. Each shifts photo colours in OKLCH **before** matching, so the result is still real pencils.
- Value check: greyscale toggle on the photo and swatches, showing L* per pencil.
- Tap-to-pick: tapping the photo adds that exact spot as a colour.
- Lock: locked swatches survive re-extraction.

## Edge cases

- Two photo colours match the same pencil: show the pencil once with both photo colours, and offer the next-best pencil as an alternative.
- Large images on low-end phones: always process on the isolate and show a progress shimmer.
