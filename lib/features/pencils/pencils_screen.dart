import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/model/color_system.dart';
import '../../data/collection/collection_repository.dart';
import 'collection_providers.dart';
import 'pencil_tile.dart';

/// The note shown on My pencils about where the colours come from.
const approximateColoursNote =
    'Colours are approximate, sampled from the printed chart';

/// The My pencils tab: the user's collection as a grid, optionally with the
/// missing pencils of the system too.
class PencilsScreen extends ConsumerWidget {
  const PencilsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(collectionStatusProvider)) {
      AsyncValue(value: final CollectionReady status) => _PencilsView(
        status: status,
      ),
      AsyncValue(value: CollectionMissing()) => const SizedBox.shrink(),
      AsyncError(:final error) => Center(
        child: Text('Could not load your pencils: $error'),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _PencilsView extends ConsumerWidget {
  const _PencilsView({required this.status});

  final CollectionReady status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showAll = ref.watch(showAllProvider);
    final theme = Theme.of(context);
    final owned = {for (final item in status.palette) item.code};
    final overrideHex = {for (final o in status.overrides) o.code: o.hex};
    final items = showAll
        ? [
            for (final item in status.system.items)
              switch (overrideHex[item.code]) {
                final hex? => item.copyWith(hex: hex),
                null => item,
              },
          ]
        : status.palette;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${owned.length} of ${status.system.items.length} owned',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                MergeSemantics(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Show all'),
                      Switch(
                        value: showAll,
                        onChanged: ref.read(showAllProvider.notifier).set,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              approximateColoursNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 112,
              childAspectRatio: 0.8,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final item = items[i];
              return PencilTile(
                key: ValueKey(item.code),
                item: item,
                owned: owned.contains(item.code),
                hasOverride: overrideHex.containsKey(item.code),
                onTap: () => showPencilDetail(context, item.code),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Opens the detail sheet of the pencil with [code] in the active system.
Future<void> showPencilDetail(BuildContext context, String code) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => PencilDetailSheet(code: code),
  );
}

/// Large swatch, code, name, hex and the "I own this" switch for one pencil.
class PencilDetailSheet extends ConsumerWidget {
  const PencilDetailSheet({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(collectionStatusProvider).value;
    if (status is! CollectionReady) return const SizedBox.shrink();
    final ColorItem? item = status.system.items
        .where((i) => i.code == code)
        .firstOrNull;
    if (item == null) return const SizedBox.shrink();

    final owned = status.palette.any((i) => i.code == code);
    final override = status.overrides.where((o) => o.code == code).firstOrNull;
    final hex = override?.hex ?? item.hex;
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: colorFromHex(hex),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${item.code} ${item.name}',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              override == null
                  ? hex
                  : '$hex (measured override; chart ${item.hex})',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('I own this'),
              value: owned,
              onChanged: (value) async {
                try {
                  await ref
                      .read(collectionRepositoryProvider)
                      .setOwned(code, value, systemId: status.system.id);
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Could not save: $e')));
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
