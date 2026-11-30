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
class SwatchDetailScreen extends ConsumerWidget {
  const SwatchDetailScreen({super.key, required this.id});

  /// The swatch id from the route, or null when it was not a number.
  final int? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.id;
    final value = id == null
        ? const AsyncData<Swatch?>(null)
        : ref.watch(swatchProvider(id));
    return switch (value) {
      AsyncValue(:final value?) => _Detail(swatch: value),
      AsyncError(:final error) => _Frame(
        title: 'Swatch',
        child: Center(child: Text('Could not load the swatch: $error')),
      ),
      AsyncData() => const _Frame(
        title: 'Swatch',
        child: Center(child: Text(swatchNotFoundText)),
      ),
      _ => const _Frame(
        title: 'Swatch',
        child: Center(child: CircularProgressIndicator()),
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
  const _Detail({required this.swatch});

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

  Future<void> _openSwap(int index) async {
    final entries = _entries;
    if (index >= entries.length) return;
    final entry = entries[index];
    final id = swatch.id;
    final chosen = await showModalBottomSheet<SwatchCandidate>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Swap ${entry.code} for',
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
              ),
              if (entry.candidates.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No other pencils were matched'),
                ),
              for (final (i, c) in entry.candidates.indexed)
                ListTile(
                  key: ValueKey('swap-candidate-${i + 1}'),
                  leading: _ColourBox(hex: c.hex, size: 40),
                  title: Text('${c.code} ${c.name}'),
                  subtitle: Text('ΔE ${c.deltaE.toStringAsFixed(1)}'),
                  selected: c.code == entry.code,
                  trailing: c.code == entry.code
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(c),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null || chosen.code == entry.code || !mounted) return;
    await _write(() => _repo.swapEntry(id, index, chosen));
  }

  Future<String?> _editNote(String? note) => showDialog<String>(
    context: context,
    builder: (_) => _NoteDialog(initial: note ?? ''),
  );

  @override
  Widget build(BuildContext context) {
    final notOwned = watchNotOwned(ref, swatch);
    final entries = _entries;
    final header = _Header(swatch: swatch, onRematch: _rematch);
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
            key: const ValueKey('swatch-export'),
            tooltip: 'Export',
            icon: const Icon(Icons.ios_share),
            // What the screen shows, including edits still in flight.
            onPressed: () => showExportSheet(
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
          ),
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
                onTap: () => _openSwap(i),
                onAction: (a) => _onAction(i, a),
              ),
            ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.swatch, required this.onRematch});

  final Swatch swatch;
  final VoidCallback onRematch;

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

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (thumbnail != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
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
          const SizedBox(height: 12),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: [
              FilledButton.tonalIcon(
                key: const ValueKey('swatch-rematch'),
                onPressed: canRematch ? onRematch : null,
                icon: const Icon(Icons.autorenew),
                label: const Text('Re-match to my pencils'),
              ),
              if (!sameSystem)
                Text(
                  madeWithText(systemName),
                  key: const ValueKey('made-with'),
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ColourBox extends StatelessWidget {
  const _ColourBox({required this.hex, this.size = 48});

  final String hex;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: colorFromHex(hex),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
  );
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    super.key,
    required this.index,
    required this.count,
    required this.entry,
    required this.notOwned,
    required this.onTap,
    required this.onAction,
  });

  final int index;
  final int count;
  final SwatchEntry entry;
  final bool notOwned;
  final VoidCallback onTap;
  final ValueChanged<_EntryAction> onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Material(
      color: theme.colorScheme.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
          child: Row(
            children: [
              SizedBox(
                width: 56,
                height: 48,
                child: Stack(
                  children: [
                    _ColourBox(hex: entry.hex),
                    if (entry.originalHex case final original?)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Tooltip(
                          message: 'Matched colour $original',
                          child: _ColourBox(hex: original, size: 20),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${entry.code} ${entry.name}',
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
                          NotOwnedBadge(
                            key: ValueKey('entry-not-owned-$index'),
                          ),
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
                    Icons.drag_handle,
                    semanticLabel: 'Drag to reorder',
                  ),
                ),
              ),
            ],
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
