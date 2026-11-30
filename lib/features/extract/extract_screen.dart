import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/breakpoints.dart';
import '../../ui/components/empty_state.dart';
import '../../ui/tokens/pigmento_tokens.dart';
import 'extract_clear.dart';
import 'extract_controller.dart';
import 'extract_controls.dart';
import 'extract_save.dart';
import 'photo_source.dart';
import 'photo_view.dart';
import 'swatch_strip.dart';
import 'value_study_view.dart';

/// Width of the controls panel on medium and expanded widths.
const double controlsPanelWidth = 320;

/// Height of the compact controls sheet's peek header.
const double controlsPeekHeight = 64;

/// The compact sheet's open sizes, as fractions of the screen.
const double controlsHalfSize = 0.5;
const double controlsSheetSize = 0.9;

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
  final DraggableScrollableController _sheet = DraggableScrollableController();

  @override
  void initState() {
    super.initState();
    // Reopen the last extract (a no-op after the first time).
    ref.read(extractControllerProvider.notifier).restore();
  }

  @override
  void dispose() {
    _sheet.dispose();
    super.dispose();
  }

  void _onTap(TapOutcome outcome) {
    if (outcome == TapOutcome.overLimit) {
      showExtractSnackBar(context, overLimitMessage);
    }
  }

  /// Moves the compact sheet to [size] (a fraction of the screen).
  void _sheetTo(double size) {
    if (!_sheet.isAttached) return;
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      _sheet.jumpTo(size);
    } else {
      _sheet.animateTo(size, duration: Motion.medium, curve: Easings.standard);
    }
  }

  /// After a drag on the peek header: a fling goes the way it was thrown,
  /// otherwise the sheet settles on the nearest stop.
  void _snapSheet(double peek, double velocity) {
    if (!_sheet.isAttached) return;
    final stops = [peek, controlsHalfSize, controlsSheetSize];
    final size = _sheet.size;
    double target;
    if (velocity > 400) {
      target = stops.lastWhere((s) => s < size - 0.01, orElse: () => peek);
    } else if (velocity < -400) {
      target = stops.firstWhere(
        (s) => s > size + 0.01,
        orElse: () => controlsSheetSize,
      );
    } else {
      target = stops.reduce(
        (a, b) => (a - size).abs() <= (b - size).abs() ? a : b,
      );
    }
    _sheetTo(target);
  }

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
    if (!hasPhoto) {
      final denied = ref.watch(photoAccessDeniedProvider);
      return denied == null
          ? const _EmptyState()
          : _AccessDeniedState(origin: denied);
    }

    final windowClass = windowClassForWidth(MediaQuery.sizeOf(context).width);
    final photo = PhotoView(onTapOutcome: _onTap);
    switch (windowClass) {
      case WindowClass.compact:
        return LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight;
            final peek = (controlsPeekHeight / height).clamp(0.05, 0.3);
            return Stack(
              children: [
                Column(
                  children: [
                    SizedBox(height: height * 0.45, child: photo),
                    const _QuickChips(),
                    const Expanded(child: _Strip(axis: Axis.vertical)),
                    SizedBox(height: controlsPeekHeight),
                  ],
                ),
                DraggableScrollableSheet(
                  key: const ValueKey('controls-sheet'),
                  controller: _sheet,
                  initialChildSize: peek,
                  minChildSize: peek,
                  maxChildSize: controlsSheetSize,
                  snap: true,
                  snapSizes: [peek, controlsHalfSize, controlsSheetSize],
                  builder: (context, scrollController) => _SheetSurface(
                    child: Column(
                      children: [
                        // Pinned: dragging it moves the sheet.
                        GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onVerticalDragUpdate: (d) {
                            if (!_sheet.isAttached) return;
                            _sheet.jumpTo(
                              (_sheet.size - d.delta.dy / height).clamp(
                                peek,
                                controlsSheetSize,
                              ),
                            );
                          },
                          onVerticalDragEnd: (d) =>
                              _snapSheet(peek, d.velocity.pixelsPerSecond.dy),
                          child: _PeekHeader(
                            onTap: () => _sheetTo(
                              _sheet.isAttached && _sheet.size > peek + 0.01
                                  ? peek
                                  : controlsHalfSize,
                            ),
                          ),
                        ),
                        Expanded(
                          child: ExtractControls(
                            inSheet: true,
                            scrollController: scrollController,
                            onArmNeutralSpot: () => _sheetTo(peek),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      case WindowClass.medium:
        return Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  Expanded(child: photo),
                  const Expanded(child: _Strip(axis: Axis.vertical)),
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
            const SizedBox(
              width: controlsPanelWidth,
              child: _SidePanel(edge: AxisDirection.left),
            ),
          ],
        );
      case WindowClass.expanded:
        return Row(
          children: [
            const SizedBox(
              width: controlsPanelWidth,
              child: _SidePanel(edge: AxisDirection.right),
            ),
            Expanded(child: photo),
            SizedBox(
              width: swatchWidth + 16,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                ),
                child: const Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: ExtractSaveButton(),
                    ),
                    ExtractClearButton(),
                    Expanded(child: _Strip(axis: Axis.vertical, cards: true)),
                  ],
                ),
              ),
            ),
          ],
        );
    }
  }
}

/// The controls as a side panel: `surface-container-low` with a hairline
/// on the side facing the photo.
class _SidePanel extends StatelessWidget {
  const _SidePanel({required this.edge});

  final AxisDirection edge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final side = BorderSide(color: scheme.outlineVariant);
    // A Material, so list tiles and ink paint on the panel colour.
    return Material(
      color: scheme.surfaceContainerLow,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            left: edge == AxisDirection.left ? side : BorderSide.none,
            right: edge == AxisDirection.right ? side : BorderSide.none,
          ),
        ),
        child: const ExtractControls(),
      ),
    );
  }
}

/// The compact sheet's surface: `surface-container`, large top radius, a
/// shadow only because it floats.
class _SheetSurface extends StatelessWidget {
  const _SheetSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      elevation: 1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg)),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// The sheet's peek: a drag handle, the current settings in one line, and
/// Clear and Save. Tapping it opens or closes the sheet.
class _PeekHeader extends ConsumerWidget {
  const _PeekHeader({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(
      extractControllerProvider.select((s) => s.settings),
    );
    final theme = Theme.of(context);
    final summary =
        '${settings.count} colours · ${modeLabel(settings.mode)} · '
        '${moodLabel(settings.mood)}';
    return SizedBox(
      height: controlsPeekHeight,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Controls: $summary',
              excludeSemantics: true,
              child: InkWell(
                key: const ValueKey('controls-button'),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.only(left: Space.s4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 32,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.outline,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.tune, size: Sizes.iconSm),
                          const SizedBox(width: Space.s2),
                          Flexible(
                            child: Text(
                              summary,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge,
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
          const ExtractClearButton(),
          const ExtractSaveButton(),
          const SizedBox(width: Space.s2),
        ],
      ),
    );
  }
}

/// Quick toggles over the match list: Value check and Value study.
class _QuickChips extends ConsumerWidget {
  const _QuickChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(
      extractControllerProvider.select((s) => s.settings),
    );
    final controller = ref.read(extractControllerProvider.notifier);
    return SingleChildScrollView(
      key: const ValueKey('extract-quick-chips'),
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          FilterChip(
            key: const ValueKey('quick-value-check'),
            avatar: const Icon(Icons.contrast, size: Sizes.iconSm),
            label: const Text('Value check'),
            selected: settings.valueCheck,
            onSelected: controller.setValueCheck,
          ),
          const SizedBox(width: 8),
          FilterChip(
            key: const ValueKey('quick-value-study'),
            avatar: const Icon(Icons.layers_outlined, size: Sizes.iconSm),
            label: const Text('Value study'),
            selected: settings.valueStudy,
            onSelected: controller.setValueStudy,
          ),
        ],
      ),
    );
  }
}

/// The matches (a [MatchList], or strip cards on expanded), or the value
/// study's bands while the study is on.
class _Strip extends ConsumerWidget {
  const _Strip({this.axis = Axis.horizontal, this.cards = false});

  final Axis axis;
  final bool cards;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final study = ref.watch(
      extractControllerProvider.select(
        (s) => s.settings.valueStudy && s.photo != null,
      ),
    );
    if (study) return ValueBandStrip(axis: axis);
    return cards ? SwatchStrip(axis: axis) : const MatchList();
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icon(Icons.photo_camera_outlined),
      title: 'Match a photo to your pencils',
      body: 'Take or choose a reference photo.',
      actions: [PhotoButtons()],
    );
  }
}

/// Android denied the camera or photos: say so, and offer settings and the
/// gallery.
class _AccessDeniedState extends ConsumerWidget {
  const _AccessDeniedState({required this.origin});

  final PhotoOrigin origin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return EmptyState(
      key: const ValueKey('access-denied'),
      icon: const Icon(Icons.photo_camera_outlined),
      title: accessDeniedTitle(origin),
      body: accessDeniedBody,
      isError: true,
      actions: [
        const FilledButton(
          onPressed: openAppSettings,
          child: Text('Open settings'),
        ),
        OutlinedButton(
          onPressed: () => pickPhoto(context, ref, PhotoOrigin.gallery),
          child: const Text('Choose from gallery'),
        ),
      ],
    );
  }
}
