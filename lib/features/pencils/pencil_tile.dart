import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import '../../core/model/color_system.dart';
import '../../ui/context_ext.dart';
import '../../ui/tokens/glyphs.dart';
import '../../ui/tokens/pigmento_text.dart';
import '../../ui/tokens/pigmento_tokens.dart';

/// Parses `#RRGGBB` into an opaque [Color].
Color colorFromHex(String hex) =>
    Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));

/// The semantics label of a pencil: code, name and owned state.
String pencilSemanticsLabel(ColorItem item, {required bool owned}) =>
    '${item.code} ${item.name}, ${owned ? 'owned' : 'missing'}';

/// How a pencil stands in the collection, as a tile shows it.
enum PencilTileState {
  /// In the owned box (or otherwise owned).
  owned,

  /// Not in the collection ("Show all").
  missing,

  /// A loose single added on top of the box.
  single,

  /// In the box but removed from the collection.
  lost,
}

/// The caption of [state]; null for a plain owned tile when nothing needs
/// saying.
String? pencilStateCaption(PencilTileState state, {required bool showAll}) =>
    switch (state) {
      PencilTileState.owned => showAll ? 'Owned' : null,
      PencilTileState.missing => 'Missing',
      PencilTileState.single => 'Single',
      PencilTileState.lost => 'Lost',
    };

/// Height of a tile's swatch.
const double pencilTileSwatchHeight = 64;

/// A tile's height for a [textScale]: the swatch plus three text lines that
/// grow with the font size, so nothing is ever clipped.
double pencilTileHeight(double textScale) =>
    pencilTileSwatchHeight + 16 + (20 + 16 + 16) * textScale;

/// One pencil in the My pencils grid: swatch, pen number, name and a state
/// caption with a badge, so the state never rests on colour alone. Missing
/// pencils are a dashed outline in their own colour. Tapping never toggles
/// ownership; it calls [onTap] (which opens the detail sheet).
class PencilTile extends StatelessWidget {
  const PencilTile({
    super.key,
    required this.item,
    required this.owned,
    required this.hasOverride,
    required this.onTap,
    this.state,
    this.showAll = false,
  });

  /// The item with its display hex (the override hex if one exists).
  final ColorItem item;
  final bool owned;
  final bool hasOverride;
  final VoidCallback onTap;

  /// Defaults to owned or missing from [owned].
  final PencilTileState? state;

  /// Whether "Show all" is on (owned tiles then say "Owned").
  final bool showAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final p = context.pigmento;
    final st =
        state ?? (owned ? PencilTileState.owned : PencilTileState.missing);
    final colour = colorFromHex(item.hex);
    final caption = pencilStateCaption(st, showAll: showAll);

    Widget swatch = switch (st) {
      PencilTileState.missing => CustomPaint(
        foregroundPainter: DashedOutlinePainter(
          color: colour,
          radius: Radii.sm,
        ),
        child: const SizedBox.expand(),
      ),
      _ => DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.sm),
          border: Border.all(color: p.swatchWell),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Radii.sm),
          child: st == PencilTileState.lost
              ? Opacity(
                  opacity: Opacities.notOwned,
                  child: ColoredBox(color: colour),
                )
              : ColoredBox(color: colour),
        ),
      ),
    };
    final badges = [
      if (hasOverride)
        const Tooltip(
          message: 'Measured colour',
          child: _Badge(key: ValueKey('override-badge'), child: _Diamond()),
        ),
      if (st == PencilTileState.single)
        _Badge(
          key: const ValueKey('single-badge'),
          child: Icon(Icons.add, size: 12, color: scheme.onSurface),
        ),
      if (st == PencilTileState.lost)
        _Badge(
          key: const ValueKey('lost-badge'),
          child: PigmentoGlyph(
            PigmentoGlyphType.notOwned,
            size: 12,
            color: p.gradeFar,
          ),
        ),
    ];
    swatch = Stack(
      children: [
        Positioned.fill(child: swatch),
        Positioned(
          top: 4,
          right: 4,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final b in badges)
                Padding(padding: const EdgeInsets.only(left: 2), child: b),
            ],
          ),
        ),
      ],
    );

    final variant = scheme.onSurfaceVariant;
    Widget text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          item.code,
          style: PigmentoText.dataMedium.copyWith(
            color: st == PencilTileState.missing ? variant : scheme.onSurface,
          ),
          maxLines: 1,
        ),
        Text(
          item.name,
          style: theme.textTheme.bodySmall?.copyWith(color: variant),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          [?caption, if (hasOverride) 'Measured'].join(' · '),
          style: theme.textTheme.bodySmall?.copyWith(
            color: st == PencilTileState.lost ? p.gradeFar : variant,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
    // Missing pencils read quieter: their text is dimmed with the outline.
    if (st == PencilTileState.missing) {
      text = Opacity(opacity: 0.7, child: text);
    }

    final content = Padding(
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: pencilTileSwatchHeight, child: swatch),
          const SizedBox(height: 4),
          text,
        ],
      ),
    );

    return Semantics(
      label: pencilSemanticsLabel(item, owned: owned) + _extra(st),
      button: true,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.md),
          onTap: onTap,
          child: content,
        ),
      ),
    );
  }

  String _extra(PencilTileState st) => [
    if (st == PencilTileState.single) ', single',
    if (st == PencilTileState.lost) ', lost',
    if (hasOverride) ', measured colour',
  ].join();
}

/// A small badge on `surface-container-low`, so it reads on any pencil.
class _Badge extends StatelessWidget {
  const _Badge({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: 18,
    height: 18,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: BoxShape.circle,
    ),
    child: child,
  );
}

/// The "Measured" mark: a small diamond.
class _Diamond extends StatelessWidget {
  const _Diamond();

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: 0.785398,
    child: Container(
      width: 7,
      height: 7,
      color: Theme.of(context).colorScheme.onSurface,
    ),
  );
}

/// Paints a dashed rounded-rectangle outline around its child, marking a
/// missing pencil.
class DashedOutlinePainter extends CustomPainter {
  const DashedOutlinePainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  static const _dash = 6.0;
  static const _gap = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.75),
          Radius.circular(radius),
        ),
      );
    for (final PathMetric metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += _dash + _gap) {
        canvas.drawPath(metric.extractPath(d, d + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedOutlinePainter old) =>
      old.color != color || old.radius != radius;
}
