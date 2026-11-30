import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/model/swatch.dart';
import '../data/swatches/swatch_repository.dart';
import '../features/shopping/shopping_controller.dart';
import '../features/swatches/swatch_card.dart' show ownershipProvider;

/// Which destinations carry a dot: My pencils when the shopping list has
/// pencils to suggest, Swatches when a saved swatch has pencils no longer
/// owned. False while either is still loading.
final navBadgesProvider = Provider<({bool pencils, bool swatches})>((ref) {
  final shopping = ref.watch(shoppingListProvider).value;
  final swatches = ref.watch(swatchesProvider).value;
  final ownership = ref.watch(ownershipProvider);
  final notOwned =
      swatches != null &&
      ownership != null &&
      swatches.any(
        (s) => notOwnedCodes(s, ownership.systemId, ownership.codes).isNotEmpty,
      );
  return (pencils: shopping?.isNotEmpty ?? false, swatches: notOwned);
});
