- source_spec: `_bmad-output/specs/spec-pencil-palette/stories/1-scaffold-android-app-adaptive-shell-theme.md`
  summary: Set up a release signing config and remove the template TODOs in `android/app/build.gradle.kts` before any release build.
  evidence: release buildType is signed with the debug key (`signingConfigs.getByName("debug")`), template default.
- source_spec: `_bmad-output/specs/spec-pencil-palette/stories/2-color-system-data-model-and-repository.md`
  summary: Test that `ColorSystemRepository` ignores `assets/systems/<sub>/*.json` and that `listSystems()` returns systems in sorted path order, once the system picker (story 3) depends on it.
  evidence: removing the subdirectory clause or the `..sort()` leaves every current test green.
- source_spec: `_bmad-output/specs/spec-pencil-palette/stories/3-onboarding-and-my-pencils-collection.md`
  summary: Test the "Could not save" snackbar paths in onboarding `_finish` and Settings `_save` with a fake collection repository whose `setBase` throws.
  evidence: removing either catch leaves every current test green; the test harness has no failing-repository fake yet.
- source_spec: `_bmad-output/specs/spec-pencil-palette/stories/5-matcher-harmony-engine-debug-screen.md`
  summary: Hide or remove the "Debug: colour match" Settings row (and `/debug/match` route) before release.
  evidence: human decision in story 5: visible in all builds for v1 so it can be tried on a phone, to be removed before release.
- source_spec: `_bmad-output/specs/spec-pencil-palette/stories/6-colour-wheel-rendering.md`
  summary: Test the Settings "Wheel model" save-failure snackbar (and leave the subtitle unchanged), alongside the story 3 "Could not save" paths.
  evidence: No test makes `setWheelModel` throw; removing the try/catch keeps all tests green. Needs a fake SettingsRepository.
- source_spec: `_bmad-output/specs/spec-pencil-palette/stories/7-wheel-interaction-haptics-accessibility-harmony-overlay.md`
  summary: Story 10 adds long-press on a wheel dot to add that pencil to the current swatch (wheel-browser.md).
  evidence: human decision in story 7: swatches do not exist yet, so long-press moves to the swatch story.
- source_spec: `_bmad-output/specs/spec-pencil-palette/stories/8-photo-extraction-engine.md`
  summary: Story 9 should decode picked photos natively at reduced size (e.g. `ui.instantiateImageCodec` with a target size, EXIF-aware) and hand RGBA to the core engine, with an engine entry point that accepts pixels and lets count/mode/mood/tap-to-pick reuse one normalised image instead of re-decoding.
  evidence: medium. The pure-Dart `image` decode of 12 MP phone JPEGs took about 4–5 s each on the dev host, against the CAP-3 aim of under 1 s on a phone; `extract()` only takes bytes, and `sampleAt` needs a `NormalizedImage` the byte entry points never return.
- source_spec: `_bmad-output/specs/spec-pencil-palette/stories/8-photo-extraction-engine.md`
  summary: Convert non-sRGB photos (Display P3 ICC profiles) to sRGB before extraction, or document the sRGB assumption.
  evidence: low, unverified. The three fixture originals are sRGB-tagged; whether user phones produce P3 JPEGs is unknown.

- source_spec: `_bmad-output/specs/spec-pencil-palette/stories/11-export-png-card-png-strip-csv-and-json.md`
  summary: Test PlatformExporter's mapping of gal permission refusals to GalleryPermissionDenied.
  evidence: Every test overrides exporterProvider; a refused permission would show the wrong snackbar unnoticed. Needs gal method-channel mocking or a device check.
- source_spec: `_bmad-output/specs/spec-pencil-palette/stories/11-export-png-card-png-strip-csv-and-json.md`
  summary: Pick one platform (or a tolerant comparator) for all goldens.
  evidence: The new swatch card goldens were recorded on Windows and the wheel goldens on Linux, so a full flutter test run fails one set on any machine.
- source_spec: `_bmad-output/specs/spec-pencil-palette/stories/11-export-png-card-png-strip-csv-and-json.md`
  summary: Guard export of very long strips or cards (scale down or cap size). Unverified, medium if true.
  evidence: renderCardPng clamps each side to 32768 px (crops above ~129 strip entries), and toImage may fail above the GPU max texture size on low-end devices; settle by exporting a 40+ entry vertical strip on a low-end device.
- source_spec: `_bmad-output/specs/spec-pencil-palette/stories/12-value-study.md`
  summary: Test that value study band pencils update live when the owned palette changes.
  evidence: valueStudyProvider watches activePaletteProvider, but every test fixes the palette before pumping, so switching watch to read would pass all tests.
- source_spec: `_bmad-output/specs/spec-pencil-palette/stories/14-export-pdf-ase-and-gpl.md`
  summary: Check that sharing .gpl (text/plain) and .ase (application/octet-stream) on Android keeps the file extension and reaches Krita/GIMP; consider application/x-gimp-palette.
  evidence: maybe-false (unverified, medium if true) — some share targets rename text/plain attachments to .txt or paste them as text; settle by sharing both files to Files, Drive and Krita on a device.
- source_spec: `_bmad-output/specs/spec-pencil-palette/stories/14-export-pdf-ase-and-gpl.md`
  summary: Test that the bundled Noto Sans OFL licence is registered and loads on the licence page.
  evidence: LicenseRegistry.addLicense in lib/main.dart is not reachable from tests; a wrong asset path would only fail at runtime on the licences page.

- source_spec: `_bmad-output/specs/spec-device-test-fixes/stories/2-controls-sheet-dismissal.md`
  summary: Ten tests fail on this machine independent of the device-test-fixes work — wheel goldens (6), fixture-photo Dominant count-6 snapshots (3), supracolor asset equals generator output (1).
  evidence: They fail identically with the story changes stashed (baseline 6930550); likely platform/line-ending or golden-render drift, needs a look and possibly regenerated goldens/snapshots.
