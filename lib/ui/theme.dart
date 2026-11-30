import 'package:material_ui/material_ui.dart';

import 'tokens/pigmento_colors.dart';
import 'tokens/pigmento_text.dart';
import 'tokens/pigmento_tokens.dart';

/// Turns one theme's tokens into [ThemeData]. The only place that does so:
/// widgets read semantic roles from the result, never raw colours.
ThemeData buildTheme(PigmentoTokens t) {
  final scheme = ColorScheme(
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
    onInverseSurface: t.inverseOnSurface,
    inversePrimary: t.inversePrimary,
    surfaceDim: t.surfaceDim,
    surfaceBright: t.surfaceBright,
    scrim: t.scrim,
    shadow: t.shadow,
    surfaceTint: const Color(0x00000000),
  );
  final text = pigmentoTextTheme.apply(
    bodyColor: t.onSurface,
    displayColor: t.onSurface,
  );
  final r6 = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Radii.md),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: t.surface,
    textTheme: text,
    fontFamily: 'NotoSans',
    extensions: [PigmentoColors.from(t)],
    splashFactory: InkRipple.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: t.surface,
      foregroundColor: t.onSurface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 80,
      backgroundColor: t.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      indicatorColor: t.primary,
      indicatorShape: r6,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? t.onPrimary
              : t.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? text.labelMedium!.copyWith(color: t.onSurface)
            : text.bodySmall!.copyWith(color: t.onSurfaceVariant),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: t.surfaceContainerLow,
      indicatorColor: t.primary,
      indicatorShape: r6,
      selectedIconTheme: IconThemeData(color: t.onPrimary),
      unselectedIconTheme: IconThemeData(color: t.onSurfaceVariant),
      labelType: NavigationRailLabelType.all,
    ),
    chipTheme: ChipThemeData(
      shape: r6,
      side: BorderSide(color: t.outline),
      selectedColor: t.primary,
      checkmarkColor: t.onPrimary,
      labelStyle: text.labelMedium,
      secondaryLabelStyle: text.labelMedium!.copyWith(color: t.onPrimary),
      backgroundColor: Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 12),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll(r6),
        side: WidgetStatePropertyAll(BorderSide(color: t.outline)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? t.surfaceContainerHigh
              : Colors.transparent,
        ),
        foregroundColor: WidgetStatePropertyAll(t.onSurface),
        textStyle: WidgetStatePropertyAll(text.labelMedium),
      ),
    ),
    sliderTheme: SliderThemeData(
      trackHeight: 4,
      activeTrackColor: t.primary,
      inactiveTrackColor: t.surfaceContainerHighest,
      thumbColor: t.primary,
      activeTickMarkColor: t.onPrimary,
      inactiveTickMarkColor: t.onSurfaceVariant,
      showValueIndicator: ShowValueIndicator.never,
      overlayColor: t.primary.withValues(alpha: .12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: t.primary,
        foregroundColor: t.onPrimary,
        shape: r6,
        minimumSize: const Size(64, 40),
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: t.onSurface,
        side: BorderSide(color: t.outline),
        shape: r6,
        minimumSize: const Size(64, 40),
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: t.onSurface,
        shape: r6,
        textStyle: text.labelLarge,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: t.onSurface,
        minimumSize: const Size(48, 48),
      ),
    ),
    cardTheme: CardThemeData(
      color: t.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        side: BorderSide(color: t.outlineVariant),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
      ),
      titleTextStyle: text.titleMedium,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: t.outline,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: t.inverseSurface,
      contentTextStyle: text.bodyMedium!.copyWith(color: t.inverseOnSurface),
      actionTextColor: t.inversePrimary,
      shape: r6,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.md)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        borderSide: BorderSide(color: t.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        borderSide: BorderSide(color: t.primary, width: 2),
      ),
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: text.titleSmall,
      subtitleTextStyle: text.bodySmall!.copyWith(color: t.onSurfaceVariant),
      minVerticalPadding: 8,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.onPrimary : t.outline,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.selected) ? t.primary : Colors.transparent,
      ),
      trackOutlineColor: WidgetStatePropertyAll(t.outline),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.primary : t.outline,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: t.outlineVariant,
      thickness: 1,
      space: 1,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: t.inverseSurface,
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
      textStyle: text.bodySmall!.copyWith(color: t.inverseOnSurface),
    ),
    focusColor: t.focusRing.withValues(alpha: .24),
  );
}
