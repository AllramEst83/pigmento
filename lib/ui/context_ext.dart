import 'package:material_ui/material_ui.dart';

import 'themes/graphite_dark.dart';
import 'themes/graphite_light.dart';
import 'tokens/pigmento_colors.dart';

/// The [PigmentoColors] of [theme]. Every theme built by `buildTheme`
/// carries them; a bare Material theme (some tests, dialogs built outside
/// the app) falls back to the graphite theme of the same brightness.
PigmentoColors pigmentoColorsOf(ThemeData theme) =>
    theme.extension<PigmentoColors>() ??
    PigmentoColors.from(
      theme.brightness == Brightness.dark ? graphiteDark : graphiteLight,
    );

/// Shorthand for the Pigmento theme extension roles.
extension PigmentoContext on BuildContext {
  PigmentoColors get pigmento => pigmentoColorsOf(Theme.of(this));
}
