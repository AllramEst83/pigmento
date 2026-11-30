import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/breakpoints.dart';
import 'extract_clear.dart';
import 'extract_controller.dart';
import 'extract_controls.dart';
import 'extract_save.dart';
import 'photo_view.dart';
import 'swatch_strip.dart';
import 'value_study_view.dart';

/// Width of the controls panel on medium and expanded widths.
const double controlsPanelWidth = 320;

/// Height of the compact controls sheet, as a fraction of the screen.
const double controlsSheetSize = 0.8;

/// Height of the horizontal swatch strip.
const double stripHeight = swatchHeight + 16;

/// The Extract tab: pick a photo, see its colours matched to owned pencils
/// and tune the result.
class ExtractScreen extends ConsumerStatefulWidget {
  const ExtractScreen({super.key});

  @override
  ConsumerState<ExtractScreen> createState() => _ExtractScreenState();
}

class _ExtractScreenState extends ConsumerState<ExtractScreen> {
  @override
  void initState() {
    super.initState();
    // Reopen the last extract (a no-op after the first time).
    ref.read(extractControllerProvider.notifier).restore();
  }

  void _onTap(TapOutcome outcome) {
    if (outcome == TapOutcome.overLimit) {
      showExtractSnackBar(context, overLimitMessage);
    }
  }

  /// Opens the controls as a modal sheet on the root navigator, so its
  /// barrier also covers the app bar: a tap anywhere above the sheet closes
  /// it. The whole sheet is draggable: dragging down while its content is
  /// scrolled to the top (or flinging down) closes it.
  void _openControls() => showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: controlsSheetSize,
      maxChildSize: controlsSheetSize,
      minChildSize: 0,
      snap: true,
      builder: (_, scrollController) =>
          ExtractControls(inSheet: true, scrollController: scrollController),
    ),
  );

  @override
  Widget build(BuildContext context) {
    ref.listen(extractControllerProvider.select((s) => s.extractFailures), (
      previous,
      next,
    ) {
      if (next > (previous ?? 0)) {
        showExtractSnackBar(context, extractFailedMessage);
      }
    });
    final hasPhoto = ref.watch(
      extractControllerProvider.select((s) => s.photo != null || s.busy),
    );
    if (!hasPhoto) return const _EmptyState();

    final windowClass = windowClassForWidth(MediaQuery.sizeOf(context).width);
    final photo = PhotoView(onTapOutcome: _onTap);
    switch (windowClass) {
      case WindowClass.compact:
        return Column(
          children: [
            Expanded(child: photo),
            const SizedBox(height: stripHeight, child: _Strip()),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const ExtractClearButton(),
                  const SizedBox(width: 4),
                  const ExtractSaveButton(),
                  const SizedBox(width: 12),
                  FilledButton.tonalIcon(
                    key: const ValueKey('controls-button'),
                    onPressed: _openControls,
                    icon: const Icon(Icons.tune),
                    label: const Text('Controls'),
                  ),
                ],
              ),
            ),
          ],
        );
      case WindowClass.medium:
        return Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  Expanded(child: photo),
                  const SizedBox(height: stripHeight, child: _Strip()),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ExtractClearButton(),
                        SizedBox(width: 4),
                        ExtractSaveButton(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const VerticalDivider(width: 1),
            const SizedBox(width: controlsPanelWidth, child: ExtractControls()),
          ],
        );
      case WindowClass.expanded:
        return Row(
          children: [
            const SizedBox(width: controlsPanelWidth, child: ExtractControls()),
            const VerticalDivider(width: 1),
            Expanded(child: photo),
            const VerticalDivider(width: 1),
            const SizedBox(
              width: swatchWidth + 16,
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: ExtractSaveButton(),
                  ),
                  ExtractClearButton(),
                  Expanded(child: _Strip(axis: Axis.vertical)),
                ],
              ),
            ),
          ],
        );
    }
  }
}

/// The swatch strip, or the value study's bands while the study is on.
class _Strip extends ConsumerWidget {
  const _Strip({this.axis = Axis.horizontal});

  final Axis axis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final study = ref.watch(
      extractControllerProvider.select(
        (s) => s.settings.valueStudy && s.photo != null,
      ),
    );
    return study ? ValueBandStrip(axis: axis) : SwatchStrip(axis: axis);
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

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
              Icons.colorize_outlined,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'Match a photo to your pencils',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const PhotoButtons(),
          ],
        ),
      ),
    );
  }
}
