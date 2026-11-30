import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/semantics.dart'
    show CustomSemanticsAction, SemanticsService;
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyRepeatEvent, LogicalKeyboardKey;

import '../../core/harmony/harmony_engine.dart'
    show HarmonyResult, HarmonySlot, HarmonyType;
import '../../core/matching/matcher.dart';
import '../../core/model/color_system.dart';
import '../../core/model/swatch.dart';
import '../../core/wheel/wheel_layout.dart';
import '../../data/settings/settings_repository.dart';
import '../../ui/breakpoints.dart';
import '../../ui/components/controls_panel.dart';
import '../../ui/components/empty_state.dart';
import '../../ui/components/harmony_slot_card.dart';
import '../../ui/components/notice_banner.dart';
import '../../ui/components/pencil_swatch.dart';
import '../../ui/context_ext.dart';
import '../../ui/tokens/pigmento_tokens.dart';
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

/// The Wheel tab (home): the owned pencils as a polar chart with a fixed
/// pointer at 12 o'clock and the selected pencil in the upright readout.
class WheelScreen extends ConsumerWidget {
  const WheelScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(wheelLayoutProvider)) {
      AsyncValue(:final value?) => _WheelView(layout: value),
      AsyncError(:final error) => EmptyState.error(
        title: 'Could not load your pencils',
        error: error,
        onRetry: () => ref.invalidate(wheelLayoutProvider),
      ),
      _ => const SkeletonList(label: 'Loading your pencils…'),
    };
  }
}

class _WheelView extends StatelessWidget {
  const _WheelView({required this.layout});

  final WheelLayout layout;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wheel = Expanded(child: WheelSquare(layout: layout));
        switch (windowClassForWidth(constraints.maxWidth)) {
          case WindowClass.compact:
            return Column(
              children: [
                const WheelControls(),
                wheel,
                const WheelRingToggle(),
                const WheelHarmonyPicker(),
                const WheelHarmonySlots(),
                const _LowChromaLine(),
                const WheelSaveBar(),
              ],
            );
          case WindowClass.medium:
            return Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const WheelControls(),
                      wheel,
                      const WheelRingToggle(),
                    ],
                  ),
                ),
                const SizedBox(
                  width: Sizes.sidePanel,
                  child: ControlsPanel(
                    key: ValueKey('wheel-side-panel'),
                    sections: [
                      ControlsSection(
                        title: 'Harmony',
                        child: WheelHarmonyPicker(wrap: true),
                      ),
                      WheelHarmonySlots(wrap: true),
                      _LowChromaLine(),
                      WheelSaveBar(),
                    ],
                  ),
                ),
              ],
            );
          case WindowClass.expanded:
            return Row(
              children: [
                const SizedBox(
                  width: Sizes.sidePanel,
                  child: ControlsPanel(
                    key: ValueKey('wheel-controls-panel'),
                    edge: AxisDirection.right,
                    sections: [
                      ControlsSection(
                        title: 'Grouping',
                        child: WheelControls(wrap: true),
                      ),
                      ControlsSection(title: 'Rings', child: WheelRingToggle()),
                      ControlsSection(
                        title: 'Harmony',
                        child: WheelHarmonyPicker(wrap: true),
                      ),
                    ],
                  ),
                ),
                Expanded(child: Column(children: [wheel])),
                SizedBox(
                  width: Sizes.stripPanel,
                  child: Material(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                      child: ListView(
                        key: const ValueKey('wheel-slots-strip'),
                        padding: const EdgeInsets.all(Space.s2),
                        children: const [
                          WheelHarmonySlots(vertical: true),
                          _LowChromaLine(),
                          WheelSaveBar(vertical: true),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
        }
      },
    );
  }
}

/// The wheel itself: square, sized to its pane, with the static chrome
/// under and over the rotating bars.
class WheelSquare extends StatelessWidget {
  const WheelSquare({super.key, required this.layout});

  final WheelLayout layout;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.min(constraints.maxWidth, constraints.maxHeight);
        final r = side / 2 - wheelPointerInset;
        final centre = math.max(0.0, 2 * readoutRadius * r);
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
                    child: IgnorePointer(
                      child: _WheelChrome(layout: layout, foreground: false),
                    ),
                  ),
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
                  Positioned.fill(
                    child: IgnorePointer(
                      child: _WheelChrome(layout: layout, foreground: true),
                    ),
                  ),
                  WheelCentre(diameter: centre),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The upright chrome: rings, labels, neutral arcs and readout disc under
/// the bars; pointer and selection ring over them.
class _WheelChrome extends ConsumerWidget {
  const _WheelChrome({required this.layout, required this.foreground});

  final WheelLayout layout;
  final bool foreground;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = WheelStyle.of(Theme.of(context));
    final ringMode = ref.watch(wheelRingModeProvider);
    if (!foreground) {
      return RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: WheelChromePainter(
            layout: layout,
            style: style,
            ringMode: ringMode,
          ),
        ),
      );
    }
    final moving = ref.watch(wheelMovingProvider);
    final neutral = ref.watch(wheelNeutralSelectionProvider);
    int? outer;
    var rotation = 0.0;
    if (!moving && neutral == null) {
      rotation = ref.watch(wheelRotationProvider);
      outer = layout.selectedIndex(rotation);
    }
    final neutralIndex = neutral == null
        ? null
        : layout.neutrals.indexOf(neutral);
    return CustomPaint(
      key: const ValueKey('wheel-chrome-foreground'),
      size: Size.infinite,
      painter: WheelChromePainter(
        layout: layout,
        style: style,
        ringMode: ringMode,
        foreground: true,
        selectedOuter: outer,
        selectedNeutral: neutralIndex == -1 ? null : neutralIndex,
        rotation: rotation,
      ),
    );
  }
}

/// The screen-reader action that adds the selected pencil to the Picks tray.
const addToPicksLabel = 'Add to picks';

/// Under the wheel: "Save harmony" while a harmony is shown, and the Picks
/// tray (removable chips and "Save as swatch") while it holds pencils.
class WheelSaveBar extends ConsumerWidget {
  const WheelSaveBar({super.key, this.vertical = false});

  /// Stacks the picks and buttons for the narrow expanded strip.
  final bool vertical;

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
    if (vertical) return _vertical(context, ref, result, picks);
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
                          _pickChip(ref, item),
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

extension on WheelSaveBar {
  Widget _pickChip(WidgetRef ref, ColorItem item) => InputChip(
    key: ValueKey('pick-${item.code}'),
    avatar: PencilSwatch(color: colorFromHex(item.hex), size: Sizes.swatchXs),
    label: Text(item.code),
    tooltip: '${item.code} ${item.name}',
    deleteButtonTooltipMessage: 'Remove ${item.code}',
    onDeleted: () => ref.read(wheelPicksProvider.notifier).remove(item.code),
  );

  Widget _vertical(
    BuildContext context,
    WidgetRef ref,
    HarmonyResult? result,
    List<ColorItem> picks,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (result != null)
          TextButton.icon(
            key: const ValueKey('harmony-save'),
            onPressed: () => _saveHarmony(context, ref, result),
            icon: const Icon(Icons.bookmark_add_outlined),
            label: const Text('Save harmony'),
          ),
        if (picks.isNotEmpty) ...[
          const SizedBox(height: Space.s2),
          Wrap(
            key: const ValueKey('picks-tray'),
            spacing: Space.s1,
            runSpacing: Space.s1,
            children: [for (final item in picks) _pickChip(ref, item)],
          ),
          const SizedBox(height: Space.s2),
          FilledButton.tonal(
            key: const ValueKey('picks-save'),
            onPressed: () => _savePicks(context, ref, picks),
            child: const Text('Save as swatch'),
          ),
        ],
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
    final target = switch (event.logicalKey) {
      LogicalKeyboardKey.pageDown => familyStep(widget.layout, _pointer, 1),
      LogicalKeyboardKey.pageUp => familyStep(widget.layout, _pointer, -1),
      LogicalKeyboardKey.home => firstPenIndex(widget.layout),
      _ => null,
    };
    if (target == null) return KeyEventResult.ignored;
    _spin.animateToIndex(target);
    return KeyEventResult.handled;
  }

  int? get _pointer =>
      widget.layout.selectedIndex(ref.read(wheelRotationProvider));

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
                        color: context.pigmento.focusRing,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(Radii.lg),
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
    final p = context.pigmento;
    return Semantics(
      container: true,
      label: harmonySemanticsLabel(result, base.item),
      child: CustomPaint(
        painter: HarmonyOverlayPainter(
          result: result,
          baseCode: base.item.code,
          layout: layout,
          style: OverlayStyle(
            stroke: p.overlayStroke,
            fill: p.overlayFill,
            ring: Theme.of(context).colorScheme.onSurface,
            baseRing: p.wheelPointer,
            noClose: p.gradeFar,
          ),
          // Neutrals do not turn: they are placed for the rotation the
          // harmony is shown at. The harmony changes whenever the base does.
          rotation: ref.read(wheelRotationProvider),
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

/// The low-chroma warning under the slots: a warning banner while the
/// harmony base is nearly neutral.
class _LowChromaLine extends ConsumerWidget {
  const _LowChromaLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warn = ref.watch(wheelHarmonyProvider)?.lowChromaWarning ?? false;
    if (!warn) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.s4,
        vertical: Space.s1,
      ),
      child: Semantics(
        liveRegion: true,
        child: NoticeBanner(
          key: const ValueKey('low-chroma-warning'),
          kind: NoticeKind.warning,
          body: lowChromaWarningText,
        ),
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

/// Grouping chips and, for the by-box grouping, box chips.
class WheelControls extends ConsumerWidget {
  const WheelControls({super.key, this.wrap = false});

  /// Wraps the chips (side panel) instead of scrolling them sideways.
  final bool wrap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final grouping = ref.watch(effectiveWheelGroupingProvider);
    final showAll = ref.watch(showAllProvider);
    final system = ref.watch(activeSystemProvider).value;
    final box = ref.watch(effectiveWheelBoxProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ChipRow(
          wrap: wrap,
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
            wrap: wrap,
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
      ],
    );
  }
}

/// Hue rings / Value rings.
class WheelRingToggle extends ConsumerWidget {
  const WheelRingToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ringMode = ref.watch(wheelRingModeProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 4),
      child: SegmentedButton<RingMode>(
        segments: const [
          ButtonSegment(value: RingMode.hue, label: Text('Hue rings')),
          ButtonSegment(value: RingMode.value, label: Text('Value rings')),
        ],
        selected: {ringMode},
        showSelectedIcon: false,
        onSelectionChanged: (s) {
          _click(ref);
          ref.read(wheelRingModeProvider.notifier).set(s.single);
        },
      ),
    );
  }
}

/// A selection click for slider steps and segment changes, when haptics are
/// on.
void _click(WidgetRef ref) {
  final on =
      ref.read(hapticsEnabledProvider).value ??
      SettingsRepository.defaultHapticsEnabled;
  if (on) ref.read(wheelHapticsProvider).slotTick();
}

/// The harmony chips, with the analogous-spread or mono-steps slider under
/// them when that harmony is chosen.
class WheelHarmonyPicker extends ConsumerWidget {
  const WheelHarmonyPicker({super.key, this.wrap = false});

  final bool wrap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = ref.watch(wheelHarmonyTypeProvider);
    final spread = ref.watch(wheelAnalogousSpreadProvider);
    final steps = ref.watch(wheelMonoStepsProvider);
    final text = Theme.of(context).textTheme;
    Widget slider({
      required Key key,
      required String label,
      required String value,
      required double current,
      required double min,
      required double max,
      required int divisions,
      required ValueChanged<double> onChanged,
    }) => Padding(
      padding: EdgeInsets.symmetric(horizontal: wrap ? 0 : Space.s4),
      child: Row(
        children: [
          Text(label, style: text.labelMedium),
          Expanded(
            child: Slider(
              key: key,
              value: current,
              min: min,
              max: max,
              divisions: divisions,
              label: value,
              semanticFormatterCallback: (_) => value,
              onChanged: onChanged,
            ),
          ),
          SizedBox(width: 40, child: Text(value, textAlign: TextAlign.end)),
        ],
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ChipRow(
          wrap: wrap,
          children: [
            for (final t in <HarmonyType?>[null, ...HarmonyType.values])
              ChoiceChip(
                key: ValueKey('harmony-${t?.name ?? 'none'}'),
                label: Text(harmonyLabel(t)),
                selected: t == type,
                onSelected: (_) =>
                    ref.read(wheelHarmonyTypeProvider.notifier).set(t),
              ),
          ],
        ),
        if (type == HarmonyType.analogous)
          slider(
            key: const ValueKey('analogous-spread'),
            label: 'Spread',
            value: '${spread.round()}°',
            current: spread,
            min: 15,
            max: 45,
            divisions: 6,
            onChanged: (v) {
              if (v.round() == spread.round()) return;
              _click(ref);
              ref.read(wheelAnalogousSpreadProvider.notifier).set(v);
            },
          ),
        if (type == HarmonyType.monochromatic)
          slider(
            key: const ValueKey('mono-steps'),
            label: 'Steps',
            value: '$steps',
            current: steps.toDouble(),
            min: 3,
            max: 5,
            divisions: 2,
            onChanged: (v) {
              if (v.round() == steps) return;
              _click(ref);
              ref.read(wheelMonoStepsProvider.notifier).set(v.round());
            },
          ),
      ],
    );
  }
}

/// The role overline of a harmony slot: BASE, +60°, −30°, or L 72 for a
/// monochromatic step.
String harmonySlotRole(HarmonyType type, HarmonySlot slot) {
  if (type == HarmonyType.monochromatic) {
    return 'L ${(slot.targetOkLch.l * 100).round()}';
  }
  final o = slot.offset.round();
  return o >= 0 ? '+$o°' : '−${-o}°';
}

/// The harmony's pencils as cards: the base, then each slot. Tap turns the
/// pencil to the pointer; press and hold adds it to the picks.
class WheelHarmonySlots extends ConsumerWidget {
  const WheelHarmonySlots({
    super.key,
    this.wrap = false,
    this.vertical = false,
  });

  final bool wrap;
  final bool vertical;

  void _pick(WidgetRef ref, ColorItem item) {
    if (!ref.read(wheelPicksProvider.notifier).add(item)) return;
    final on =
        ref.read(hapticsEnabledProvider).value ??
        SettingsRepository.defaultHapticsEnabled;
    if (on) ref.read(wheelHapticsProvider).pickTick();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(wheelHarmonyProvider);
    final base = ref.watch(wheelHarmonyBaseProvider);
    if (result == null || base == null) return const SizedBox.shrink();
    final cards = <Widget>[
      HarmonySlotCard(
        key: const ValueKey('harmony-slot-base'),
        role: 'BASE',
        color: colorFromHex(base.item.hex),
        code: base.item.code,
        name: base.item.name,
        onLongPress: () => _pick(ref, base.item),
      ),
      for (final (i, slot) in result.slots.indexed)
        if (slot.candidate case final c?)
          HarmonySlotCard(
            key: ValueKey('harmony-slot-$i'),
            role: harmonySlotRole(result.type, slot),
            color: colorFromHex(c.item.hex),
            code: c.item.code,
            name: c.item.name,
            deltaE: c.deltaE,
            noClose: slot.noClosePencil,
            onTap: () => ref
                .read(wheelRotationProvider.notifier)
                .selectPencil(c.item.code),
            onLongPress: () => _pick(ref, c.item),
          ),
    ];
    if (vertical) {
      return Column(
        key: const ValueKey('harmony-slots'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final card in cards)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s2),
              child: card,
            ),
        ],
      );
    }
    if (wrap) {
      return Wrap(
        key: const ValueKey('harmony-slots'),
        spacing: Space.s2,
        runSpacing: Space.s2,
        children: [for (final card in cards) SizedBox(width: 92, child: card)],
      );
    }
    // Compact: up to four share the row; more wrap to a second row.
    final rows = <List<Widget>>[
      for (var i = 0; i < cards.length; i += 4)
        cards.sublist(i, math.min(i + 4, cards.length)),
    ];
    return Padding(
      key: const ValueKey('harmony-slots'),
      padding: const EdgeInsets.symmetric(horizontal: Space.s4, vertical: 4),
      child: Column(
        children: [
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s1),
              child: Row(
                children: [
                  for (final (i, card) in row.indexed) ...[
                    if (i > 0) const SizedBox(width: Space.s2),
                    Expanded(child: card),
                  ],
                  for (var k = row.length; k < 4 && rows.length > 1; k++) ...[
                    const SizedBox(width: Space.s2),
                    const Expanded(child: SizedBox()),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The pen-number-first slot: the outer index whose pencil has the lowest
/// pen number. Null on an empty wheel.
int? firstPenIndex(WheelLayout layout) {
  int? best;
  for (final (i, slot) in layout.outer.indexed) {
    if (best == null ||
        slot.item.code.compareTo(layout.outer[best].item.code) < 0) {
      best = i;
    }
  }
  return best;
}

/// Page Down / Page Up: the first slot of the next hue family, or of the
/// current family (or the previous one when already at its start).
int? familyStep(WheelLayout layout, int? from, int direction) {
  final n = layout.outer.length;
  if (n == 0 || from == null) return null;
  final family = layout.outer[from].family;
  if (direction > 0) {
    for (var k = 1; k < n; k++) {
      final i = (from + k) % n;
      if (layout.outer[i].family != family) return i;
    }
    return null;
  }
  int startOf(int i) {
    final f = layout.outer[i].family;
    var j = i;
    for (var k = 0; k < n; k++) {
      final prev = (j - 1 + n) % n;
      if (layout.outer[prev].family != f) return j;
      j = prev;
    }
    return j;
  }

  final start = startOf(from);
  if (start != from) return start;
  return startOf((from - 1 + n) % n);
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.children, this.wrap = false});

  final List<Widget> children;
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    if (wrap) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Wrap(spacing: 8, runSpacing: 4, children: children),
      );
    }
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
