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
