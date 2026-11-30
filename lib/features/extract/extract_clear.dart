import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'extract_controller.dart';

/// Snackbar text after the extract is cleared.
const String clearedMessage = 'Photo cleared';

/// Clears the photo, its colours and matches, returning Extract to its
/// empty state. A snackbar offers Undo; saved swatches are never touched.
class ExtractClearButton extends ConsumerWidget {
  const ExtractClearButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasPhoto = ref.watch(
      extractControllerProvider.select((s) => s.photo != null),
    );
    return IconButton(
      key: const ValueKey('extract-clear'),
      tooltip: 'Clear photo',
      onPressed: hasPhoto ? () => clear(context, ref) : null,
      icon: const Icon(Icons.delete_sweep_outlined),
    );
  }

  static void clear(BuildContext context, WidgetRef ref) {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(extractControllerProvider.notifier);
    final id = controller.clear();
    if (id == null) return;
    messenger.hideCurrentSnackBar();
    messenger
        .showSnackBar(
          SnackBar(
            content: const Text(clearedMessage),
            // Times out like the app's other Undo snackbars.
            persist: false,
            action: SnackBarAction(
              label: 'Undo',
              onPressed: controller.undoClear,
            ),
          ),
        )
        .closed
        .then((reason) {
          if (reason != SnackBarClosedReason.action) {
            controller.discardClear(id);
          }
        });
  }
}
