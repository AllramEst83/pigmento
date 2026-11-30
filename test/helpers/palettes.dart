import 'dart:io';

import 'package:pigmento/core/model/active_palette.dart';
import 'package:pigmento/core/model/color_system.dart';
import 'package:pigmento/core/model/color_system_validation.dart';
import 'package:pigmento/core/model/user_collection.dart';

ColorSystem _load(String path) =>
    parseColorSystem(File(path).readAsStringSync(), source: path);

/// The owned pencils of [setId] in [system], via [activePalette].
List<ColorItem> _paletteOf(ColorSystem system, String setId) => activePalette(
  system,
  UserCollection(systemId: system.id, baseSetId: setId),
  const [],
);

final ColorSystem supracolorSystem = _load(
  'assets/systems/cda_supracolor_soft.json',
);
final ColorSystem syntheticSystem = _load(
  'test/fixtures/systems/synthetic_test_system.json',
);

/// Supracolor, box of 80.
List<ColorItem> supracolor80() => _paletteOf(supracolorSystem, 'box-80');

/// The synthetic fixture system, tin of 15 (every item).
List<ColorItem> synthetic15() => _paletteOf(syntheticSystem, 'tin-15');

ColorItem item(String code, String hex) =>
    ColorItem(code: code, name: code, hex: hex);
