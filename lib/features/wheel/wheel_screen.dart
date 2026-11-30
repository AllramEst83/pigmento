import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/semantics.dart'
    show CustomSemanticsAction, SemanticsService;
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyRepeatEvent, LogicalKeyboardKey;

import '../../core/harmony/harmony_engine.dart' show HarmonyResult, HarmonyType;
import '../../core/matching/matcher.dart';
import '../../core/model/color_system.dart';
import '../../core/model/swatch.dart';
import '../../core/wheel/wheel_layout.dart';
import '../../data/settings/settings_repository.dart';
import '../pencils/collection_providers.dart';
import '../pencils/pencil_tile.dart' show colorFromHex;
import '../swatches/save_swatch_dialog.dart';
import '../swatches/swatch_builders.dart';
import 'harmony_overlay_painter.dart';
import 'wheel_centre.dart';
import 'wheel_controller.dart';
import 'wheel_geometry.dart';
import 'wheel_haptics.dart';
import 'wheel_painter.dart';
import 'wheel_spin.dart';

/// User-facing label of a grouping chip.
String groupingLabel(WheelGrouping grouping) => switch (grouping) {
  WheelGrouping.hueFamily => 'Hue family',
  WheelGrouping.warmCool => 'Warm/cool',
  WheelGrouping.byBox => 'By box',
  WheelGrouping.penOrder => 'Pen order',
  WheelGrouping.ownedMissing => 'Owned/missing',
};

/// User-facing label of a harmony chip; null is None.
String harmonyLabel(HarmonyType? type) => switch (type) {
  null => 'None',
  HarmonyType.complementary => 'Complementary',
  HarmonyType.analogous => 'Analogous',
  HarmonyType.splitComplementary => 'Split',
  HarmonyType.triadic => 'Triadic',
  HarmonyType.tetradic => 'Tetradic',
  HarmonyType.square => 'Square',
  HarmonyType.monochromatic => 'Mono',
};

/// The Wheel tab (home): the owned pencils as a colour wheel with a fixed
/// pointer at 12 o'clock and the selected pencil in the centre.
class WheelScreen extends ConsumerWidget {
  const WheelScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(wheelLayoutProvider)) {
      AsyncValue(:final value?) => _WheelView(layout: value),
      AsyncError(:final error) => Center(
        child: Text('Could not load your pencils: $error'),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _WheelView extends StatelessWidget {
  const _WheelView({required this.layout});

  final WheelLayout layout;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const WheelControls(),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final side = math.min(
                constraints.maxWidth,
                constraints.maxHeight,
              );
              final r = side / 2 - wheelPointerInset;
              final centre = math.max(
                0.0,
                2 * (neutralRingRadius - maxNeutralDot / 2) * r - 12,
              );
              return Center(
                child: SizedBox.square(
                  key: const ValueKey('wheel-square'),
                  dimension: side,
                  child: WheelInteraction(
                    layout: layout,
                    side: side,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: _Rotating(
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: RepaintBoundary(
                                    child: WheelLayer(layout: layout),
                                  ),
                                ),
                                Positioned.fill(
                                  child: RepaintBoundary(
                                    child: HarmonyOverlay(layout: layout),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(painter: _PointerPainter()),
                          ),
                        ),
                        WheelCentre(diameter: centre),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const WheelSaveBar(),
        const _LowChromaLine(),
      ],
    );
  }
}

/// The screen-reader action that adds the selected pencil to the Picks tray.
const addToPicksLabel = 'Add to picks';

/// Under the wheel: "Save harmony" while a harmony is shown, and the Picks
/// tray (removable chips and "Save as swatch") while it holds pencils.
class WheelSaveBar extends ConsumerWidget {
  const WheelSaveBar({super.key});

  Future<void> _saveHarmony(
    BuildContext context,
    WidgetRef ref,
    HarmonyResult result,
  ) {
    final palette = ref.read(activePaletteProvider).value ?? const [];
    return saveSwatch(
      context,
      ref,
      source: SwatchSource.harmony,
      harmonyType: result.type,
      defaultName: defaultSwatchName(
        SwatchSource.harmony,
        DateTime.now(),
        harmonyType: result.type,
      ),
      entries: entriesFromHarmony(result, Matcher(palette)),
    );
  }

  Future<void> _savePicks(
    BuildContext context,
    WidgetRef ref,
    List<ColorItem> picks,
  ) async {
    final palette = ref.read(activePaletteProvider).value ?? const [];
    final notifier = ref.read(wheelPicksProvider.notifier);
    final id = await saveSwatch(
      context,
      ref,
      source: SwatchSource.picks,
      defaultName: defaultSwatchName(SwatchSource.picks, DateTime.now()),
      entries: entriesFromPicks(picks, Matcher(palette)),
    );
    if (id != null) notifier.clear();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(wheelHarmonyProvider);
    final picks = ref.watch(wheelPicksProvider);
    if (result == null && picks.isEmpty) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (result != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                key: const ValueKey('harmony-save'),
                onPressed: () => _saveHarmony(context, ref, result),
                icon: const Icon(Icons.bookmark_add_outlined),
                label: const Text('Save harmony'),
              ),
            ),
          ),
        if (picks.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    key: const ValueKey('picks-tray'),
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final (i, item) in picks.indexed) ...[
                          if (i > 0) const SizedBox(width: 8),
                          InputChip(
                            key: ValueKey('pick-${item.code}'),
                            avatar: CircleAvatar(
                              backgroundColor: colorFromHex(item.hex),
                            ),
                            label: Text(item.code),
                            tooltip: '${item.code} ${item.name}',
                            deleteButtonTooltipMessage: 'Remove ${item.code}',
                            onDeleted: () => ref
                                .read(wheelPicksProvider.notifier)
                                .remove(item.code),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  key: const ValueKey('picks-save'),
                  onPressed: () => _savePicks(context, ref, picks),
                  child: const Text('Save as swatch'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The announcement made when the wheel settles on [item].
String wheelAnnouncement(ColorItem item) => '${item.code} ${item.name}';

/// Goes false when the provider container is disposed.
final _containerAliveProvider = Provider<ValueNotifier<bool>>((ref) {
  final alive = ValueNotifier(true);
  ref.onDispose(() => alive.value = false);
  return alive;
});

/// Gestures, keys, buttons and semantics that turn the wheel.
class WheelInteraction extends ConsumerStatefulWidget {
  const WheelInteraction({
    super.key,
    required this.layout,
    required this.side,
    required this.child,
  });

  final WheelLayout layout;
  final double side;
  final Widget child;

  @override
  ConsumerState<WheelInteraction> createState() => _WheelInteractionState();
}

class _WheelInteractionState extends ConsumerState<WheelInteraction>
    with SingleTickerProviderStateMixin {
  late final WheelSpin _spin;
  final FocusNode _focus = FocusNode(debugLabel: 'wheel');
  bool _focused = false;

  /// Held so the spin can still reset the providers while disposing.
  late final ProviderContainer _container;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    final c = _container;
    final alive = c.read(_containerAliveProvider);
    _spin = WheelSpin(
      vsync: this,
      readLayout: () => c.read(wheelLayoutProvider).value,
      readRotation: () => c.read(wheelRotationProvider),
      writeRotation: (d) => c.read(wheelRotationProvider.notifier).set(d),
      setMoving: (m) => c.read(wheelMovingProvider.notifier).set(m),
      haptics: () =>
          (c.read(hapticsEnabledProvider).value ??
              SettingsRepository.defaultHapticsEnabled)
          ? c.read(wheelHapticsProvider)
          : null,
      reduceMotion: () =>
          mounted && MediaQuery.maybeDisableAnimationsOf(context) == true,
      alive: () => alive.value,
      onSettled: (slot) {
        // Settling on an outer pencil always ends a neutral selection, even
        // when the angle did not change.
        c.read(wheelNeutralSelectionProvider.notifier).clear();
        _announce(slot.item);
      },
    );
  }

  @override
  void dispose() {
    // Leaves the wheel on a stop and not moving if torn down mid-motion.
    _spin.dispose();
    _focus.dispose();
    super.dispose();
  }

  WheelGeometry get _geometry =>
      WheelGeometry(widget.layout, Size.square(widget.side));

  void _announce(ColorItem item) {
    if (!mounted) return;
    SemanticsService.sendAnnouncement(
      View.of(context),
      wheelAnnouncement(item),
      Directionality.of(context),
    );
  }

  void _onTapUp(TapUpDetails details) {
    _focus.requestFocus();
    final dot = _geometry.hitTest(
      details.localPosition,
      ref.read(wheelRotationProvider),
    );
    if (dot == null) {
      _spin.snapToNearest();
      return;
    }
    if (dot.outer) {
      _spin.animateToIndex(widget.layout.outer.indexOf(dot.slot));
      return;
    }
    _spin.snapToNearest(jump: true, silent: true);
    ref.read(wheelNeutralSelectionProvider.notifier).select(dot.slot);
    _announce(dot.slot.item);
  }

  void _onLongPress(LongPressStartDetails details) {
    final dot = _geometry.hitTest(
      details.localPosition,
      ref.read(wheelRotationProvider),
    );
    if (dot != null) _addPick(dot.slot.item);
  }

  /// Adds [item] to the Picks tray, with a tick and an announcement; a
  /// pencil already in the tray is not added twice.
  void _addPick(ColorItem item) {
    if (!ref.read(wheelPicksProvider.notifier).add(item)) return;
    final haptics =
        ref.read(hapticsEnabledProvider).value ??
        SettingsRepository.defaultHapticsEnabled;
    if (haptics) ref.read(wheelHapticsProvider).pickTick();
    if (!mounted) return;
    SemanticsService.sendAnnouncement(
      View.of(context),
      'Added ${wheelAnnouncement(item)} to picks',
      Directionality.of(context),
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _spin.next();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _spin.previous();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    // A layout change stops any motion; the rotation provider then keeps
    // the selection on the same pencil.
    ref.listen(wheelLayoutProvider, (_, _) => _spin.layoutChanged());
    ref.watch(hapticsEnabledProvider);
    final selection = ref.watch(wheelSelectionProvider);
    final layout = widget.layout;
    final canTurn = layout.outer.isNotEmpty;
    final pointer = ref.watch(
      wheelRotationProvider.select(layout.selectedIndex),
    );
    String? valueAt(int by) {
      if (pointer == null) return null;
      final n = layout.outer.length;
      return wheelAnnouncement(layout.outer[(pointer + by) % n].item);
    }

    return Semantics(
      key: const ValueKey('wheel-semantics'),
      container: true,
      label:
          'Colour wheel, ${layout.outer.length} colourful and '
          '${layout.neutrals.length} neutral pencils',
      value: selection == null ? null : wheelAnnouncement(selection.item),
      increasedValue: canTurn ? valueAt(1) : null,
      decreasedValue: canTurn ? valueAt(-1) : null,
      onIncrease: canTurn ? _spin.next : null,
      onDecrease: canTurn ? _spin.previous : null,
      customSemanticsActions: selection == null
          ? null
          : {
              const CustomSemanticsAction(label: addToPicksLabel): () =>
                  _addPick(selection.item),
            },
      child: Focus(
        focusNode: _focus,
        onKeyEvent: _onKey,
        onFocusChange: (f) => setState(() => _focused = f),
        child: Stack(
          children: [
            if (_focused)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    key: const ValueKey('wheel-focus-ring'),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 3,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: GestureDetector(
                key: const ValueKey('wheel-gestures'),
                behavior: HitTestBehavior.opaque,
                dragStartBehavior: DragStartBehavior.down,
                onPanDown: (_) => _spin.touchDown(),
                onPanStart: (d) => _spin.dragStart(d.localPosition, _geometry),
                onPanUpdate: (d) =>
                    _spin.dragUpdate(d.localPosition, _geometry),
                onPanEnd: (d) =>
                    _spin.dragEnd(d.velocity.pixelsPerSecond, _geometry),
                onPanCancel: _spin.touchCancel,
                onTapUp: _onTapUp,
                onLongPressStart: _onLongPress,
                child: widget.child,
              ),
            ),
            if (canTurn) ...[
              Positioned(
                left: 0,
                bottom: 0,
                child: IconButton(
                  key: const ValueKey('wheel-previous'),
                  tooltip: 'Previous pencil',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _spin.previous,
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: IconButton(
                  key: const ValueKey('wheel-next'),
                  tooltip: 'Next pencil',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _spin.next,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Applies the wheel rotation as a transform; its child is never rebuilt or
/// repainted by a rotation change.
class _Rotating extends ConsumerWidget {
  const _Rotating({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final degrees = ref.watch(wheelRotationProvider);
    return Transform.rotate(angle: degrees * math.pi / 180, child: child);
  }
}

/// The harmony overlay. Rebuilt only when the harmony result changes, which
/// never happens mid-motion.
class HarmonyOverlay extends ConsumerWidget {
  const HarmonyOverlay({super.key, required this.layout});

  final WheelLayout layout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(wheelHarmonyProvider);
    final base = ref.watch(wheelHarmonyBaseProvider);
    if (result == null || base == null) return const SizedBox.expand();
    return Semantics(
      container: true,
      label: harmonySemanticsLabel(result, base.item),
      child: CustomPaint(
        painter: HarmonyOverlayPainter(
          result: result,
          baseCode: base.item.code,
          layout: layout,
          color: Theme.of(context).colorScheme.onSurface,
        ),
        size: Size.infinite,
      ),
    );
  }
}

/// What the overlay shows, for screen readers: the harmony and its
/// pencils, flagging slots with no close pencil.
String harmonySemanticsLabel(HarmonyResult result, ColorItem base) {
  final parts = [
    '${base.code} ${base.name}',
    for (final s in result.slots)
      if (s.candidate case final c?)
        '${c.item.code} ${c.item.name}'
            '${s.noClosePencil ? ', no close pencil' : ''}',
  ];
  return '${harmonyLabel(result.type)} harmony: ${parts.join('; ')}';
}

/// The low-chroma warning under the wheel. Always takes its line, so the
/// wheel does not resize when it appears.
class _LowChromaLine extends ConsumerWidget {
  const _LowChromaLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warn = ref.watch(wheelHarmonyProvider)?.lowChromaWarning ?? false;
    return SizedBox(
      height: 40,
      child: Center(
        child: warn
            ? Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    lowChromaWarningText,
                    key: const ValueKey('low-chroma-warning'),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}

/// Shown when the harmony base is near-neutral.
const lowChromaWarningText =
    'This pencil is nearly neutral, so hue harmonies are unreliable. '
    'Try a value-based scheme.';

/// The cached wheel picture. Keeps one [WheelPainter] per layout and theme,
/// so the picture is only re-recorded when either changes.
class WheelLayer extends StatefulWidget {
  const WheelLayer({super.key, required this.layout});

  final WheelLayout layout;

  @override
  State<WheelLayer> createState() => _WheelLayerState();
}

class _WheelLayerState extends State<WheelLayer> {
  WheelPainter? _painter;

  @override
  void dispose() {
    _painter?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = WheelStyle.of(Theme.of(context));
    final old = _painter;
    if (old == null ||
        !identical(old.layout, widget.layout) ||
        old.style != style) {
      _painter = WheelPainter(layout: widget.layout, style: style);
      if (old != null) {
        // The old picture may still be in this frame's layer tree.
        WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      }
    }
    return CustomPaint(painter: _painter, size: Size.infinite);
  }
}

/// The fixed pointer at 12 o'clock.
class _PointerPainter extends CustomPainter {
  const _PointerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    const h = wheelPointerInset;
    final path = Path()
      ..moveTo(x - h * 0.6, 0)
      ..lineTo(x + h * 0.6, 0)
      ..lineTo(x, h)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFF000000),
    );
  }

  @override
  bool shouldRepaint(_PointerPainter oldDelegate) => false;
}

/// Grouping chips, the ring toggle and, for the by-box grouping, box chips.
class WheelControls extends ConsumerWidget {
  const WheelControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final grouping = ref.watch(effectiveWheelGroupingProvider);
    final showAll = ref.watch(showAllProvider);
    final ringMode = ref.watch(wheelRingModeProvider);
    final system = ref.watch(activeSystemProvider).value;
    final box = ref.watch(effectiveWheelBoxProvider);
    final harmonyType = ref.watch(wheelHarmonyTypeProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ChipRow(
          children: [
            for (final g in WheelGrouping.values)
              if (g != WheelGrouping.ownedMissing || showAll)
                ChoiceChip(
                  key: ValueKey('grouping-${g.name}'),
                  label: Text(groupingLabel(g)),
                  selected: g == grouping,
                  onSelected: (_) =>
                      ref.read(wheelGroupingProvider.notifier).set(g),
                ),
          ],
        ),
        if (grouping == WheelGrouping.byBox && system != null)
          _ChipRow(
            children: [
              for (final s in system.sets)
                ChoiceChip(
                  key: ValueKey('box-${s.id}'),
                  label: Text(s.label),
                  selected: s.id == box?.id,
                  onSelected: (_) =>
                      ref.read(wheelBoxProvider.notifier).set(s.id),
                ),
            ],
          ),
        _ChipRow(
          children: [
            for (final t in <HarmonyType?>[null, ...HarmonyType.values])
              ChoiceChip(
                key: ValueKey('harmony-${t?.name ?? 'none'}'),
                label: Text(harmonyLabel(t)),
                selected: t == harmonyType,
                onSelected: (_) =>
                    ref.read(wheelHarmonyTypeProvider.notifier).set(t),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: SegmentedButton<RingMode>(
            segments: const [
              ButtonSegment(value: RingMode.hue, label: Text('Hue rings')),
              ButtonSegment(value: RingMode.value, label: Text('Value rings')),
            ],
            selected: {ringMode},
            showSelectedIcon: false,
            onSelectionChanged: (s) =>
                ref.read(wheelRingModeProvider.notifier).set(s.single),
          ),
        ),
      ],
    );
  }
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          for (final (i, c) in children.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            c,
          ],
        ],
      ),
    );
  }
}
