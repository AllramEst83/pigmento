// Theme tokens for the Pigmento Instrument design system.
// Values come from docs/design/design-system/tokens.json.
import 'package:material_ui/material_ui.dart';

/// One theme: every colour role, its brightness and identity. A missing role
/// is a compile error.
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

  /// Every colour role by its kebab-case token name (as in tokens.json).
  Map<String, Color> get roles => {
    'surface': surface,
    'surface-dim': surfaceDim,
    'surface-bright': surfaceBright,
    'surface-container-lowest': surfaceContainerLowest,
    'surface-container-low': surfaceContainerLow,
    'surface-container': surfaceContainer,
    'surface-container-high': surfaceContainerHigh,
    'surface-container-highest': surfaceContainerHighest,
    'on-surface': onSurface,
    'on-surface-variant': onSurfaceVariant,
    'outline': outline,
    'outline-variant': outlineVariant,
    'primary': primary,
    'on-primary': onPrimary,
    'primary-container': primaryContainer,
    'on-primary-container': onPrimaryContainer,
    'secondary': secondary,
    'on-secondary': onSecondary,
    'secondary-container': secondaryContainer,
    'on-secondary-container': onSecondaryContainer,
    'tertiary': tertiary,
    'on-tertiary': onTertiary,
    'error': error,
    'on-error': onError,
    'error-container': errorContainer,
    'on-error-container': onErrorContainer,
    'inverse-surface': inverseSurface,
    'inverse-on-surface': inverseOnSurface,
    'inverse-primary': inversePrimary,
    'scrim': scrim,
    'shadow': shadow,
    'swatch-well': swatchWell,
    'swatch-divider': swatchDivider,
    'paper': paper,
    'on-paper': onPaper,
    'on-paper-variant': onPaperVariant,
    'grade-great': gradeGreat,
    'grade-close': gradeClose,
    'grade-far': gradeFar,
    'warning-container': warningContainer,
    'on-warning-container': onWarningContainer,
    'wheel-grid': wheelGrid,
    'wheel-tick': wheelTick,
    'wheel-pointer': wheelPointer,
    'overlay-stroke': overlayStroke,
    'overlay-fill': overlayFill,
    'focus-ring': focusRing,
    'shimmer-highlight': shimmerHighlight,
  };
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

abstract final class Motion {
  // not Durations: Flutter already has a Durations class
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

/// Fixed sizes, shared by every theme.
abstract final class Sizes {
  static const double touch = 48;
  static const double icon = 24;
  static const double iconSm = 18;
  static const double swatchXs = 16;
  static const double swatchSm = 24;
  static const double swatchMd = 44;
  static const double swatchLg = 64;
  static const double navBar = 80;
  static const double appBar = 64;
  static const double rail = 80;
  static const double railExtended = 220;
  static const double sidePanel = 320;
  static const double stripPanel = 152;
}
