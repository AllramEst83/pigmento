import 'package:material_ui/material_ui.dart';

import '../context_ext.dart';
import '../tokens/pigmento_tokens.dart';

/// A centred empty, error or permission state: a glyph in a square, a
/// title, an optional body and its actions (one, or two side by side).
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.actions = const [],
    this.isError = false,
  });

  final Widget icon;
  final String title;
  final String? body;
  final List<Widget> actions;

  /// Uses the `error` glyph colour; pair with a Retry action.
  final bool isError;

  /// The standard error state: "Could not …" with [error] and Retry.
  factory EmptyState.error({
    Key? key,
    required String title,
    required Object error,
    VoidCallback? onRetry,
  }) => EmptyState(
    key: key,
    icon: const Icon(Icons.info_outline),
    title: title,
    body: '$error',
    isError: true,
    actions: [
      if (onRetry != null)
        OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.s6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Semantics(
            liveRegion: isError,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(color: scheme.outlineVariant),
                      borderRadius: BorderRadius.circular(Radii.md),
                    ),
                    child: IconTheme.merge(
                      data: IconThemeData(
                        size: 28,
                        color: isError ? scheme.error : scheme.onSurfaceVariant,
                      ),
                      child: icon,
                    ),
                  ),
                ),
                const SizedBox(height: Space.s4),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                if (body != null) ...[
                  const SizedBox(height: Space.s2),
                  Text(
                    body!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium!.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: Space.s5),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: Space.s2,
                    runSpacing: Space.s2,
                    children: actions,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Loading placeholder rows with a shimmer band every 1200 ms, and a text
/// [label] underneath. With reduced motion the rows are static.
class SkeletonList extends StatefulWidget {
  const SkeletonList({
    super.key,
    this.rowHeight = 58,
    this.count = 6,
    required this.label,
  });

  final double rowHeight;
  final int count;

  /// Read by screen readers and shown under the rows, e.g. "Extracting
  /// colours…".
  final String label;

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: Motion.shimmer,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _shimmer.stop();
    } else if (!_shimmer.isAnimating) {
      _shimmer.repeat();
    }
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = context.pigmento;
    final animate = !MediaQuery.disableAnimationsOf(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: AnimatedBuilder(
            animation: _shimmer,
            builder: (context, _) {
              final t = _shimmer.value;
              final decoration = BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.sm),
                gradient: animate
                    ? LinearGradient(
                        begin: Alignment(-1 + 3 * t - 1, 0),
                        end: Alignment(-1 + 3 * t, 0),
                        colors: [
                          scheme.surfaceContainerHighest,
                          p.shimmerHighlight,
                          scheme.surfaceContainerHighest,
                        ],
                      )
                    : null,
                color: animate ? null : scheme.surfaceContainerHighest,
              );
              return Column(
                children: [
                  for (var i = 0; i < widget.count; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.s4,
                        vertical: Space.s1,
                      ),
                      child: SizedBox(
                        height: widget.rowHeight - Space.s2,
                        child: DecoratedBox(decoration: decoration),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(Space.s4),
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall!
                .copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
