import 'package:material_ui/material_ui.dart';

import 'tokens/pigmento_colors.dart';

/// Shorthand for the Pigmento theme extension roles.
extension PigmentoContext on BuildContext {
  /// The [PigmentoColors] of the nearest theme. Every theme built by
  /// `buildTheme` carries it.
  PigmentoColors get pigmento => Theme.of(this).extension<PigmentoColors>()!;
}
