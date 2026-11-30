import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/model/swatch.dart';
import '../../data/swatches/swatch_repository.dart';
import 'swatch_card.dart';

/// Largest width of a library card.
const double swatchCardMaxWidth = 320;

/// Height of a library card.
const double swatchCardHeight = 220;

/// Shown when the search and filter leave nothing.
const String noMatchesText = 'No swatches match';

/// The library filter chips.
enum SwatchFilter { all, photo, harmony, picks, notOwned }

String filterLabel(SwatchFilter f) => switch (f) {
  SwatchFilter.all => 'All',
  SwatchFilter.photo => 'Photo',
  SwatchFilter.harmony => 'Harmony',
  SwatchFilter.picks => 'Picks',
  SwatchFilter.notOwned => notOwnedLabel,
};

/// Whether [swatch] passes [filter]; [notOwned] are its unowned codes.
bool passesFilter(Swatch swatch, SwatchFilter filter, Set<String> notOwned) =>
    switch (filter) {
      SwatchFilter.all => true,
      SwatchFilter.photo => swatch.source == SwatchSource.photo,
      SwatchFilter.harmony => swatch.source == SwatchSource.harmony,
      SwatchFilter.picks => swatch.source == SwatchSource.picks,
      SwatchFilter.notOwned => notOwned.isNotEmpty,
    };

/// The Swatches tab: every saved swatch, newest first, with search and
/// filters. Tapping a card opens its detail.
class SwatchesScreen extends ConsumerStatefulWidget {
  const SwatchesScreen({super.key});

  @override
  ConsumerState<SwatchesScreen> createState() => _SwatchesScreenState();
}

class _SwatchesScreenState extends ConsumerState<SwatchesScreen> {
  final TextEditingController _search = TextEditingController();
  SwatchFilter _filter = SwatchFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return switch (ref.watch(swatchesProvider)) {
      AsyncValue(:final value?) when value.isEmpty => const _EmptyLibrary(),
      AsyncValue(:final value?) => _library(value),
      AsyncError(:final error) => Center(
        child: Text('Could not load your swatches: $error'),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  Widget _library(List<Swatch> all) {
    final ownership = ref.watch(ownershipProvider);
    Set<String> notOwned(Swatch s) => ownership == null
        ? const {}
        : notOwnedCodes(s, ownership.systemId, ownership.codes);
    final shown = [
      for (final s in all)
        if (swatchMatchesQuery(s, _search.text) &&
            passesFilter(s, _filter, notOwned(s)))
          s,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            key: const ValueKey('swatch-search'),
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search name, code or pencil',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(_search.clear),
                    ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              for (final (i, f) in SwatchFilter.values.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                ChoiceChip(
                  key: ValueKey('filter-${f.name}'),
                  label: Text(filterLabel(f)),
                  selected: f == _filter,
                  onSelected: (_) => setState(() => _filter = f),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? const Center(child: Text(noMatchesText))
              : GridView.builder(
                  key: const ValueKey('swatch-grid'),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: swatchCardMaxWidth,
                    mainAxisExtent: swatchCardHeight,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                  ),
                  itemCount: shown.length,
                  itemBuilder: (context, i) => SwatchLibraryCard(
                    swatch: shown[i],
                    onTap: () => context.go(AppRoutes.swatch(shown[i].id)),
                  ),
                ),
        ),
      ],
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.grid_view_outlined,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'No swatches yet',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Save the colours of a photo from Extract, or a harmony or '
              'your picks from the Wheel.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => context.go(AppRoutes.extract),
                  icon: const Icon(Icons.colorize_outlined),
                  label: const Text('Extract'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => context.go(AppRoutes.wheel),
                  icon: const Icon(Icons.palette_outlined),
                  label: const Text('Wheel'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
