import 'color_system.dart';
import 'user_collection.dart';

/// The pencils the user can actually draw with: the chosen set, plus added
/// singles, minus removed pencils, in system order. An override for an item
/// replaces its chart hex (the last matching override wins).
///
/// Codes in [collection] or [overrides] that the system does not contain are
/// ignored, as are overrides for other systems. A code that is both added and
/// removed counts as removed.
///
/// Throws [ArgumentError] if [collection] belongs to a different system.
List<ColorItem> activePalette(
  ColorSystem system,
  UserCollection collection,
  Iterable<ColorOverride> overrides,
) {
  if (collection.systemId != system.id) {
    throw ArgumentError.value(
      collection.systemId,
      'collection.systemId',
      'does not match system ${system.id}',
    );
  }

  final owned = <String>{};
  for (final set in system.sets) {
    if (set.id == collection.baseSetId) {
      owned.addAll(set.codes);
      break;
    }
  }
  owned
    ..addAll(collection.added)
    ..removeAll(collection.removed);

  final hexByCode = <String, String>{
    for (final o in overrides)
      if (o.systemId == system.id) o.code: o.hex,
  };

  return [
    for (final item in system.items)
      if (owned.contains(item.code))
        switch (hexByCode[item.code]) {
          final hex? => item.copyWith(hex: hex),
          null => item,
        },
  ];
}
