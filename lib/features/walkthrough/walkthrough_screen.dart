import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/tokens/glyphs.dart';
import '../../ui/tokens/pigmento_tokens.dart';

import '../../app/routes.dart';
import 'walkthrough_content.dart';

/// Explains every screen and control, one expandable section per screen.
/// Opens at [sectionId] (expanded and scrolled to) when given. [afterSetup]
/// marks the automatic opening after onboarding, where closing goes on to
/// the Wheel.
class WalkthroughScreen extends StatefulWidget {
  const WalkthroughScreen({super.key, this.sectionId, this.afterSetup = false});

  final String? sectionId;
  final bool afterSetup;

  @override
  State<WalkthroughScreen> createState() => _WalkthroughScreenState();
}

class _WalkthroughScreenState extends State<WalkthroughScreen> {
  final _keys = {for (final s in walkthroughSections) s.id: GlobalKey()};

  @override
  void initState() {
    super.initState();
    final target = _keys[widget.sectionId];
    if (target != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final context = target.currentContext;
        if (context != null && context.mounted) {
          Scrollable.ensureVisible(context);
        }
      });
    }
  }

  /// Back to where the walkthrough was opened from, or to the Wheel when
  /// it replaced onboarding.
  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.wheel);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = walkthroughSection(widget.sectionId)?.id;
    return PopScope(
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Walkthrough'),
          // Always a close button, top left.
          leading: IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close),
            onPressed: _close,
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            // About 65 characters a line: long lines are hard to track.
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              key: const ValueKey('walkthrough-list'),
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.s4,
                    Space.s5,
                    Space.s4,
                    Space.s4,
                  ),
                  child: Text(
                    widget.afterSetup
                        ? 'You are set up. Here is how each screen works; '
                              'open any section, or find this again under '
                              'Help or Settings.'
                        : 'How each screen works. Open a section to see '
                              'every control.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      height: _lineHeight,
                    ),
                  ),
                ),
                for (final s in walkthroughSections)
                  _Section(
                    key: _keys[s.id],
                    section: s,
                    // With no target, the first section starts open.
                    initiallyExpanded:
                        s.id == (initial ?? walkthroughSections.first.id),
                  ),
                if (widget.afterSetup)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: FilledButton(
                      key: const ValueKey('walkthrough-done'),
                      onPressed: _close,
                      child: const Text('Start using Pigmento'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Line height for running text: 1.5 is the WCAG 1.4.12 spacing.
const double _lineHeight = 1.5;

class _Section extends StatelessWidget {
  const _Section({
    super.key,
    required this.section,
    required this.initiallyExpanded,
  });

  final WalkthroughSection section;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ExpansionTile(
      key: PageStorageKey('walkthrough-${section.id}'),
      shape: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      collapsedShape: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      leading: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(Radii.md),
        ),
        child: section.id == WalkthroughIds.wheel
            ? const PigmentoGlyph(PigmentoGlyphType.wheel)
            : Icon(section.icon),
      ),
      title: Text(section.title, style: theme.textTheme.titleLarge),
      initiallyExpanded: initiallyExpanded,
      tilePadding: const EdgeInsets.symmetric(
        horizontal: Space.s4,
        vertical: Space.s1,
      ),
      childrenPadding: const EdgeInsets.fromLTRB(
        Space.s4,
        0,
        Space.s4,
        Space.s6,
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          section.intro,
          style: theme.textTheme.bodyLarge?.copyWith(height: _lineHeight),
        ),
        const SizedBox(height: Space.s2),
        for (final item in section.items)
          Padding(
            padding: const EdgeInsets.only(top: Space.s3),
            // One pane per control, so each reads as its own block.
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(Radii.lg),
              ),
              child: Padding(
                padding: const EdgeInsets.all(Space.s4),
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.control,
                        style: theme.textTheme.titleMedium?.copyWith(
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: Space.s2),
                      // Full-contrast body text: muted grey is harder to
                      // read in long passages.
                      Text(
                        item.what,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: scheme.onSurface,
                          height: _lineHeight,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
