import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/color/color_item_color.dart';
import '../../core/model/color_system.dart';
import '../../ui/components/pencil_swatch.dart';
import '../../ui/context_ext.dart';
import '../../ui/tokens/glyphs.dart';
import '../../ui/tokens/pigmento_text.dart';
import '../../ui/tokens/pigmento_tokens.dart';
import '../pencils/pencil_tile.dart' show colorFromHex;
import 'wheel_controller.dart';

/// The pencil's CIELAB L*, rounded.
int roundedLStar(ColorItem item) => item.lab.l.round();

/// The semantics label of the selection centre.
String wheelCentreSemanticsLabel(ColorItem item) =>
    'Selected pencil ${item.code} ${item.name}, ${item.hex}, '
    'L* ${roundedLStar(item)}';

/// Shown in the centre when no pencil can be selected.
const wheelEmptyHint = 'No colourful pencils to show';

/// The upright readout inside the wheel: the selected pencil's swatch, pen
/// number, name, hex and L*. Rebuilds on rotation; the wheel does not. The
/// disc behind it is drawn by the wheel chrome.
class WheelCentre extends ConsumerWidget {
  const WheelCentre({super.key, required this.diameter});

  final double diameter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slot = ref.watch(wheelSelectionProvider);
    final lowChroma =
        ref.watch(wheelHarmonyProvider.select((r) => r?.lowChromaWarning)) ??
        false;
    final theme = Theme.of(context);
    final variant = theme.colorScheme.onSurfaceVariant;
    final inner = diameter * 0.74;

    if (slot == null) {
      return SizedBox.square(
        dimension: diameter,
        child: Center(
          child: SizedBox.square(
            dimension: inner,
            child: Center(
              child: Text(
                wheelEmptyHint,
                key: const ValueKey('wheel-empty-hint'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall!.copyWith(color: variant),
              ),
            ),
          ),
        ),
      );
    }

    final item = slot.item;
    return Semantics(
      key: const ValueKey('wheel-centre'),
      container: true,
      label: wheelCentreSemanticsLabel(item),
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: diameter,
        child: Center(
          child: SizedBox.square(
            dimension: inner,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PencilSwatch(
                        key: const ValueKey('wheel-centre-swatch'),
                        color: colorFromHex(item.hex),
                        size: Sizes.swatchMd,
                      ),
                      if (lowChroma) ...[
                        const SizedBox(width: Space.s2),
                        PigmentoGlyph(
                          PigmentoGlyphType.gradeFar,
                          key: const ValueKey('wheel-centre-low-chroma'),
                          size: 20,
                          color: context.pigmento.gradeFar,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: Space.s2),
                  Text(item.code, style: PigmentoText.dataLarge),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: inner * 1.4),
                    child: Text(
                      item.name,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.hex,
                        style: PigmentoText.dataSmall.copyWith(color: variant),
                      ),
                      const SizedBox(width: Space.s2),
                      Text(
                        'L* ${roundedLStar(item)}',
                        style: PigmentoText.dataSmall.copyWith(color: variant),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
