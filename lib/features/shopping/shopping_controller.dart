import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/model/swatch.dart';
import '../../core/shopping/shopping_list.dart';
import '../../data/swatches/swatch_repository.dart';
import '../extract/extract_controller.dart';
import '../pencils/collection_providers.dart';

/// The colours the shopping list compares against: the current Extract
/// colours (mood-shifted, as Extract matches them), then the original
/// colour of every saved swatch entry of the active system that has one.
/// Deduplicated by hex; empty without a photo or such swatches.
final shoppingTargetsProvider = Provider<List<ShoppingTarget>>((ref) {
  final status = ref.watch(collectionStatusProvider).value;
  final systemId = status is CollectionReady ? status.system.id : null;
  final result = ref.watch(extractControllerProvider).result;
  final swatches = ref.watch(swatchesProvider).value ?? const <Swatch>[];
  return buildShoppingTargets(
    extractColors: [
      for (final c in result?.colors ?? const [])
        ShoppingTarget(hex: c.shifted.toHex(), lab: c.shifted.toLab()),
    ],
    swatches: swatches,
    systemId: systemId,
  );
});

/// [extractColors] followed by the targets of [swatches] in [systemId],
/// deduplicated by hex (first occurrence wins).
List<ShoppingTarget> buildShoppingTargets({
  required List<ShoppingTarget> extractColors,
  required List<Swatch> swatches,
  required String? systemId,
}) => dedupeTargets([
  ...extractColors,
  for (final s in swatches)
    if (systemId != null && s.systemId == systemId)
      for (final e in s.entries)
        if (e.originalHex case final hex?) ShoppingTarget.fromHex(hex),
]);

/// The pencils worth buying, from [buildShoppingList]. Recomputes whenever
/// the collection, overrides, Extract result or swatches change. Loading
/// until the palette, catalogue and swatches have loaded.
final shoppingListProvider = Provider<AsyncValue<List<Suggestion>>>((ref) {
  final palette = ref.watch(activePaletteProvider);
  final catalogue = ref.watch(catalogueProvider);
  final swatches = ref.watch(swatchesProvider);
  final targets = ref.watch(shoppingTargetsProvider);
  for (final v in [palette, catalogue, swatches]) {
    if (v case AsyncError(:final error, :final stackTrace)) {
      return AsyncError(error, stackTrace);
    }
  }
  final p = palette.value, c = catalogue.value;
  if (p == null || c == null || !swatches.hasValue) {
    return const AsyncLoading();
  }
  return AsyncData(
    buildShoppingList(targets: targets, palette: p, catalogue: c),
  );
});
