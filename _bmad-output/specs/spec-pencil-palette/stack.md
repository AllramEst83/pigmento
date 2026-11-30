# Stack and conventions

Flutter (Dart), Android only (phone, tablet, foldable). Application id `se.codedbykay.pigmento`. Node is available for tooling scripts only.

| Need | Package |
| --- | --- |
| State | `flutter_riverpod` |
| Navigation | `go_router` (shell route with bar or rail) |
| Local storage | `drift` (SQLite) for swatches and collection |
| Immutable models | `freezed`, `json_serializable` |
| Photo input | `image_picker`, `image_cropper`, `image` |
| Live camera (v1.1) | `camera` |
| Export | `pdf`, `printing`, `share_plus`, `path_provider` |
| Haptics | built-in `HapticFeedback` |
| Colour maths | own code in `core/color/` (OKLab, OKLCH, CIEDE2000, RYB), no dependency |

## Folder structure (feature-first)

```
lib/
  core/
    color/        oklab.dart, ciede2000.dart, ryb.dart
    extraction/   kmeans.dart, extractor.dart (isolate)
    matching/     matcher.dart
    harmony/      harmony_engine.dart
  data/
    systems/      color_system_repository.dart
    db/           app_database.dart (drift)
    export/       png_card.dart, pdf_sheet.dart, csv.dart, ase.dart
  features/
    onboarding/ wheel/ extract/ swatches/ pencils/ settings/
  ui/
    adaptive_scaffold.dart, breakpoints.dart, theme.dart
assets/
  systems/cda_supracolor_soft.json
test/
  core/
```

## Testing

- Unit tests for the colour maths, checked against the published CIEDE2000 test pairs.
- Deterministic extraction tests on fixture photos committed in `test/fixtures/`.
- Golden tests for the wheel and the export card at phone and tablet sizes.
