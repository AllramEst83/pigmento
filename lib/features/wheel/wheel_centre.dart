import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/color/color_item_color.dart';
import '../../core/model/color_system.dart';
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

/// The selection centre: a large swatch of the pencil under the pointer with
/// its code, name, hex and L*. Rebuilds on rotation; the wheel does not.
class WheelCentre extends ConsumerWidget {
  const WheelCentre({super.key, required this.diameter});

  final double diameter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slot = ref.watch(wheelSelectionProvider);
    final theme = Theme.of(context);
    final inner = diameter * 0.72;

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
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        ),
      );
    }

    final item = slot.item;
    final colour = colorFromHex(item.hex);
    final onColour =
        ThemeData.estimateBrightnessForColor(colour) == Brightness.dark
        ? Colors.white
        : Colors.black;
    final text = theme.textTheme;

    return Semantics(
      key: const ValueKey('wheel-centre'),
      container: true,
      label: wheelCentreSemanticsLabel(item),
      excludeSemantics: true,
      child: Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          color: colour,
          shape: BoxShape.circle,
          border: Border.all(color: theme.colorScheme.outline, width: 2),
        ),
        alignment: Alignment.center,
        child: SizedBox.square(
          dimension: inner,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: DefaultTextStyle(
              style: TextStyle(color: onColour),
              textAlign: TextAlign.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.code,
                    style: text.titleLarge?.copyWith(color: onColour),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: inner * 1.6),
                    child: Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(color: onColour),
                    ),
                  ),
                  Text(
                    item.hex,
                    style: text.bodySmall?.copyWith(color: onColour),
                  ),
                  Text(
                    'L* ${roundedLStar(item)}',
                    style: text.bodySmall?.copyWith(color: onColour),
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
