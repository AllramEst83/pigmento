import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/wheel/wheel_layout.dart';
import '../pencils/collection_providers.dart';
import 'wheel_centre.dart';
import 'wheel_controller.dart';
import 'wheel_painter.dart';

/// User-facing label of a grouping chip.
String groupingLabel(WheelGrouping grouping) => switch (grouping) {
  WheelGrouping.hueFamily => 'Hue family',
  WheelGrouping.warmCool => 'Warm/cool',
  WheelGrouping.byBox => 'By box',
  WheelGrouping.penOrder => 'Pen order',
  WheelGrouping.ownedMissing => 'Owned/missing',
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
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: _Rotating(
                          child: Semantics(
                            label:
                                'Colour wheel, ${layout.outer.length} '
                                'colourful and ${layout.neutrals.length} '
                                'neutral pencils',
                            child: RepaintBoundary(
                              child: WheelLayer(layout: layout),
                            ),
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
              );
            },
          ),
        ),
      ],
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
