import 'package:freezed_annotation/freezed_annotation.dart';

part 'color_system.freezed.dart';
part 'color_system.g.dart';

/// A colour system: one manufacturer's range of pencils (or paints), loaded
/// from a bundled JSON asset. Nothing in the app assumes a particular system,
/// code format or set of box sizes.
@freezed
abstract class ColorSystem with _$ColorSystem {
  const factory ColorSystem({
    required String id,
    required String brand,
    required String name,
    required String medium,
    required String version,
    required String attribution,

    /// Every item in the system, in the manufacturer's own order.
    required List<ColorItem> items,

    /// The boxes the system is sold in.
    required List<ColorSet> sets,
  }) = _ColorSystem;

  factory ColorSystem.fromJson(Map<String, dynamic> json) =>
      _$ColorSystemFromJson(json);
}

/// One pencil in a [ColorSystem]. [code] is the pen number shown to the user
/// and is always treated as an opaque string.
@freezed
abstract class ColorItem with _$ColorItem {
  const factory ColorItem({
    required String code,
    required String name,

    /// Chart colour as `#RRGGBB`.
    required String hex,
    String? lightfastness,
    @Default(<String>[]) List<String> tags,
  }) = _ColorItem;

  factory ColorItem.fromJson(Map<String, dynamic> json) =>
      _$ColorItemFromJson(json);
}

/// A box the system is sold in, with its member codes.
@freezed
abstract class ColorSet with _$ColorSet {
  const factory ColorSet({
    required String id,
    required String label,
    required int size,
    required List<String> codes,
  }) = _ColorSet;

  factory ColorSet.fromJson(Map<String, dynamic> json) =>
      _$ColorSetFromJson(json);
}

/// The identifying fields of a [ColorSystem], for pickers and discovery.
@freezed
abstract class ColorSystemSummary with _$ColorSystemSummary {
  const factory ColorSystemSummary({
    required String id,
    required String brand,
    required String name,
  }) = _ColorSystemSummary;

  factory ColorSystemSummary.of(ColorSystem system) =>
      ColorSystemSummary(id: system.id, brand: system.brand, name: system.name);
}
