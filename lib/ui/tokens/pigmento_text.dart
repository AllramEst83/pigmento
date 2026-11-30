import 'package:material_ui/material_ui.dart';

/// Sans styles mapped onto Material's [TextTheme].
const pigmentoTextTheme = TextTheme(
  displaySmall: TextStyle(
    fontFamily: 'NotoSans',
    fontSize: 36,
    height: 1.2222,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.36,
  ),
  headlineSmall: TextStyle(
    fontFamily: 'NotoSans',
    fontSize: 24,
    height: 1.3333,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.24,
  ),
  titleLarge: TextStyle(
    fontFamily: 'NotoSans',
    fontSize: 20,
    height: 1.4000,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.20,
  ),
  titleMedium: TextStyle(
    fontFamily: 'NotoSans',
    fontSize: 16,
    height: 1.5000,
    fontWeight: FontWeight.w700,
  ),
  titleSmall: TextStyle(
    fontFamily: 'NotoSans',
    fontSize: 14,
    height: 1.4286,
    fontWeight: FontWeight.w700,
  ),
  bodyLarge: TextStyle(
    fontFamily: 'NotoSans',
    fontSize: 16,
    height: 1.5000,
    fontWeight: FontWeight.w400,
  ),
  bodyMedium: TextStyle(
    fontFamily: 'NotoSans',
    fontSize: 14,
    height: 1.4286,
    fontWeight: FontWeight.w400,
  ),
  bodySmall: TextStyle(
    fontFamily: 'NotoSans',
    fontSize: 12,
    height: 1.3333,
    fontWeight: FontWeight.w400,
  ),
  labelLarge: TextStyle(
    fontFamily: 'NotoSans',
    fontSize: 14,
    height: 1.4286,
    fontWeight: FontWeight.w700,
  ),
  labelMedium: TextStyle(
    fontFamily: 'NotoSans',
    fontSize: 12,
    height: 1.3333,
    fontWeight: FontWeight.w700,
  ),
  labelSmall: TextStyle(
    fontFamily: 'NotoSans',
    fontSize: 11,
    height: 1.4545,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.88,
  ),
);

/// Mono data styles (Noto Sans Mono, tabular figures) for every pen number,
/// hex, L*, ΔE, percentage and angle. Shared by every theme; wrap as a
/// ThemeExtension if a future theme changes type.
abstract final class PigmentoText {
  static const dataLarge = TextStyle(
    fontFamily: 'NotoSansMono',
    fontSize: 22,
    height: 1.2727,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const dataMedium = TextStyle(
    fontFamily: 'NotoSansMono',
    fontSize: 14,
    height: 1.4286,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const dataSmall = TextStyle(
    fontFamily: 'NotoSansMono',
    fontSize: 12,
    height: 1.3333,
    fontWeight: FontWeight.w400,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const dataXsmall = TextStyle(
    fontFamily: 'NotoSansMono',
    fontSize: 11,
    height: 1.2727,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
