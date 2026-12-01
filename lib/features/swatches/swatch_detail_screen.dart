import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/model/color_system.dart';
import '../../core/model/swatch.dart';
import '../../data/swatches/swatch_repository.dart';
import '../export/export_sheet.dart' show showExportSheet;
import '../pencils/collection_providers.dart';
import '../pencils/pencil_tile.dart' show colorFromHex;
import '../wheel/wheel_screen.dart' show harmonyLabel;
import 'save_swatch_dialog.dart';
import 'swatch_builders.dart';
import 'swatch_card.dart';
import '../../ui/components/approx_note.dart';
import '../../ui/components/empty_state.dart';
import '../../ui/components/notice_banner.dart';
import '../../ui/components/pencil_swatch.dart';
import '../../ui/context_ext.dart';
import '../../ui/tokens/pigmento_text.dart';
import '../../ui/tokens/pigmento_tokens.dart';

/// Shown for an id with no swatch.
const String swatchNotFoundText = 'This swatch no longer exists';

/// Shown for a swatch with no entries.
const String emptySwatchText = 'No colours in this swatch';

/// The note under a disabled Re-match for a swatch of another system.
String madeWithText(String systemName) => 'Made with $systemName';

void _snack(
  ScaffoldMessengerState messenger,
  String text, {
  VoidCallback? undo,
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        // Undo snackbars close by themselves; the undo window is theirs.
        persist: false,
        action: undo == null
            ? null
            : SnackBarAction(label: 'Undo', onPressed: undo),
      ),
    );
}

/// Runs the swatch write [op]; a failure shows [saveFailedMessage] and
/// gives null instead of escaping.
Future<T?> guardedWrite<T>(
  ScaffoldMessengerState messenger,
  Future<T> Function() op,
) async {
  try {
    return await op();
  } on Object {
    showSaveFailed(messenger);
    return null;
  }
}

/// One saved swatch: rename, reorder, swap, note, delete entries,
/// duplicate, delete, re-match and export. A pushed route at every width.
class SwatchDetailScreen extends ConsumerStatefulWidget {
  const SwatchDetailScreen({super.key, required this.id});

  /// The swatch id from the route, or null when it was not a number.
  final int? id;

  @override
  ConsumerState<SwatchDetailScreen> createState() => _SwatchDetailScreenState();
}

class _SwatchDetailScreenState extends ConsumerState<SwatchDetailScreen> {
  /// The swatch shown last. While another id loads (e.g. right after
  /// Duplicate) it stays on screen instead of a loading skeleton flashing.
  Swatch? _last;

  @override
  Widget build(BuildContext context) {
    final id = widget.id;
    final value = id == null
        ? const AsyncData<Swatch?>(null)
        : ref.watch(swatchProvider(id));
    if (value case AsyncValue(:final value?)) _last = value;
    final last = _last;
    return switch (value) {
      // Keyed by id: another swatch starts with fresh state (open swap
      // row, pending moves), as the page is reused across ids.
      AsyncValue(:final value?) => _Detail(
        key: ValueKey(value.id),
        swatch: value,
      ),
      AsyncError(:final error) => _Frame(
        title: 'Swatch',
        child: EmptyState.error(
          title: 'Could not load the swatch',
          error: error,
          onRetry: id == null ? null : () => ref.invalidate(swatchProvider(id)),
        ),
      ),
      AsyncData() => const _Frame(
        title: 'Swatch',
        child: Center(child: Text(swatchNotFoundText)),
      ),
      _ when last != null => _Detail(key: ValueKey(last.id), swatch: last),
      _ => const _Frame(
        title: 'Swatch',
        child: SkeletonList(label: 'Loading the swatch…'),
      ),
    };
  }
}

class _Frame extends StatelessWidget {
  const _Frame({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(primary: false, title: Text(title)),
    body: child,
  );
}

enum _EntryAction { swap, note, moveUp, moveDown, delete }

class _Detail extends ConsumerStatefulWidget {
  const _Detail({super.key, required this.swatch});

  final Swatch swatch;

  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
  /// The order after moves the stream has not caught up with yet.
  List<SwatchEntry>? _optimistic;

  /// Stable keys of the shown entries, so a tile keeps its key when moved.
  late List<int> _keys;
  int _nextKey = 0;

  /// The entry whose swap row is open, if any.
  int? _swapOpen;

  /// Writes in flight, and whether the next stream value should replace
  /// [_optimistic] (every write has finished).
  int _pending = 0;
  bool _awaitingEmission = false;

  Swatch get swatch => widget.swatch;

  List<SwatchEntry> get _entries => _optimistic ?? swatch.entries;

  @override
  void initState() {
    super.initState();
    _keys = [for (final _ in swatch.entries) _nextKey++];
  }

  @override
  void didUpdateWidget(_Detail old) {
    super.didUpdateWidget(old);
    final shown = _optimistic ?? old.swatch.entries;
    final optimistic = _optimistic;
    if (optimistic != null &&
        (_awaitingEmission || _sameEntries(optimistic, swatch.entries))) {
      _optimistic = null;
      _awaitingEmission = false;
    }
    if (_optimistic == null) _keys = _matchKeys(shown, _keys, swatch.entries);
  }

  static bool _sameEntries(List<SwatchEntry> a, List<SwatchEntry> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Keys for [next]: an entry equal to one shown before keeps its key.
  List<int> _matchKeys(
    List<SwatchEntry> prev,
    List<int> prevKeys,
    List<SwatchEntry> next,
  ) {
    final used = List<bool>.filled(prev.length, false);
    int keyOf(SwatchEntry e) {
      for (var i = 0; i < prev.length && i < prevKeys.length; i++) {
        if (!used[i] && prev[i] == e) {
          used[i] = true;
          return prevKeys[i];
        }
      }
      return _nextKey++;
    }

    return [for (final e in next) keyOf(e)];
  }

  SwatchRepository get _repo => ref.read(swatchRepositoryProvider);

  /// [guardedWrite], tracking writes so the optimistic order is dropped
  /// once they are done (or at once when one fails).
  Future<T?> _write<T>(Future<T> Function() op) async {
    final messenger = ScaffoldMessenger.of(context);
    _pending++;
    var failed = false;
    final result = await guardedWrite(messenger, () async {
      try {
        return await op();
      } on Object {
        failed = true;
        rethrow;
      }
    });
    _pending--;
    if (mounted && _optimistic != null) {
      if (failed) {
        setState(() {
          _keys = _matchKeys(_optimistic!, _keys, swatch.entries);
          _optimistic = null;
          _awaitingEmission = false;
        });
      } else if (_pending == 0) {
        _awaitingEmission = true;
      }
    }
    return result;
  }

  /// Moves entry [from] to [to] on screen at once, then in the database.
  void _move(int from, int to) {
    final entries = _entries;
    if (from == to ||
        from < 0 ||
        to < 0 ||
        from >= entries.length ||
        to >= entries.length) {
      return;
    }
    setState(() {
      final next = [...entries];
      next.insert(to, next.removeAt(from));
      final keys = [..._keys];
      keys.insert(to, keys.removeAt(from));
      _optimistic = next;
      _keys = keys;
      _awaitingEmission = false;
    });
    _write(() => _repo.moveEntry(swatch.id, from, to));
  }

  Future<void> _rename() async {
    final name = await showSwatchNameDialog(
      context,
      initialName: swatch.name,
      title: 'Rename swatch',
      action: 'Rename',
    );
    if (name == null || name == swatch.name || !mounted) return;
    await _write(() => _repo.rename(swatch.id, name));
  }

  Future<void> _duplicate() async {
    final router = GoRouter.of(context);
    final id = await _write(() => _repo.duplicate(swatch.id));
    if (id != null) router.go(AppRoutes.swatch(id));
  }

  Future<void> _delete() async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final repo = _repo;
    final deleted = await _write(() => repo.delete(swatch.id));
    if (deleted == null) return;
    router.go(AppRoutes.swatches);
    messenger.hideCurrentSnackBar();
    final controller = messenger.showSnackBar(
      SnackBar(
        content: Text('Deleted “${deleted.name}”'),
        persist: false,
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => guardedWrite(messenger, () => repo.restore(deleted)),
        ),
      ),
    );
    // The thumbnail goes only once the undo window has closed.
    controller.closed.then((reason) async {
      if (reason == SnackBarClosedReason.action) return;
      try {
        await repo.purgeThumbnail(deleted);
      } on Object {
        // A leftover file is harmless.
      }
    });
  }

  Future<void> _rematch() async {
    final messenger = ScaffoldMessenger.of(context);
    final palette = ref.read(activePaletteProvider).value ?? const [];
    final previous = _entries;
    final repo = _repo;
    final id = swatch.id;
    final done = await _write(() async {
      await repo.replaceEntries(id, rematchEntries(previous, palette));
      return true;
    });
    if (done == null) return;
    _snack(
      messenger,
      'Re-matched to your pencils',
      undo: () =>
          guardedWrite(messenger, () => repo.replaceEntries(id, previous)),
    );
  }

  Future<void> _onAction(int index, _EntryAction action) async {
    final repo = _repo;
    final id = swatch.id;
    final entries = _entries;
    if (index >= entries.length) return;
    final entry = entries[index];
    switch (action) {
      case _EntryAction.swap:
        await _openSwap(index);
      case _EntryAction.note:
        final note = await _editNote(entry.note);
        if (note != null && mounted) {
          await _write(() => repo.setNote(id, index, note));
        }
      case _EntryAction.moveUp:
        _move(index, index - 1);
      case _EntryAction.moveDown:
        _move(index, index + 1);
      case _EntryAction.delete:
        final messenger = ScaffoldMessenger.of(context);
        final removed = await _write(() => repo.deleteEntry(id, index));
        if (removed == null) return;
        _snack(
          messenger,
          'Removed ${removed.code}',
          undo: () => guardedWrite(
            messenger,
            () => repo.restoreEntry(id, index, removed),
          ),
        );
    }
  }

  /// Opens (or closes) the inline swap row under entry [index].
  Future<void> _openSwap(int index) async {
    if (index >= _entries.length) return;
    setState(() => _swapOpen = _swapOpen == index ? null : index);
  }

  Future<void> _swap(int index, SwatchCandidate chosen) async {
    final entries = _entries;
    if (index >= entries.length) return;
    setState(() => _swapOpen = null);
    if (chosen.code == entries[index].code) return;
    await _write(() => _repo.swapEntry(swatch.id, index, chosen));
  }

  Future<String?> _editNote(String? note) => showDialog<String>(
    context: context,
    builder: (_) => _NoteDialog(initial: note ?? ''),
  );

  @override
  Widget build(BuildContext context) {
    final notOwned = watchNotOwned(ref, swatch);
    final entries = _entries;
    final header = _Header(
      swatch: swatch,
      entries: entries,
      notOwned: notOwned,
      onRematch: _rematch,
      // What the screen shows, including edits still in flight.
      onExport: () => showExportSheet(
        context,
        Swatch(
          id: swatch.id,
          name: swatch.name,
          createdAt: swatch.createdAt,
          updatedAt: swatch.updatedAt,
          systemId: swatch.systemId,
          source: swatch.source,
          harmonyType: swatch.harmonyType,
          thumbnail: swatch.thumbnail,
          entries: _entries,
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        primary: false,
        title: Semantics(
          button: true,
          hint: 'Rename',
          child: InkWell(
            key: const ValueKey('swatch-title'),
            onTap: _rename,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(swatch.name, overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.edit_outlined, size: 18),
                ],
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            key: const ValueKey('swatch-duplicate'),
            tooltip: 'Duplicate',
            icon: const Icon(Icons.copy_outlined),
            onPressed: _duplicate,
          ),
          IconButton(
            key: const ValueKey('swatch-delete'),
            tooltip: 'Delete swatch',
            icon: const Icon(Icons.delete_outline),
            onPressed: _delete,
          ),
        ],
      ),
      body: entries.isEmpty
          ? ListView(
              children: [
                header,
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text(emptySwatchText)),
                ),
              ],
            )
          : ReorderableListView.builder(
              key: const ValueKey('swatch-entries'),
              header: header,
              footer: const Padding(
                padding: EdgeInsets.all(Space.s4),
                child: ApproxNote(),
              ),
              buildDefaultDragHandles: false,
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: entries.length,
              onReorderItem: _move,
              itemBuilder: (context, i) => _EntryTile(
                key: ValueKey('entry-tile-${_keys[i]}'),
                index: i,
                count: entries.length,
                entry: entries[i],
                notOwned: notOwned.contains(entries[i].code),
                swapOpen: _swapOpen == i,
                onTap: () => _openSwap(i),
                onSwap: (c) => _swap(i, c),
                onAction: (a) => _onAction(i, a),
              ),
            ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({
    required this.swatch,
    required this.entries,
    required this.notOwned,
    required this.onRematch,
    required this.onExport,
  });

  final Swatch swatch;
  final List<SwatchEntry> entries;
  final Set<String> notOwned;
  final VoidCallback onRematch;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final thumbnail = watchThumbnail(ref, swatch);
    final active = ref.watch(activeSystemProvider).value;
    final palette =
        ref.watch(activePaletteProvider).value ?? const <ColorItem>[];
    final sameSystem = active?.id == swatch.systemId;
    final systemName =
        ref.watch(colorSystemProvider(swatch.systemId)).value?.name ??
        swatch.systemId;
    final canRematch =
        sameSystem && palette.isNotEmpty && swatch.entries.isNotEmpty;
    final kind = swatch.harmonyType == null
        ? sourceLabel(swatch.source)
        : '${harmonyLabel(swatch.harmonyType)} harmony';
    final rematch = OutlinedButton.icon(
      key: const ValueKey('swatch-rematch'),
      onPressed: canRematch ? onRematch : null,
      icon: const Icon(Icons.autorenew),
      label: const Text('Re-match to my pencils'),
    );
    final missing = sameSystem ? notOwned.length : 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (thumbnail != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s3),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Radii.sm),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: Image.file(
                    thumbnail,
                    key: const ValueKey('swatch-thumbnail'),
                    fit: BoxFit.cover,
                    width: double.infinity,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          if (entries.isNotEmpty) _PaperHero(entries: entries),
          const SizedBox(height: Space.s3),
          Text(
            '$kind · ${formatDate(swatch.createdAt)} · '
            '${colourCount(swatch.entries.length)}',
            style: theme.textTheme.bodyMedium,
          ),
          Text(
            systemName,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (!sameSystem)
            Text(
              madeWithText(systemName),
              key: const ValueKey('made-with'),
              style: theme.textTheme.bodySmall,
            ),
          const SizedBox(height: Space.s3),
          if (missing > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s3),
              child: NoticeBanner(
                key: const ValueKey('not-owned-banner'),
                kind: NoticeKind.notOwned,
                lead: missing == 1 ? '1 pencil' : '$missing pencils',
                body: missing == 1
                    ? 'is no longer in your collection.'
                    : 'are no longer in your collection.',
                action: rematch,
              ),
            ),
          Wrap(
            spacing: Space.s3,
            runSpacing: Space.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                key: const ValueKey('swatch-export'),
                onPressed: entries.isEmpty ? null : onExport,
                icon: const Icon(Icons.ios_share),
                label: const Text('Export'),
              ),
              if (missing == 0) rematch,
            ],
          ),
        ],
      ),
    );
  }
}

/// The swatch's pencils on a white paper mat, as they would print: the one
/// place on screen a pencil colour sits on white. Pen numbers sit under the
/// colours, never on them.
class _PaperHero extends StatelessWidget {
  const _PaperHero({required this.entries});

  final List<SwatchEntry> entries;

  @override
  Widget build(BuildContext context) {
    final p = context.pigmento;
    return ExcludeSemantics(
      child: Container(
        key: const ValueKey('paper-hero'),
        padding: const EdgeInsets.all(Space.s3),
        decoration: BoxDecoration(
          color: p.paper,
          borderRadius: BorderRadius.circular(Radii.sm),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            for (final (i, e) in entries.indexed) ...[
              if (i > 0) const SizedBox(width: 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: Sizes.swatchLg,
                      child: ColoredBox(color: colorFromHex(e.hex)),
                    ),
                    const SizedBox(height: Space.s1),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        e.code,
                        style: PigmentoText.dataSmall.copyWith(
                          color: p.onPaper,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    super.key,
    required this.index,
    required this.count,
    required this.entry,
    required this.notOwned,
    required this.swapOpen,
    required this.onTap,
    required this.onSwap,
    required this.onAction,
  });

  final int index;
  final int count;
  final SwatchEntry entry;
  final bool notOwned;
  final bool swapOpen;
  final VoidCallback onTap;
  final ValueChanged<SwatchCandidate> onSwap;
  final ValueChanged<_EntryAction> onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final p = context.pigmento;
    final muted = PigmentoText.dataSmall.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final original = entry.originalHex;
    final row = InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        child: Row(
          children: [
            Tooltip(
              message: original == null ? '' : 'Matched colour $original',
              child: PencilSwatch(
                color: colorFromHex(entry.hex),
                photoColor: original == null ? null : colorFromHex(original),
                state: notOwned
                    ? PencilSwatchState.notOwned
                    : PencilSwatchState.normal,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: entry.code,
                          style: PigmentoText.dataMedium,
                        ),
                        TextSpan(text: ' ${entry.name}'),
                      ],
                    ),
                    style: theme.textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(entry.hex, style: muted),
                      if (notOwned)
                        NotOwnedBadge(key: ValueKey('entry-not-owned-$index')),
                    ],
                  ),
                  if (entry.note case final note?)
                    Text(
                      note,
                      key: ValueKey('entry-note-$index'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                ],
              ),
            ),
            PopupMenuButton<_EntryAction>(
              key: ValueKey('entry-menu-$index'),
              tooltip: 'Actions for ${entry.code}',
              onSelected: onAction,
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: _EntryAction.swap,
                  child: Text('Swap pencil'),
                ),
                PopupMenuItem(
                  value: _EntryAction.note,
                  child: Text(entry.note == null ? 'Add note' : 'Edit note'),
                ),
                PopupMenuItem(
                  value: _EntryAction.moveUp,
                  enabled: index > 0,
                  child: const Text('Move up'),
                ),
                PopupMenuItem(
                  value: _EntryAction.moveDown,
                  enabled: index < count - 1,
                  child: const Text('Move down'),
                ),
                const PopupMenuItem(
                  value: _EntryAction.delete,
                  child: Text('Delete'),
                ),
              ],
            ),
            ReorderableDragStartListener(
              index: index,
              child: const SizedBox.square(
                dimension: 48,
                child: Icon(
                  Icons.drag_indicator,
                  semanticLabel: 'Drag to reorder',
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Material(
      color: notOwned ? p.warningContainer : scheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row,
          if (swapOpen) _SwapRow(entry: entry, onSwap: onSwap),
        ],
      ),
    );
  }
}

/// The inline swap row under an entry: its matched candidates side by side,
/// the current pencil outlined in `primary`, each with its ΔE.
class _SwapRow extends StatelessWidget {
  const _SwapRow({required this.entry, required this.onSwap});

  final SwatchEntry entry;
  final ValueChanged<SwatchCandidate> onSwap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ColoredBox(
      key: const ValueKey('swap-row'),
      color: scheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Swap ${entry.code} for'.toUpperCase(),
              style: theme.textTheme.labelSmall!.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: Space.s2),
            if (entry.candidates.isEmpty)
              const Text('No other pencils were matched')
            else
              Wrap(
                spacing: Space.s2,
                runSpacing: Space.s2,
                children: [
                  for (final (i, c) in entry.candidates.indexed)
                    _SwapChoice(
                      key: ValueKey('swap-candidate-${i + 1}'),
                      candidate: c,
                      current: c.code == entry.code,
                      onTap: () => onSwap(c),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _SwapChoice extends StatelessWidget {
  const _SwapChoice({
    super.key,
    required this.candidate,
    required this.current,
    required this.onTap,
  });

  final SwatchCandidate candidate;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = candidate;
    return Semantics(
      button: true,
      selected: current,
      label: '${c.code} ${c.name}, delta E ${c.deltaE.toStringAsFixed(1)}',
      excludeSemantics: true,
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          side: BorderSide(
            color: current ? scheme.primary : scheme.outlineVariant,
            width: current ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Sizes.touch),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 10, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PencilSwatch(
                    color: colorFromHex(c.hex),
                    size: Sizes.swatchSm,
                  ),
                  const SizedBox(width: Space.s2),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.code, style: PigmentoText.dataMedium),
                      Text(
                        'ΔE ${c.deltaE.toStringAsFixed(1)}',
                        style: PigmentoText.dataSmall.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.initial});

  final String initial;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Note'),
    content: TextField(
      key: const ValueKey('note-field'),
      controller: _controller,
      autofocus: true,
      decoration: const InputDecoration(hintText: 'e.g. for shadows'),
      onSubmitted: (v) => Navigator.of(context).pop(v),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const ValueKey('note-save'),
        onPressed: () => Navigator.of(context).pop(_controller.text),
        child: const Text('Save'),
      ),
    ],
  );
}
