import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/model/active_palette.dart';
import '../../core/model/color_system.dart';
import '../../core/model/user_collection.dart';
import '../../data/collection/collection_repository.dart';
import '../../data/systems/color_system_repository.dart';

/// Summaries of every bundled colour system, for pickers.
final systemSummariesProvider = FutureProvider<List<ColorSystemSummary>>(
  (ref) => ref.watch(colorSystemRepositoryProvider).listSystems(),
);

/// One bundled colour system by id.
final colorSystemProvider = FutureProvider.family<ColorSystem, String>(
  (ref, id) => ref.watch(colorSystemRepositoryProvider).loadSystem(id),
);

/// The stored id of the active system, or null before onboarding.
final activeSystemIdProvider = StreamProvider<String?>(
  (ref) => ref.watch(collectionRepositoryProvider).watchActiveSystemId(),
);

/// The active colour system, or null when none is chosen or the stored id is
/// no longer bundled.
final activeSystemProvider = FutureProvider<ColorSystem?>((ref) async {
  final id = await ref.watch(activeSystemIdProvider.future);
  if (id == null) return null;
  try {
    return await ref.watch(colorSystemProvider(id).future);
  } on ColorSystemNotFoundError {
    return null;
  }
});

/// The stored collection of the active system, or null.
final userCollectionProvider = StreamProvider<UserCollection?>((ref) async* {
  final repo = ref.watch(collectionRepositoryProvider);
  final id = await ref.watch(activeSystemIdProvider.future);
  if (id == null) {
    yield null;
    return;
  }
  yield* repo.watchCollection(id);
});

/// The stored colour overrides of the active system.
final overridesProvider = StreamProvider<List<ColorOverride>>((ref) async* {
  final repo = ref.watch(collectionRepositoryProvider);
  final id = await ref.watch(activeSystemIdProvider.future);
  if (id == null) {
    yield const [];
    return;
  }
  yield* repo.watchOverrides(id);
});

/// Whether the user has a usable collection, and if so everything about it.
sealed class CollectionStatus {
  const CollectionStatus();
}

/// No valid collection: onboarding is needed. [systemId] and [setId] are
/// what can be pre-selected from stale stored data.
final class CollectionMissing extends CollectionStatus {
  const CollectionMissing({this.systemId, this.setId});

  final String? systemId;
  final String? setId;
}

/// A valid active collection and its derived palette.
final class CollectionReady extends CollectionStatus {
  const CollectionReady({
    required this.system,
    required this.collection,
    required this.overrides,
    required this.palette,
  });

  final ColorSystem system;
  final UserCollection collection;
  final List<ColorOverride> overrides;

  /// The owned pencils, from [activePalette].
  final List<ColorItem> palette;
}

/// The active collection, validated against the bundled systems.
final collectionStatusProvider = FutureProvider<CollectionStatus>((ref) async {
  final system = await ref.watch(activeSystemProvider.future);
  final collection = await ref.watch(userCollectionProvider.future);
  final overrides = await ref.watch(overridesProvider.future);

  if (system == null) return const CollectionMissing();
  final setExists =
      collection?.baseSetId == null ||
      system.sets.any((s) => s.id == collection!.baseSetId);
  if (collection == null || collection.systemId != system.id || !setExists) {
    return CollectionMissing(
      systemId: system.id,
      setId: setExists ? collection?.baseSetId : null,
    );
  }
  return CollectionReady(
    system: system,
    collection: collection,
    overrides: overrides,
    palette: activePalette(system, collection, overrides),
  );
});

/// The pencils the user can draw with. Every later feature reads only this.
/// Empty while there is no valid collection.
final activePaletteProvider = Provider<AsyncValue<List<ColorItem>>>((ref) {
  return ref
      .watch(collectionStatusProvider)
      .whenData(
        (status) => switch (status) {
          CollectionReady(:final palette) => palette,
          CollectionMissing() => const <ColorItem>[],
        },
      );
});

/// Every pencil of the active system (all of it is open stock), in system
/// order, with the user's hex overrides applied as in [activePalette].
/// Empty while there is no valid collection.
final catalogueProvider = Provider<AsyncValue<List<ColorItem>>>((ref) {
  return ref
      .watch(collectionStatusProvider)
      .whenData(
        (status) => switch (status) {
          CollectionReady(:final system, :final overrides) => () {
            final hexByCode = <String, String>{
              for (final o in overrides)
                if (o.systemId == system.id) o.code: o.hex,
            };
            return [
              for (final item in system.items)
                switch (hexByCode[item.code]) {
                  final hex? => item.copyWith(hex: hex),
                  null => item,
                },
            ];
          }(),
          CollectionMissing() => const <ColorItem>[],
        },
      );
});

/// Whether My pencils also shows the pencils the user does not own.
final showAllProvider = NotifierProvider<ShowAllNotifier, bool>(
  ShowAllNotifier.new,
);

class ShowAllNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}
