import 'package:material_ui/material_ui.dart';

/// App-wide Material 3 themes, built from a single muted graphite seed.
///
/// The seed is a low-chroma slate grey and the scheme uses the neutral
/// variant, so the chrome stays grey and never tints the pencil colours
/// shown on top of it.
abstract final class AppTheme {
  static const Color seed = Color(0xFF5F6670);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData _build(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.neutral,
    );
    return ThemeData(useMaterial3: true, colorScheme: colorScheme);
  }
}
