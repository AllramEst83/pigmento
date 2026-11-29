import '../model/color_system.dart';
import 'cielab.dart';
import 'oklab.dart';

final Expando<Lab> _labCache = Expando<Lab>('ColorItem.lab');
final Expando<OkLab> _okLabCache = Expando<OkLab>('ColorItem.okLab');

/// Colour-space views of a [ColorItem]'s chart hex, computed once per
/// instance and cached without touching the freezed model.
extension ColorItemColor on ColorItem {
  Lab get lab => _labCache[this] ??= Lab.fromHex(hex);

  OkLab get okLab => _okLabCache[this] ??= OkLab.fromHex(hex);
}
