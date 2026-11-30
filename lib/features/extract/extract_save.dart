import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/model/swatch.dart';
import '../swatches/save_swatch_dialog.dart';
import '../swatches/swatch_builders.dart';
import 'extract_controller.dart';
import 'thumbnail.dart';

/// Saves the swatch strip as a photo swatch with its own thumbnail.
/// Disabled while the strip is empty or the value study shows.
class ExtractSaveButton extends ConsumerWidget {
  const ExtractSaveButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = entriesFromExtract(ref.watch(extractViewProvider));
    final busy = ref.watch(extractControllerProvider.select((s) => s.busy));
    // A value study is never saved; Save returns with the swatch strip.
    final study = ref.watch(
      extractControllerProvider.select((s) => s.settings.valueStudy),
    );
    return FilledButton.icon(
      key: const ValueKey('extract-save'),
      onPressed: entries.isEmpty || busy || study
          ? null
          : () => save(context, ref),
      icon: const Icon(Icons.bookmark_add_outlined),
      label: const Text('Save'),
    );
  }

  static Future<void> save(BuildContext context, WidgetRef ref) {
    final entries = entriesFromExtract(ref.read(extractViewProvider));
    final display = ref.read(extractControllerProvider).photo?.display;
    // Start encoding now, while the photo is certainly alive.
    final thumbnail = display == null
        ? null
        : ref.read(thumbnailEncoderProvider)(display);
    return saveSwatch(
      context,
      ref,
      source: SwatchSource.photo,
      defaultName: defaultSwatchName(SwatchSource.photo, DateTime.now()),
      entries: entries,
      thumbnail: thumbnail,
    );
  }
}
