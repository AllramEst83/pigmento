# Architecture diagrams

Four layers. Dependencies point down only, so `core` is testable without Flutter and reusable for any colour system. Layer names are inferred from the folder structure (the source diagram was not extractable).

```mermaid
flowchart TD
  UI["ui/ — adaptive scaffold, breakpoints, theme"] --> F["features/ — onboarding, wheel, extract, swatches, pencils, settings"]
  F --> D["data/ — system repository, drift DB, exporters"]
  D --> C["core/ — colour maths, extraction, matching, harmony (pure Dart)"]
  F --> C
```
