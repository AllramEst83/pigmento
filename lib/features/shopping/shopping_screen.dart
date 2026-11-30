import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/shopping/shopping_list.dart';
import '../../data/collection/collection_repository.dart';
import '../pencils/collection_providers.dart';
import '../pencils/pencil_tile.dart' show colorFromHex;
import '../extract/extract_controller.dart';
import 'shopping_controller.dart';

/// Shown when some targets exist but no unowned pencil beats their matches.
const String alreadyBestText = 'Your pencils already match best';

/// Shown when there is nothing to compare against.
const String noTargetsTitle = 'No colours to compare yet';
const String noTargetsText =
    'Pick a photo in Extract or save swatches, and the pencils that would '
    'match those colours better show up here.';

/// One ΔE for display.
String _de(double v) => v.toStringAsFixed(1);

/// "Improves 1 colour" / "Improves 3 colours".
String _colourCount(int n) => n == 1 ? '1 colour' : '$n colours';

/// The visible improvement summary of [s], e.g. "ΔE 8.2 → 1.4".
String improvementText(Suggestion s) {
  final best = s.best;
  final current = best.currentDeltaE;
  return current == null
      ? 'No match → ΔE ${_de(best.newDeltaE)}'
      : 'ΔE ${_de(current)} → ${_de(best.newDeltaE)}';
}

/// The screen-reader label of a row, e.g. "Buy 049 Payne's grey, improves 3
/// colours, best Delta E 8.2 to 1.4".
String suggestionSemantics(Suggestion s) {
  final best = s.best;
  final current = best.currentDeltaE;
  final delta = current == null
      ? 'no current match, new Delta E ${_de(best.newDeltaE)}'
      : 'best Delta E ${_de(current)} to ${_de(best.newDeltaE)}';
  return 'Buy ${s.item.code} ${s.item.name}, improves '
      '${_colourCount(s.improvements.length)}, $delta';
}

/// The Shopping list: unowned pencils that would clearly improve the
/// matches of the Extract colours and saved swatches. Pushed above My
/// pencils at every width.
class ShoppingScreen extends ConsumerStatefulWidget {
  const ShoppingScreen({super.key});

  @override
  ConsumerState<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends ConsumerState<ShoppingScreen> {
  @override
  void initState() {
    super.initState();
    // The Extract photo colours are targets even when the Extract tab has
    // not been built yet (a no-op after the first time).
    ref.read(extractControllerProvider.notifier).restore();
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(shoppingListProvider);
    final hasTargets = ref.watch(shoppingTargetsProvider).isNotEmpty;
    final Widget body = switch (list) {
      AsyncError(:final error) => _Message(
        title: 'Could not build the list',
        text: '$error',
      ),
      AsyncData(:final value) when !hasTargets || value.isEmpty =>
        hasTargets
            ? const _Message(
                icon: Icons.check_circle_outline,
                title: alreadyBestText,
              )
            : const _Message(
                icon: Icons.palette_outlined,
                title: noTargetsTitle,
                text: noTargetsText,
              ),
      AsyncData(:final value) => _SuggestionList(suggestions: value),
      _ => const Center(child: CircularProgressIndicator()),
    };
    return Scaffold(
      appBar: AppBar(primary: false, title: const Text('Shopping list')),
      body: body,
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({this.icon, required this.title, this.text});

  final IconData? icon;
  final String title;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon case final icon?)
                Icon(icon, size: 48, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                title,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (text case final text?) ...[
                const SizedBox(height: 8),
                Text(
                  text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SuggestionList extends StatelessWidget {
  const _SuggestionList({required this.suggestions});

  final List<Suggestion> suggestions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView.builder(
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: suggestions.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text(
                  'Pencils you do not own that match your colours at least '
                  'ΔE ${minShoppingGain.toStringAsFixed(1)} better',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              );
            }
            final s = suggestions[i - 1];
            return _SuggestionRow(
              key: ValueKey('shopping-${s.item.code}'),
              suggestion: s,
            );
          },
        ),
      ),
    );
  }
}

class _SuggestionRow extends ConsumerWidget {
  const _SuggestionRow({super.key, required this.suggestion});

  final Suggestion suggestion;

  Future<void> _markOwned(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final status = ref.read(collectionStatusProvider).value;
    if (status is! CollectionReady) return;
    final repo = ref.read(collectionRepositoryProvider);
    final systemId = status.system.id;
    final code = suggestion.item.code;

    void failed(Object e) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Could not save: $e')));

    try {
      await repo.setOwned(code, true, systemId: systemId);
    } on Object catch (e) {
      failed(e);
      return;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Marked $code ${suggestion.item.name} owned'),
          persist: false,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              try {
                await repo.setOwned(code, false, systemId: systemId);
              } on Object catch (e) {
                failed(e);
              }
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final item = suggestion.item;
    final count = suggestion.improvements.length;
    return Semantics(
      container: true,
      label: suggestionSemantics(suggestion),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colorFromHex(item.hex),
                    shape: BoxShape.circle,
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item.code} ${item.name}',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        'Improves ${_colourCount(count)} · '
                        '${improvementText(suggestion)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                container: true,
                label: 'Mark ${item.code} ${item.name} owned',
                excludeSemantics: true,
                button: true,
                onTap: () => _markOwned(context, ref),
                child: FilledButton.tonal(
                  onPressed: () => _markOwned(context, ref),
                  child: const Text('Mark owned'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
