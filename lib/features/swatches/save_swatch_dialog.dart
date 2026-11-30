import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/harmony/harmony_engine.dart' show HarmonyType;
import '../../core/model/swatch.dart';
import '../../data/swatches/swatch_repository.dart';
import '../../ui/tokens/pigmento_tokens.dart';
import '../pencils/collection_providers.dart';
import 'swatch_card.dart' show SwatchColorStrip;

/// Snackbar text when a swatch could not be stored.
const String saveFailedMessage = "Couldn't save the swatch";

/// Asks for a swatch name, prefilled with [initialName]. Returns the trimmed
/// name, or null when cancelled. Save is disabled while the name is blank.
Future<String?> showSwatchNameDialog(
  BuildContext context, {
  required String initialName,
  String title = 'Save swatch',
  String action = 'Save',
  List<SwatchEntry>? entries,
}) => showDialog<String>(
  context: context,
  builder: (_) => _NameDialog(
    initialName: initialName,
    title: title,
    action: action,
    entries: entries,
  ),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.initialName,
    required this.title,
    required this.action,
    this.entries,
  });

  final String initialName;
  final String title;
  final String action;

  /// The colours being saved, previewed above the name.
  final List<SwatchEntry>? entries;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialName)
        ..selection = TextSelection(
          baseOffset: 0,
          extentOffset: widget.initialName.length,
        );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _valid => _controller.text.trim().isNotEmpty;

  void _submit() {
    if (_valid) Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.entries case final entries? when entries.isNotEmpty) ...[
            ExcludeSemantics(
              child: ClipRRect(
                key: const ValueKey('save-strip-preview'),
                borderRadius: BorderRadius.circular(Radii.sm),
                child: SizedBox(
                  height: 32,
                  child: SwatchColorStrip(entries: entries),
                ),
              ),
            ),
            const SizedBox(height: Space.s4),
          ],
          TextField(
            key: const ValueKey('swatch-name-field'),
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Name'),
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('swatch-name-save'),
          onPressed: _valid ? _submit : null,
          child: Text(widget.action),
        ),
      ],
    );
  }
}

/// Names and stores a new swatch of [entries] in the active system, then
/// confirms with a snackbar that can open it. [thumbnail] (photo swatches)
/// is awaited only once the user has confirmed the name.
///
/// Returns the new swatch's id, or null when cancelled or it failed.
Future<int?> saveSwatch(
  BuildContext context,
  WidgetRef ref, {
  required SwatchSource source,
  required String defaultName,
  required List<SwatchEntry> entries,
  HarmonyType? harmonyType,
  Future<Uint8List?>? thumbnail,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.maybeOf(context);
  final repo = ref.read(swatchRepositoryProvider);
  // A failed thumbnail only means no thumbnail; handled at once so it is
  // never unhandled when the dialog is cancelled.
  final safeThumbnail = thumbnail?.then<Uint8List?>(
    (b) => b,
    onError: (Object _) => null,
  );
  final systemId = ref.read(activeSystemProvider).value?.id;
  if (systemId == null) {
    showSaveFailed(messenger);
    return null;
  }
  final name = await showSwatchNameDialog(
    context,
    initialName: defaultName,
    entries: entries,
  );
  if (name == null) return null;
  try {
    final bytes = await safeThumbnail;
    final id = await repo.create(
      name: name,
      systemId: systemId,
      source: source,
      harmonyType: harmonyType,
      entries: entries,
      thumbnail: bytes,
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Saved “$name”'),
          persist: false,
          action: router == null
              ? null
              : SnackBarAction(
                  label: 'View',
                  onPressed: () => router.go(AppRoutes.swatch(id)),
                ),
        ),
      );
    return id;
  } on Object {
    showSaveFailed(messenger);
    return null;
  }
}

/// Shows [saveFailedMessage].
void showSaveFailed(ScaffoldMessengerState messenger) => messenger
  ..hideCurrentSnackBar()
  ..showSnackBar(const SnackBar(content: Text(saveFailedMessage)));
