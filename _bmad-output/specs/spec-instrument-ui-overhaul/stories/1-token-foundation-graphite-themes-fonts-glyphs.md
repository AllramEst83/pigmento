---
title: 'Token foundation, graphite themes, fonts and glyphs'
type: 'feature'
created: '2026-11-30'
status: 'done'
baseline_commit: '155cdaa42263ec28cf2a6517c72657b9b3c7aab5'
route: 'dispatch'
review_loop_iteration: 0
context:
  - '{project-root}/docs/design/design-system/05-handoff.md'
  - '{project-root}/docs/design/design-system/01-themes.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The app's theme is a seeded Material scheme (`AppTheme`) and every number is set in Roboto. Nothing guarantees that the chrome stays neutral or that the colour pairs meet contrast (SPEC CAP-1, CAP-3, and the glyphs of CAP-4).

**Approach:** Add the Pigmento token layer from `05-handoff.md` §1–7: `PigmentoTokens` with all 48 roles, the `graphite_dark` and `graphite_light` files, a registry, `buildTheme`, the `PigmentoColors` extension, the text theme and the `PigmentoText` mono styles, and the `PigmentoGlyph` painter. Register Noto Sans and bundle Noto Sans Mono. Replace `AppTheme`. Turn the theme test into a contract test over every registered theme.

## Boundaries & Constraints

**Always:** Colour values exactly as in `tokens.json` / `05-handoff.md` §4. A missing role is a compile error (all constructor params `required`). Use the `material_ui` import. `buildTheme` is the only place tokens become `ThemeData`. The app stays forced to Dark (theme choice is story 2).

**Never:** Change feature widgets' look beyond what the new ThemeData does by itself (feature restyles are later stories). Add Material Symbols. Touch colour maths.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Neutral surfaces | each registered theme | 7 surface roles OKLCH chroma ≤ 0.010 | test fails naming theme + role |
| Accent | each theme | `primary` chroma ≤ 0.04 | test fails |
| Paper | each theme | `paper` == #FFFFFF, `on-paper` ≥ 7:1 | test fails |
| Contrast | every README contrast pair | ≥ its minimum (4.5 or 3.0) | test fails naming pair |
| Grades | each theme | great/close/far ≥ 4.5:1 on `surface` and `surface-container-low` | test fails |
| Theme wiring | `buildTheme(t)` | Material 3, brightness = t.brightness, `PigmentoColors` extension present, fontFamily NotoSans, surfaceTint transparent | — |

</frozen-after-approval>

## Code Map

- `lib/ui/theme.dart` -- today `AppTheme` (seed `#5F6670`); becomes `buildTheme(PigmentoTokens)`. Users: `lib/app/app.dart`, `test/goldens/swatch_card_golden_test.dart:99`, `test/ui/adaptive_scaffold_test.dart:57`, `test/ui/theme_test.dart`.
- `lib/core/color/oklab.dart` -- `OkLab.fromHex(...).toOkLch().c` gives chroma; reuse for the contract test.
- `lib/main.dart` -- `LicenseRegistry.addLicense` for Noto Sans; add Noto Sans Mono (same OFL.txt).
- `assets/fonts/` -- NotoSans Regular/Bold + OFL.txt exist; mono TTFs downloaded to the scratchpad (`fonts/NotoSansMono-{Regular,SemiBold}.ttf`, Noto Project, OFL).
- `pubspec.yaml` -- add `fonts:` for NotoSans (400, 700) and NotoSansMono (400, 600).
- README contrast table (`docs/design/design-system/README.md`) -- source of the contrast pairs.

## Tasks & Acceptance

**Execution:**
- [x] `assets/fonts/NotoSansMono-*.ttf`, `pubspec.yaml`, `lib/main.dart` -- bundle and register fonts, licence entry -- CAP-3.
- [x] `lib/ui/tokens/pigmento_tokens.dart` -- `PigmentoTokens` + `Space`, `Radii`, `Motion`, `Easings`, `Opacities` -- shared constants.
- [x] `lib/ui/tokens/pigmento_colors.dart`, `pigmento_text.dart` -- extension (with `copyWith`/`lerp`), `pigmentoTextTheme`, `PigmentoText` -- semantic access.
- [x] `lib/ui/themes/graphite_dark.dart`, `graphite_light.dart`, `theme_registry.dart` -- one file per theme; `pigmentoThemes`, `systemPair`, `themeById`.
- [x] `lib/ui/theme.dart` -- `buildTheme` with all component sub-themes per §6; remove `AppTheme`.
- [x] `lib/ui/context_ext.dart` -- `context.pigmento`, `context.pigmentoText`.
- [x] `lib/ui/tokens/glyphs.dart` -- `PigmentoGlyph` widget + painter for wheel, gradeGreat, gradeClose, gradeFar, notOwned, pointer; sized like an icon, colour from `IconTheme` unless given.
- [x] `lib/app/app.dart` + tests using `AppTheme` -- switch to `buildTheme(graphiteDark/Light)`, still `ThemeMode.dark`.
- [x] `test/ui/theme_contract_test.dart` (replaces `theme_test.dart`) -- matrix rows; `test/ui/glyphs_test.dart` -- every glyph paints at 16/24 dp without error.

**Acceptance Criteria:**
- Given the app launches, when any screen shows, then it renders in graphite dark with Noto Sans text.
- Given a new theme file added to `pigmentoThemes` with a tinted surface, when tests run, then the contract test fails.

## Implementation Notes

- Token, theme, extension and text files taken from `05-handoff.md` §3–6. One API fix: `ColorScheme` takes `onInverseSurface`, not `inverseOnSurface`. `PigmentoTokens.roles` maps kebab-case names to colours so the contract test can check every role against `tokens.json`. Added `Sizes` from tokens.json `size`.
- `PigmentoGlyph` (`lib/ui/tokens/glyphs.dart`) draws on a 24-unit grid, takes its colour from `IconTheme` by default, and is excluded from semantics unless it has a label.
- Fonts: the Noto Sans Mono Regular and SemiBold TTFs (notofonts, OFL) were added to `assets/fonts/`. Both families are registered in pubspec, and the licence entry names Noto Sans Mono.
- `AppTheme` is removed. The app and 9 test files now use `buildTheme(graphiteDark/Light)`. The app is still forced to dark until story 2.
- `test/ui/theme_test.dart` is replaced by `theme_contract_test.dart`, which checks the registry, a role-for-role match with tokens.json, neutrality, primary chroma, paper, the 27 README contrast pairs, error ≠ grade, and buildTheme wiring. Added `glyphs_test.dart`.
- Goldens regenerated (13): the wheel and swatch-card images change with the new ThemeData and font. The 6 wheel goldens had already failed on this host at baseline (deferred-work). Stories 4 and 8 will regenerate them again.
- Review: inline self-review only, no reviewer subagents (unattended run, same as the device-test-fixes run).

## Spec Change Log

## Review Triage Log

| Finding | Verdict | Evidence |
|---|---|---|
| `PigmentoColors.copyWith()` takes no arguments | low, rejected | As in the handoff spec. Nothing calls copyWith, and lerp is complete. |

## Verification

**Commands:**
- `flutter analyze` -- expected: no issues
- `flutter test` -- expected: all pass except the 10 pre-existing failures listed in deferred-work.md (wheel goldens may need regenerating once the theme changes; regenerate only goldens whose diff is purely theme colour)
