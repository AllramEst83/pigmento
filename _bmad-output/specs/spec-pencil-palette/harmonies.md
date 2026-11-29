# Harmonies

The base can be any pencil, photo swatch or tapped point. Output is always owned pencils.

| Harmony | Hue offsets from base |
| --- | --- |
| Complementary | 180° |
| Analogous | −30°, +30° (adjustable 15° to 45°) |
| Split complementary | 150°, 210° |
| Triadic | 120°, 240° |
| Tetradic (rectangle) | 60°, 180°, 240° |
| Square | 90°, 180°, 270° |
| Monochromatic | same hue, 3 to 5 lightness steps |

- **Wheel model** (setting, default *Painter's RYB*): *Perceptual* uses OKLCH hue. *Painter's RYB* uses the red-yellow-blue wheel and gives artist-expected complements (red ↔ green, yellow ↔ violet).
- **Snapping:** each target keeps the base's lightness and chroma, then snaps to the nearest owned pencil. If no pencil is within ΔE00 15, the slot is marked "no close pencil" and suggests a two-pencil layer (that suggestion needs the v1.1 layering mixer; v1 shows only the marker).
- **Neutrals:** when the base chroma is very low, warn that harmonies are unreliable and suggest value-based schemes.
