import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/model/swatch.dart';
import '../../data/swatches/swatch_repository.dart';
import '../../ui/breakpoints.dart';
import '../../ui/components/empty_state.dart';
import '../../ui/tokens/pigmento_tokens.dart';
import 'swatch_card.dart';
import 'swatch_detail_screen.dart';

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

/// Shown in the detail pane before a swatch is chosen.
const String selectSwatchText = 'Select a swatch';

/// The swatch route: on compact the detail alone; wider, the library with
/// the swatch selected beside it. The selection is the route, so it
/// survives a change of window class.
class SwatchRoute extends StatelessWidget {
  const SwatchRoute({super.key, required this.id});

  final int? id;

  @override
  Widget build(BuildContext context) {
    final wide =
        windowClassForWidth(MediaQuery.sizeOf(context).width) !=
        WindowClass.compact;
    return wide ? SwatchesScreen(selectedId: id) : SwatchDetailScreen(id: id);
  }
}

/// The Swatches tab: every saved swatch, newest first, with search and
/// filters. Tapping a card opens its detail: pushed on compact, in a
/// detail pane beside the list on medium and expanded.
class SwatchesScreen extends ConsumerStatefulWidget {
  const SwatchesScreen({super.key, this.selectedId});

  /// The swatch shown in the detail pane (wide windows only).
  final int? selectedId;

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
    final library = switch (ref.watch(swatchesProvider)) {
      AsyncValue(:final value?) when value.isEmpty => const _EmptyLibrary(),
      AsyncValue(:final value?) => _library(value),
      AsyncError(:final error) => EmptyState.error(
        title: 'Could not load your swatches',
        error: error,
        onRetry: () => ref.invalidate(swatchesProvider),
      ),
      _ => const SkeletonList(rowHeight: 72, label: 'Loading your swatches…'),
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        // The window class, as the shell and SwatchRoute use it, so the
        // route and the panes always agree.
        final compact =
            windowClassForWidth(MediaQuery.sizeOf(context).width) ==
            WindowClass.compact;
        if (compact) return library;
        final double listWidth = (constraints.maxWidth * 0.4)
            .clamp(math.min(320.0, constraints.maxWidth / 2), 480.0)
            .toDouble();
        final id = widget.selectedId;
        return Row(
          children: [
            SizedBox(width: listWidth, child: library),
            VerticalDivider(
              width: 1,
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            Expanded(
              child: id == null
                  ? Center(
                      key: const ValueKey('swatch-detail-empty'),
                      child: Text(
                        selectSwatchText,
                        style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : SwatchDetailScreen(key: ValueKey('detail-$id'), id: id),
            ),
          ],
        );
      },
    );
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
              ? EmptyState(
                  icon: const Icon(Icons.search),
                  title: noMatchesText,
                  body: _search.text.isEmpty ? null : '“${_search.text}”',
                  actions: [
                    if (_search.text.isNotEmpty || _filter != SwatchFilter.all)
                      OutlinedButton(
                        onPressed: () => setState(() {
                          _search.clear();
                          _filter = SwatchFilter.all;
                        }),
                        child: const Text('Clear search'),
                      ),
                  ],
                )
              : GridView.builder(
                  key: const ValueKey('swatch-grid'),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: swatchCardMaxWidth,
                    mainAxisExtent: swatchCardHeight,
                    mainAxisSpacing: Space.s3,
                    crossAxisSpacing: Space.s3,
                  ),
                  itemCount: shown.length,
                  itemBuilder: (context, i) => SwatchLibraryCard(
                    swatch: shown[i],
                    selected: shown[i].id == widget.selectedId,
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
    return EmptyState(
      icon: const Icon(Icons.grid_view_outlined),
      title: 'No swatches yet',
      body:
          'Save the colours of a photo from Extract, or a harmony or your '
          'picks from the Wheel.',
      actions: [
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
    );
  }
}
