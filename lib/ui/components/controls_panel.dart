import 'package:material_ui/material_ui.dart';

import '../tokens/pigmento_tokens.dart';

/// One controls section: a `label-small` overline and its control. When
/// [disabledReason] is set the control dims to 38 % with that reason.
class ControlsSection extends StatelessWidget {
  const ControlsSection({
    super.key,
    required this.title,
    required this.child,
    this.disabledReason,
  });

  final String title;
  final Widget child;
  final String? disabledReason;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final variant = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title.toUpperCase(),
            style: theme.textTheme.labelSmall!.copyWith(color: variant),
          ),
        ),
        const SizedBox(height: Space.s2),
        if (disabledReason == null)
          child
        else ...[
          Opacity(opacity: Opacities.disabled, child: child),
          Text(
            disabledReason!,
            style: theme.textTheme.bodySmall!.copyWith(color: variant),
          ),
        ],
      ],
    );
  }
}

/// The side form of the controls panel (medium and expanded): sections on
/// `surface-container-low` with a hairline edge, scrolling on their own.
class ControlsPanel extends StatelessWidget {
  const ControlsPanel({
    super.key,
    required this.sections,
    this.edge = AxisDirection.left,
  });

  final List<Widget> sections;

  /// Which side carries the 1 dp hairline (the side facing the content).
  final AxisDirection edge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final side = BorderSide(color: scheme.outlineVariant);
    // A Material, so ink and list tiles paint on the panel colour.
    return Material(
      color: scheme.surfaceContainerLow,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            left: edge == AxisDirection.left ? side : BorderSide.none,
            right: edge == AxisDirection.right ? side : BorderSide.none,
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(Space.s4),
          children: [
            for (var i = 0; i < sections.length; i++) ...[
              if (i > 0) const SizedBox(height: Space.s4),
              sections[i],
            ],
          ],
        ),
      ),
    );
  }
}
