import 'package:material_ui/material_ui.dart' show Brightness, ThemeMode;

import '../tokens/pigmento_tokens.dart';
import 'graphite_dark.dart';
import 'graphite_light.dart';

/// One registered theme: an id stored in settings, a label for Settings and
/// its tokens.
class PigmentoThemeSpec {
  const PigmentoThemeSpec({
    required this.id,
    required this.label,
    required this.tokens,
  });

  final String id;
  final String label;
  final PigmentoTokens tokens;
}

/// Every theme, listed once. Adding a theme = one token file + one line here.
const List<PigmentoThemeSpec> pigmentoThemes = [
  PigmentoThemeSpec(id: 'graphite_dark', label: 'Dark', tokens: graphiteDark),
  PigmentoThemeSpec(
    id: 'graphite_light',
    label: 'Light',
    tokens: graphiteLight,
  ),
];

/// The pair used by "System" (follows the OS setting).
const systemPair = (dark: 'graphite_dark', light: 'graphite_light');

/// The registered theme with [id], or null when none matches.
PigmentoThemeSpec? themeById(String id) {
  for (final spec in pigmentoThemes) {
    if (spec.id == id) return spec;
  }
  return null;
}

/// The stored id meaning "follow the phone's dark/light setting".
const systemThemeId = 'system';

/// What `MaterialApp` needs for one stored theme choice.
class ThemeSelection {
  const ThemeSelection({
    required this.id,
    required this.mode,
    required this.darkTokens,
    required this.lightTokens,
  });

  /// Resolves a stored id: [systemThemeId], a registered theme id, or
  /// anything else, which falls back to [systemPair]'s dark theme.
  factory ThemeSelection.fromId(String id) {
    final dark = themeById(systemPair.dark)!.tokens;
    final light = themeById(systemPair.light)!.tokens;
    if (id == systemThemeId) {
      return ThemeSelection(
        id: id,
        mode: ThemeMode.system,
        darkTokens: dark,
        lightTokens: light,
      );
    }
    final spec = themeById(id) ?? themeById(systemPair.dark)!;
    final isDark = spec.tokens.brightness == Brightness.dark;
    return ThemeSelection(
      id: spec.id,
      mode: isDark ? ThemeMode.dark : ThemeMode.light,
      darkTokens: isDark ? spec.tokens : dark,
      lightTokens: isDark ? light : spec.tokens,
    );
  }

  /// The resolved id: [systemThemeId] or a registered theme id.
  final String id;
  final ThemeMode mode;
  final PigmentoTokens darkTokens;
  final PigmentoTokens lightTokens;
}
