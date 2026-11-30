# Implementation handoff

Everything another agent needs to build this system in Flutter without asking. Code blocks are a starting point written against `package:material_ui/material_ui.dart` (as in the repo), not compiled here: treat them as the specification and let the analyser have the last word.

## 1. File layout

```
lib/ui/
  tokens/
    pigmento_tokens.dart      PigmentoTokens (all colour roles) + Space, Radii, Motion, Easings, Opacities
    pigmento_colors.dart      ThemeExtension<PigmentoColors> (extension roles)
    pigmento_text.dart        ThemeExtension<PigmentoText> (mono data styles) + TextTheme
    glyphs.dart               PigmentoGlyph CustomPainter (wheel, grade-great/close/far, not-owned, pointer)
  themes/
    graphite_dark.dart        const PigmentoTokens graphiteDark
    graphite_light.dart       const PigmentoTokens graphiteLight
    theme_registry.dart       pigmentoThemes, systemPair, themeSelectionProvider (Riverpod)
  theme.dart                  buildTheme(PigmentoTokens) -> ThemeData (all sub-themes)  [replaces AppTheme]
  context_ext.dart            extension on BuildContext: pigmento, pigmentoText, windowClass
  components/
    pencil_swatch.dart  pencil_tile.dart  grade_badge.dart  match_row.dart
    harmony_slot.dart  approx_note.dart  notice_banner.dart  empty_state.dart
    skeleton_list.dart  controls_panel.dart  theme_selector.dart  swatch_strip_bar.dart
  adaptive_scaffold.dart      (existing; nav restyled, 5th destination decision)
  breakpoints.dart            (unchanged)
assets/fonts/
  NotoSans-Regular.ttf  NotoSans-Bold.ttf  (existing)
  NotoSansMono-Regular.ttf  NotoSansMono-SemiBold.ttf  [NEW, OFL]
test/ui/
  theme_contract_test.dart    [NEW] neutrality, contrast, completeness for every registered theme
```

Feature widgets (`PencilWheel`, `PhotoCanvas`, `SwatchCard`, export painters) stay in their feature folders and import from `ui/components` and `ui/tokens`.

## 2. Token table

48 colour roles. `colorScheme.x` = `Theme.of(context).colorScheme.x`; `pigmento.x` = `context.pigmento.x` (`Theme.of(context).extension<PigmentoColors>()!`).

| Token (JSON) | Dart | Dark | Light | Group |
| --- | --- | --- | --- | --- |
| `surface` | `colorScheme.surface` | `#111214` | `#F4F5F6` | ColorScheme |
| `surface-dim` | `colorScheme.surfaceDim` | `#0C0D0E` | `#E3E5E8` | ColorScheme |
| `surface-bright` | `colorScheme.surfaceBright` | `#2E3034` | `#FFFFFF` | ColorScheme |
| `surface-container-lowest` | `colorScheme.surfaceContainerLowest` | `#0C0D0E` | `#FFFFFF` | ColorScheme |
| `surface-container-low` | `colorScheme.surfaceContainerLow` | `#17181A` | `#FAFAFB` | ColorScheme |
| `surface-container` | `colorScheme.surfaceContainer` | `#1E2023` | `#EEF0F2` | ColorScheme |
| `surface-container-high` | `colorScheme.surfaceContainerHigh` | `#272A2E` | `#E6E8EB` | ColorScheme |
| `surface-container-highest` | `colorScheme.surfaceContainerHighest` | `#313439` | `#DEE1E4` | ColorScheme |
| `on-surface` | `colorScheme.onSurface` | `#E8E9EB` | `#16181B` | ColorScheme |
| `on-surface-variant` | `colorScheme.onSurfaceVariant` | `#A9ADB4` | `#4F545B` | ColorScheme |
| `outline` | `colorScheme.outline` | `#757A82` | `#787D85` | ColorScheme |
| `outline-variant` | `colorScheme.outlineVariant` | `#34373C` | `#CDD1D6` | ColorScheme |
| `primary` | `colorScheme.primary` | `#E4E8EE` | `#1C2026` | ColorScheme |
| `on-primary` | `colorScheme.onPrimary` | `#111214` | `#FFFFFF` | ColorScheme |
| `primary-container` | `colorScheme.primaryContainer` | `#3A4048` | `#DCE1E8` | ColorScheme |
| `on-primary-container` | `colorScheme.onPrimaryContainer` | `#EEF1F5` | `#16191E` | ColorScheme |
| `secondary` | `colorScheme.secondary` | `#BFC4CB` | `#4A5058` | ColorScheme |
| `on-secondary` | `colorScheme.onSecondary` | `#1A1D21` | `#FFFFFF` | ColorScheme |
| `secondary-container` | `colorScheme.secondaryContainer` | `#2C3035` | `#E2E5EA` | ColorScheme |
| `on-secondary-container` | `colorScheme.onSecondaryContainer` | `#DDE1E7` | `#1A1D21` | ColorScheme |
| `tertiary` | `colorScheme.tertiary` | `#C9CDD3` | `#3F444B` | ColorScheme |
| `on-tertiary` | `colorScheme.onTertiary` | `#1A1D21` | `#FFFFFF` | ColorScheme |
| `error` | `colorScheme.error` | `#FFB4AB` | `#BA1A1A` | ColorScheme |
| `on-error` | `colorScheme.onError` | `#690005` | `#FFFFFF` | ColorScheme |
| `error-container` | `colorScheme.errorContainer` | `#93000A` | `#FFDAD6` | ColorScheme |
| `on-error-container` | `colorScheme.onErrorContainer` | `#FFDAD6` | `#410002` | ColorScheme |
| `inverse-surface` | `colorScheme.inverseSurface` | `#E8E9EB` | `#2B2D31` | ColorScheme |
| `inverse-on-surface` | `colorScheme.inverseOnSurface` | `#2B2D31` | `#F0F1F3` | ColorScheme |
| `inverse-primary` | `colorScheme.inversePrimary` | `#3A4048` | `#E4E8EE` | ColorScheme |
| `scrim` | `colorScheme.scrim` | `#000000` | `#000000` | ColorScheme |
| `shadow` | `colorScheme.shadow` | `#000000` | `#000000` | ColorScheme |
| `swatch-well` | `pigmento.swatchWell` | `#FFFFFF2E` | `#0000002E` | PigmentoColors |
| `swatch-divider` | `pigmento.swatchDivider` | `#FFFFFF66` | `#00000052` | PigmentoColors |
| `paper` | `pigmento.paper` | `#FFFFFF` | `#FFFFFF` | PigmentoColors |
| `on-paper` | `pigmento.onPaper` | `#16181B` | `#16181B` | PigmentoColors |
| `on-paper-variant` | `pigmento.onPaperVariant` | `#50555C` | `#50555C` | PigmentoColors |
| `grade-great` | `pigmento.gradeGreat` | `#8CC7E8` | `#1D5E85` | PigmentoColors |
| `grade-close` | `pigmento.gradeClose` | `#C3C7CD` | `#4F545B` | PigmentoColors |
| `grade-far` | `pigmento.gradeFar` | `#F2A65A` | `#9C4F0C` | PigmentoColors |
| `warning-container` | `pigmento.warningContainer` | `#2A2118` | `#FBEFE2` | PigmentoColors |
| `on-warning-container` | `pigmento.onWarningContainer` | `#F6D9BC` | `#4A2604` | PigmentoColors |
| `wheel-grid` | `pigmento.wheelGrid` | `#25272B` | `#E1E4E7` | PigmentoColors |
| `wheel-tick` | `pigmento.wheelTick` | `#A9ADB4` | `#4F545B` | PigmentoColors |
| `wheel-pointer` | `pigmento.wheelPointer` | `#E8E9EB` | `#16181B` | PigmentoColors |
| `overlay-stroke` | `pigmento.overlayStroke` | `#E4E8EE` | `#1C2026` | PigmentoColors |
| `overlay-fill` | `pigmento.overlayFill` | `#E4E8EE0F` | `#1C20260F` | PigmentoColors |
| `focus-ring` | `pigmento.focusRing` | `#8CC7E8` | `#1D5E85` | PigmentoColors |
| `shimmer-highlight` | `pigmento.shimmerHighlight` | `#3A3D42` | `#F4F5F6` | PigmentoColors |

Spacing, radius, durations, easing, opacity and sizes are theme-independent constants (section 3).

## 3. Dart: tokens

```dart
// lib/ui/tokens/pigmento_tokens.dart
import 'package:material_ui/material_ui.dart';

class PigmentoTokens {
  const PigmentoTokens({
    required this.id,
    required this.label,
    required this.brightness,
    required this.surface,
    required this.surfaceDim,
    required this.surfaceBright,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.tertiary,
    required this.onTertiary,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.inverseSurface,
    required this.inverseOnSurface,
    required this.inversePrimary,
    required this.scrim,
    required this.shadow,
    required this.swatchWell,
    required this.swatchDivider,
    required this.paper,
    required this.onPaper,
    required this.onPaperVariant,
    required this.gradeGreat,
    required this.gradeClose,
    required this.gradeFar,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.wheelGrid,
    required this.wheelTick,
    required this.wheelPointer,
    required this.overlayStroke,
    required this.overlayFill,
    required this.focusRing,
    required this.shimmerHighlight,
  });

  final String id;
  final String label;
  final Brightness brightness;
  final Color surface;
  final Color surfaceDim;
  final Color surfaceBright;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color tertiary;
  final Color onTertiary;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color inverseSurface;
  final Color inverseOnSurface;
  final Color inversePrimary;
  final Color scrim;
  final Color shadow;
  final Color swatchWell;
  final Color swatchDivider;
  final Color paper;
  final Color onPaper;
  final Color onPaperVariant;
  final Color gradeGreat;
  final Color gradeClose;
  final Color gradeFar;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color wheelGrid;
  final Color wheelTick;
  final Color wheelPointer;
  final Color overlayStroke;
  final Color overlayFill;
  final Color focusRing;
  final Color shimmerHighlight;
}

abstract final class Space {
  static const double s0 = 0;
  static const double s05 = 2;
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s10 = 40;
  static const double s12 = 48;
  static const double s16 = 64;
}

abstract final class Radii {
  static const double none = 0;
  static const double xs = 2;
  static const double sm = 4;
  static const double md = 6;
  static const double lg = 12;
  static const double full = 999;
}

abstract final class Motion {  // not Durations: Flutter already has a Durations class
  static const instant = Duration(milliseconds: 0);
  static const short = Duration(milliseconds: 100);
  static const medium = Duration(milliseconds: 200);
  static const long = Duration(milliseconds: 300);
  static const snap = Duration(milliseconds: 180);
  static const shimmer = Duration(milliseconds: 1200);
}

abstract final class Easings {
  static const standard = Cubic(0.2, 0, 0, 1);
  static const decelerate = Cubic(0, 0, 0, 1);
  static const accelerate = Cubic(0.3, 0, 1, 1);
  static const snap = Cubic(0.25, 1, 0.5, 1);
}

abstract final class Opacities {
  static const double disabled = 0.38;
  static const double missing = 0.22;
  static const double notOwned = 0.55;
  static const double scrim = 0.32;
  static const double overlayFill = 0.06;
}
```

## 4. Dart: the two themes (generated from tokens.json)

```dart
// lib/ui/themes/graphite_dark.dart: one theme = one file.
import 'package:material_ui/material_ui.dart';
import '../tokens/pigmento_tokens.dart';

const PigmentoTokens graphiteDark = PigmentoTokens(
  id: 'graphite_dark',
  label: 'Dark',
  brightness: Brightness.dark,
  surface: Color(0xFF111214),
  surfaceDim: Color(0xFF0C0D0E),
  surfaceBright: Color(0xFF2E3034),
  surfaceContainerLowest: Color(0xFF0C0D0E),
  surfaceContainerLow: Color(0xFF17181A),
  surfaceContainer: Color(0xFF1E2023),
  surfaceContainerHigh: Color(0xFF272A2E),
  surfaceContainerHighest: Color(0xFF313439),
  onSurface: Color(0xFFE8E9EB),
  onSurfaceVariant: Color(0xFFA9ADB4),
  outline: Color(0xFF757A82),
  outlineVariant: Color(0xFF34373C),
  primary: Color(0xFFE4E8EE),
  onPrimary: Color(0xFF111214),
  primaryContainer: Color(0xFF3A4048),
  onPrimaryContainer: Color(0xFFEEF1F5),
  secondary: Color(0xFFBFC4CB),
  onSecondary: Color(0xFF1A1D21),
  secondaryContainer: Color(0xFF2C3035),
  onSecondaryContainer: Color(0xFFDDE1E7),
  tertiary: Color(0xFFC9CDD3),
  onTertiary: Color(0xFF1A1D21),
  error: Color(0xFFFFB4AB),
  onError: Color(0xFF690005),
  errorContainer: Color(0xFF93000A),
  onErrorContainer: Color(0xFFFFDAD6),
  inverseSurface: Color(0xFFE8E9EB),
  inverseOnSurface: Color(0xFF2B2D31),
  inversePrimary: Color(0xFF3A4048),
  scrim: Color(0xFF000000),
  shadow: Color(0xFF000000),
  swatchWell: Color(0x2EFFFFFF),
  swatchDivider: Color(0x66FFFFFF),
  paper: Color(0xFFFFFFFF),
  onPaper: Color(0xFF16181B),
  onPaperVariant: Color(0xFF50555C),
  gradeGreat: Color(0xFF8CC7E8),
  gradeClose: Color(0xFFC3C7CD),
  gradeFar: Color(0xFFF2A65A),
  warningContainer: Color(0xFF2A2118),
  onWarningContainer: Color(0xFFF6D9BC),
  wheelGrid: Color(0xFF25272B),
  wheelTick: Color(0xFFA9ADB4),
  wheelPointer: Color(0xFFE8E9EB),
  overlayStroke: Color(0xFFE4E8EE),
  overlayFill: Color(0x0FE4E8EE),
  focusRing: Color(0xFF8CC7E8),
  shimmerHighlight: Color(0xFF3A3D42),
);
```

```dart
// lib/ui/themes/graphite_light.dart: one theme = one file.
import 'package:material_ui/material_ui.dart';
import '../tokens/pigmento_tokens.dart';

const PigmentoTokens graphiteLight = PigmentoTokens(
  id: 'graphite_light',
  label: 'Light',
  brightness: Brightness.light,
  surface: Color(0xFFF4F5F6),
  surfaceDim: Color(0xFFE3E5E8),
  surfaceBright: Color(0xFFFFFFFF),
  surfaceContainerLowest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFFAFAFB),
  surfaceContainer: Color(0xFFEEF0F2),
  surfaceContainerHigh: Color(0xFFE6E8EB),
  surfaceContainerHighest: Color(0xFFDEE1E4),
  onSurface: Color(0xFF16181B),
  onSurfaceVariant: Color(0xFF4F545B),
  outline: Color(0xFF787D85),
  outlineVariant: Color(0xFFCDD1D6),
  primary: Color(0xFF1C2026),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFDCE1E8),
  onPrimaryContainer: Color(0xFF16191E),
  secondary: Color(0xFF4A5058),
  onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFE2E5EA),
  onSecondaryContainer: Color(0xFF1A1D21),
  tertiary: Color(0xFF3F444B),
  onTertiary: Color(0xFFFFFFFF),
  error: Color(0xFFBA1A1A),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFFDAD6),
  onErrorContainer: Color(0xFF410002),
  inverseSurface: Color(0xFF2B2D31),
  inverseOnSurface: Color(0xFFF0F1F3),
  inversePrimary: Color(0xFFE4E8EE),
  scrim: Color(0xFF000000),
  shadow: Color(0xFF000000),
  swatchWell: Color(0x2E000000),
  swatchDivider: Color(0x52000000),
  paper: Color(0xFFFFFFFF),
  onPaper: Color(0xFF16181B),
  onPaperVariant: Color(0xFF50555C),
  gradeGreat: Color(0xFF1D5E85),
  gradeClose: Color(0xFF4F545B),
  gradeFar: Color(0xFF9C4F0C),
  warningContainer: Color(0xFFFBEFE2),
  onWarningContainer: Color(0xFF4A2604),
  wheelGrid: Color(0xFFE1E4E7),
  wheelTick: Color(0xFF4F545B),
  wheelPointer: Color(0xFF16181B),
  overlayStroke: Color(0xFF1C2026),
  overlayFill: Color(0x0F1C2026),
  focusRing: Color(0xFF1D5E85),
  shimmerHighlight: Color(0xFFF4F5F6),
);
```

## 5. Dart: extensions and text

```dart
// lib/ui/tokens/pigmento_colors.dart
class PigmentoColors extends ThemeExtension<PigmentoColors> {
  const PigmentoColors({
    required this.swatchWell,
    required this.swatchDivider,
    required this.paper,
    required this.onPaper,
    required this.onPaperVariant,
    required this.gradeGreat,
    required this.gradeClose,
    required this.gradeFar,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.wheelGrid,
    required this.wheelTick,
    required this.wheelPointer,
    required this.overlayStroke,
    required this.overlayFill,
    required this.focusRing,
    required this.shimmerHighlight,
  });

  final Color swatchWell;
  final Color swatchDivider;
  final Color paper;
  final Color onPaper;
  final Color onPaperVariant;
  final Color gradeGreat;
  final Color gradeClose;
  final Color gradeFar;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color wheelGrid;
  final Color wheelTick;
  final Color wheelPointer;
  final Color overlayStroke;
  final Color overlayFill;
  final Color focusRing;
  final Color shimmerHighlight;

  factory PigmentoColors.from(PigmentoTokens t) => PigmentoColors(
        swatchWell: t.swatchWell,
        swatchDivider: t.swatchDivider,
        paper: t.paper,
        onPaper: t.onPaper,
        onPaperVariant: t.onPaperVariant,
        gradeGreat: t.gradeGreat,
        gradeClose: t.gradeClose,
        gradeFar: t.gradeFar,
        warningContainer: t.warningContainer,
        onWarningContainer: t.onWarningContainer,
        wheelGrid: t.wheelGrid,
        wheelTick: t.wheelTick,
        wheelPointer: t.wheelPointer,
        overlayStroke: t.overlayStroke,
        overlayFill: t.overlayFill,
        focusRing: t.focusRing,
        shimmerHighlight: t.shimmerHighlight,
      );

  @override
  PigmentoColors copyWith() => this;

  @override
  PigmentoColors lerp(PigmentoColors? other, double t) {
    if (other == null) return this;
    return PigmentoColors(
      swatchWell: Color.lerp(swatchWell, other.swatchWell, t)!,
      swatchDivider: Color.lerp(swatchDivider, other.swatchDivider, t)!,
      paper: Color.lerp(paper, other.paper, t)!,
      onPaper: Color.lerp(onPaper, other.onPaper, t)!,
      onPaperVariant: Color.lerp(onPaperVariant, other.onPaperVariant, t)!,
      gradeGreat: Color.lerp(gradeGreat, other.gradeGreat, t)!,
      gradeClose: Color.lerp(gradeClose, other.gradeClose, t)!,
      gradeFar: Color.lerp(gradeFar, other.gradeFar, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer: Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
      wheelGrid: Color.lerp(wheelGrid, other.wheelGrid, t)!,
      wheelTick: Color.lerp(wheelTick, other.wheelTick, t)!,
      wheelPointer: Color.lerp(wheelPointer, other.wheelPointer, t)!,
      overlayStroke: Color.lerp(overlayStroke, other.overlayStroke, t)!,
      overlayFill: Color.lerp(overlayFill, other.overlayFill, t)!,
      focusRing: Color.lerp(focusRing, other.focusRing, t)!,
      shimmerHighlight: Color.lerp(shimmerHighlight, other.shimmerHighlight, t)!,
    );
  }
}
```

```dart
// lib/ui/tokens/pigmento_text.dart
const pigmentoTextTheme = TextTheme(
  displaySmall: TextStyle(fontFamily: 'NotoSans', fontSize: 36, height: 1.2222, fontWeight: FontWeight.w700, letterSpacing: -0.36),
  headlineSmall: TextStyle(fontFamily: 'NotoSans', fontSize: 24, height: 1.3333, fontWeight: FontWeight.w700, letterSpacing: -0.24),
  titleLarge: TextStyle(fontFamily: 'NotoSans', fontSize: 20, height: 1.4000, fontWeight: FontWeight.w700, letterSpacing: -0.20),
  titleMedium: TextStyle(fontFamily: 'NotoSans', fontSize: 16, height: 1.5000, fontWeight: FontWeight.w700),
  titleSmall: TextStyle(fontFamily: 'NotoSans', fontSize: 14, height: 1.4286, fontWeight: FontWeight.w700),
  bodyLarge: TextStyle(fontFamily: 'NotoSans', fontSize: 16, height: 1.5000, fontWeight: FontWeight.w400),
  bodyMedium: TextStyle(fontFamily: 'NotoSans', fontSize: 14, height: 1.4286, fontWeight: FontWeight.w400),
  bodySmall: TextStyle(fontFamily: 'NotoSans', fontSize: 12, height: 1.3333, fontWeight: FontWeight.w400),
  labelLarge: TextStyle(fontFamily: 'NotoSans', fontSize: 14, height: 1.4286, fontWeight: FontWeight.w700),
  labelMedium: TextStyle(fontFamily: 'NotoSans', fontSize: 12, height: 1.3333, fontWeight: FontWeight.w700),
  labelSmall: TextStyle(fontFamily: 'NotoSans', fontSize: 11, height: 1.4545, fontWeight: FontWeight.w700, letterSpacing: 0.88),
);

class PigmentoText {  // also wrap as a ThemeExtension if a future theme changes type
  static const dataLarge = TextStyle(fontFamily: 'NotoSansMono', fontSize: 22, height: 1.2727, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]);
  static const dataMedium = TextStyle(fontFamily: 'NotoSansMono', fontSize: 14, height: 1.4286, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]);
  static const dataSmall = TextStyle(fontFamily: 'NotoSansMono', fontSize: 12, height: 1.3333, fontWeight: FontWeight.w400, fontFeatures: [FontFeature.tabularFigures()]);
  static const dataXsmall = TextStyle(fontFamily: 'NotoSansMono', fontSize: 11, height: 1.2727, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]);
}
```

pubspec additions:

```yaml
flutter:
  fonts:
    - family: NotoSans          # existing
      fonts:
        - asset: assets/fonts/NotoSans-Regular.ttf
        - asset: assets/fonts/NotoSans-Bold.ttf
          weight: 700
    - family: NotoSansMono      # [NEW]
      fonts:
        - asset: assets/fonts/NotoSansMono-Regular.ttf
        - asset: assets/fonts/NotoSansMono-SemiBold.ttf
          weight: 600
dependencies:
  material_symbols_icons: ^4.2815.0   # [NEW] offline Material Symbols; pin the version you install
```

## 6. Dart: buildTheme

```dart
// lib/ui/theme.dart
ThemeData buildTheme(PigmentoTokens t) {
  final scheme =     ColorScheme(
      brightness: t.brightness,
      surface: t.surface,
      surfaceContainerLowest: t.surfaceContainerLowest,
      surfaceContainerLow: t.surfaceContainerLow,
      surfaceContainer: t.surfaceContainer,
      surfaceContainerHigh: t.surfaceContainerHigh,
      surfaceContainerHighest: t.surfaceContainerHighest,
      onSurface: t.onSurface,
      onSurfaceVariant: t.onSurfaceVariant,
      outline: t.outline,
      outlineVariant: t.outlineVariant,
      primary: t.primary,
      onPrimary: t.onPrimary,
      primaryContainer: t.primaryContainer,
      onPrimaryContainer: t.onPrimaryContainer,
      secondary: t.secondary,
      onSecondary: t.onSecondary,
      secondaryContainer: t.secondaryContainer,
      onSecondaryContainer: t.onSecondaryContainer,
      tertiary: t.tertiary,
      onTertiary: t.onTertiary,
      error: t.error,
      onError: t.onError,
      errorContainer: t.errorContainer,
      onErrorContainer: t.onErrorContainer,
      inverseSurface: t.inverseSurface,
      inverseOnSurface: t.inverseOnSurface,
      inversePrimary: t.inversePrimary,
      surfaceDim: t.surfaceDim,
      surfaceBright: t.surfaceBright,
      scrim: t.scrim,
      shadow: t.shadow,
      surfaceTint: const Color(0x00000000),
    );
  final text = pigmentoTextTheme.apply(bodyColor: t.onSurface, displayColor: t.onSurface);
  final r6 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: t.surface,
    textTheme: text,
    fontFamily: 'NotoSans',
    extensions: [PigmentoColors.from(t)],
    splashFactory: InkRipple.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: t.surface, foregroundColor: t.onSurface, surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0, centerTitle: false, titleTextStyle: text.titleLarge),
    navigationBarTheme: NavigationBarThemeData(
      height: 80, backgroundColor: t.surfaceContainerLow, surfaceTintColor: Colors.transparent,
      indicatorColor: t.primary, indicatorShape: r6,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
        color: s.contains(WidgetState.selected) ? t.onPrimary : t.onSurfaceVariant)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected)
        ? text.labelMedium!.copyWith(color: t.onSurface) : text.bodySmall!.copyWith(color: t.onSurfaceVariant))),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: t.surfaceContainerLow, indicatorColor: t.primary, indicatorShape: r6,
      selectedIconTheme: IconThemeData(color: t.onPrimary), unselectedIconTheme: IconThemeData(color: t.onSurfaceVariant),
      labelType: NavigationRailLabelType.all),
    chipTheme: ChipThemeData(
      shape: r6, side: BorderSide(color: t.outline), selectedColor: t.primary, checkmarkColor: t.onPrimary,
      labelStyle: text.labelMedium, secondaryLabelStyle: text.labelMedium!.copyWith(color: t.onPrimary),
      backgroundColor: Colors.transparent, padding: const EdgeInsets.symmetric(horizontal: 12)),
    segmentedButtonTheme: SegmentedButtonThemeData(style: ButtonStyle(
      shape: WidgetStatePropertyAll(r6), side: WidgetStatePropertyAll(BorderSide(color: t.outline)),
      backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.surfaceContainerHigh : Colors.transparent),
      foregroundColor: WidgetStatePropertyAll(t.onSurface), textStyle: WidgetStatePropertyAll(text.labelMedium))),
    sliderTheme: SliderThemeData(
      trackHeight: 4, activeTrackColor: t.primary, inactiveTrackColor: t.surfaceContainerHighest,
      thumbColor: t.primary, activeTickMarkColor: t.onPrimary, inactiveTickMarkColor: t.onSurfaceVariant,
      showValueIndicator: ShowValueIndicator.never, overlayColor: t.primary.withValues(alpha: .12)),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      backgroundColor: t.primary, foregroundColor: t.onPrimary, shape: r6, minimumSize: const Size(64, 40), textStyle: text.labelLarge)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
      foregroundColor: t.onSurface, side: BorderSide(color: t.outline), shape: r6, minimumSize: const Size(64, 40), textStyle: text.labelLarge)),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: t.onSurface, shape: r6, textStyle: text.labelLarge)),
    iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: t.onSurface, minimumSize: const Size(48, 48))),
    cardTheme: CardThemeData(color: t.surfaceContainerLow, surfaceTintColor: Colors.transparent, elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md), side: BorderSide(color: t.outlineVariant))),
    dialogTheme: DialogThemeData(backgroundColor: t.surfaceContainerHigh, surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.lg)), titleTextStyle: text.titleMedium),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: t.surfaceContainer, surfaceTintColor: Colors.transparent,
      showDragHandle: true, dragHandleColor: t.outline,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg)))),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: t.inverseSurface,
      contentTextStyle: text.bodyMedium!.copyWith(color: t.inverseOnSurface), actionTextColor: t.inversePrimary, shape: r6),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.md)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.md), borderSide: BorderSide(color: t.outline)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.md), borderSide: BorderSide(color: t.primary, width: 2))),
    listTileTheme: ListTileThemeData(titleTextStyle: text.titleSmall, subtitleTextStyle: text.bodySmall!.copyWith(color: t.onSurfaceVariant), minVerticalPadding: 8),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.onPrimary : t.outline),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.primary : Colors.transparent),
      trackOutlineColor: WidgetStatePropertyAll(t.outline)),
    radioTheme: RadioThemeData(fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.primary : t.outline)),
    dividerTheme: DividerThemeData(color: t.outlineVariant, thickness: 1, space: 1),
    tooltipTheme: TooltipThemeData(decoration: BoxDecoration(color: t.inverseSurface, borderRadius: BorderRadius.circular(Radii.sm)),
      textStyle: text.bodySmall!.copyWith(color: t.inverseOnSurface)),
    focusColor: t.focusRing.withValues(alpha: .24),
  );
}
```

`app.dart`:

```dart
final sel = ref.watch(themeSelectionProvider); // 'system' | theme id, default 'graphite_dark'
return MaterialApp.router(
  theme: buildTheme(sel.lightTokens),      // graphite_light unless a named light theme is chosen
  darkTheme: buildTheme(sel.darkTokens),   // graphite_dark unless a named dark theme is chosen
  themeMode: sel.mode,                     // system | dark | light
  themeAnimationDuration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : Motion.medium,
  ...
);
```

## 7. Contract test (keeps future themes honest)

```dart
// test/ui/theme_contract_test.dart  [NEW]
for (final spec in pigmentoThemes) {
  test('${spec.id} surfaces are neutral', () {
    for (final c in [spec.tokens.surface, spec.tokens.surfaceDim, spec.tokens.surfaceContainerLowest,
        spec.tokens.surfaceContainerLow, spec.tokens.surfaceContainer, spec.tokens.surfaceContainerHigh,
        spec.tokens.surfaceContainerHighest]) {
      expect(oklchChroma(c), lessThanOrEqualTo(0.010)); // core/color/oklab.dart already has the maths
    }
  });
  test('${spec.id} contrast', () { /* every pair in README › Contrast at its minimum */ });
  test('${spec.id} paper is white', () => expect(spec.tokens.paper, const Color(0xFFFFFFFF)));
  test('${spec.id} primary is graphite', () => expect(oklchChroma(spec.tokens.primary), lessThanOrEqualTo(0.04)));
}
```

## 8. Per-screen change list, in implementation order

Each step leaves the app shippable. File paths are from the brief's inventory; check them against the code before starting (the design pass could not read `lib/features/` directly).

1. **Fonts.** Register `NotoSans` (existing TTFs) and add `NotoSansMono` in `pubspec.yaml`; add Noto Sans Mono to the licence registry in `main.dart`. Optional: `material_symbols_icons`. Add `ui/tokens/glyphs.dart` (`PigmentoGlyph`).
2. **Tokens and theme.** Add `ui/tokens/*`, `ui/themes/*`, `buildTheme`; replace `AppTheme` in `ui/theme.dart`; extend `test/ui/theme_test.dart`. Add `themeId` to the settings table (`data/db/app_database.dart` migration, `data/settings/settings_repository.dart` provider); `app/app.dart` reads it.
3. **Shared components** in `ui/components/`: `PencilSwatch`, `GradeBadge`, `ApproxNote`, `NoticeBanner`, `EmptyState`, `SkeletonList`, `ThemeSelector`, `HarmonySlotCard`, `MatchRow`.
4. **Shell** (`ui/adaptive_scaffold.dart`): nav styling, extended rail wordmark, the fifth-destination decision, app bar hairline on scroll.
5. **Settings** (`features/settings/settings_screen.dart`): Theme selector; sections Pencils, Wheel, Display, Help. Lets every later step be checked in both themes.
6. **Wheel** (`features/wheel/`): `wheel_painter.dart` (bars, rings, rim ticks, family spokes, drop `familyTints` / `temperatureTints`, colours via `WheelStyle` from `PigmentoColors`), `wheel_geometry.dart` (neutral ring as static arcs, if approved), `harmony_overlay_painter.dart` (token colours), `wheel_centre.dart` (readout), `wheel_screen.dart` (Model badge, harmony picker, slots, Picks tray restyle, medium/expanded panes), `wheel_haptics.dart` (family tick, if approved). `core/wheel/wheel_layout.dart` and `wheel_spin.dart` stay as they are. Update `test/goldens/wheel_*`.
7. **Extract** (`features/extract/`): `photo_view.dart` markers and banners, `photo_loupe.dart` ring, `swatch_strip.dart` → MatchRow on compact, `extract_controls.dart` sections and peek header, `extract_screen.dart` layouts, `value_study_view.dart` bands, permission-denied state in `photo_source.dart`.
8. **Save dialog** (`features/swatches/save_swatch_dialog.dart`): strip preview above the Name field.
9. **Swatches** (`swatches_screen.dart`, `swatch_card.dart`): card restyle, chips, empty/no-results/error; list-detail on medium/expanded.
10. **Swatch detail** (`swatch_detail_screen.dart`): hero with paper mat, not-owned banner with Re-match, rows (reorder, flags, notes, menu), inline swap row, Export.
11. **Export** (`features/export/export_sheet.dart`, `swatch_card_painter.dart`, `swatch_pdf.dart`): sheet restyle; card and PDF footer with the brand and mono pen numbers (if approved); update `test/goldens/swatch_card_*`.
12. **My pencils** (`features/pencils/pencils_screen.dart`, `pencil_tile.dart`): tile states (Single and Lost if approved), header, pencil sheet restyle.
13. **Shopping list** (`features/shopping/shopping_screen.dart`): restyle rows with dashed missing swatches.
14. **Onboarding** (`features/onboarding/onboarding_screen.dart`): step indicator, radio cards, box strips.
15. **Walkthrough** (`features/walkthrough/walkthrough_screen.dart`): section rows with destination icons.
16. **Splash**: system splash with the Step 3 icon; `_SplashScreen` in `app/router.dart` shows the progress state after 400 ms.
17. **Accessibility pass**: 200 % font scale, TalkBack labels (the code already has strong semantics; keep every label), keyboard on wheel and lists, reduced motion, haptics off.
