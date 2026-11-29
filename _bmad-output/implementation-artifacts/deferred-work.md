- source_spec: `_bmad-output/specs/spec-pencil-palette/stories/1-scaffold-android-app-adaptive-shell-theme.md`
  summary: Verify the Android build (`flutter build apk`) on a host with the Android SDK; the template's Kotlin plugin setup (`android.builtInKotlin=false`, no `kotlin-android` applied in app module) is unconfirmed.
  evidence: maybe-false, would be medium. No Java/Android SDK on the dev host (aarch64 Pi); settle by running a debug build in CI or on a workstation.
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
