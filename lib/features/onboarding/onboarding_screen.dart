import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';

import '../../core/model/color_system.dart';
import '../../data/collection/collection_repository.dart';
import '../../data/settings/settings_repository.dart';
import '../../ui/components/empty_state.dart';
import '../../ui/tokens/pigmento_text.dart';
import '../../ui/tokens/pigmento_tokens.dart';
import '../pencils/collection_providers.dart';
import '../pencils/pencil_tile.dart' show colorFromHex;

/// First-launch setup: pick the colour system, then the box. Cannot be
/// skipped; the router leaves it once a valid collection is saved.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

enum _Step { system, box }

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  _Step _step = _Step.system;
  String? _systemId;
  String? _setId;
  bool _saving = false;

  /// Set once the single-system shortcut or the stale-data preselection has
  /// been applied.
  bool _initialised = false;

  void _initialiseFrom(List<ColorSystemSummary> systems) {
    if (_initialised) return;
    _initialised = true;
    final ids = {for (final s in systems) s.id};
    if (ref.read(collectionStatusProvider).value
        case CollectionMissing(:final systemId, :final setId)
        when systemId != null && ids.contains(systemId)) {
      _systemId = systemId;
      _setId = setId;
    }
    if (systems.length == 1) {
      if (_systemId != systems.single.id) _setId = null;
      _systemId = systems.single.id;
    }
    if (_systemId != null && systems.length == 1) _step = _Step.box;
  }

  Future<void> _finish() async {
    final systemId = _systemId;
    final setId = _setId;
    if (systemId == null || setId == null) return;
    setState(() => _saving = true);
    try {
      await ref.read(collectionRepositoryProvider).setBase(systemId, setId);
      // The walkthrough opens by itself once, after the first setup; later
      // the router takes the user straight to the Wheel.
      final settings = ref.read(settingsRepositoryProvider);
      if (!await settings.walkthroughShown()) {
        await settings.setWalkthroughShown(true);
        if (mounted) context.go(AppRoutes.walkthroughAfterSetup);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final systems = ref.watch(systemSummariesProvider);
    final canStepBack = _step == _Step.box && (systems.value?.length ?? 0) > 1;
    void stepBack() => setState(() => _step = _Step.system);
    return PopScope(
      // System back on the box step returns to the system step.
      canPop: !canStepBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && canStepBack) stepBack();
      },
      child: _buildScaffold(context, systems, canStepBack, stepBack),
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    AsyncValue<List<ColorSystemSummary>> systems,
    bool canStepBack,
    VoidCallback stepBack,
  ) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Set up your pencils'),
        automaticallyImplyLeading: false,
        leading: canStepBack ? BackButton(onPressed: stepBack) : null,
      ),
      body: SafeArea(
        child: switch (systems) {
          AsyncData(:final value) => _buildStep(context, value),
          AsyncError(:final error) => EmptyState.error(
            title: 'Could not load the colour systems',
            error: error,
            onRetry: () => ref.invalidate(systemSummariesProvider),
          ),
          _ => const SkeletonList(count: 3, rowHeight: 96, label: 'Loading…'),
        },
      ),
    );
  }

  Widget _buildStep(BuildContext context, List<ColorSystemSummary> systems) {
    _initialiseFrom(systems);
    if (systems.isEmpty) return const _Message('No colour systems found.');
    return switch (_step) {
      _Step.system => _SystemStep(
        systems: systems,
        selectedId: _systemId,
        onSelected: (id) => setState(() {
          if (id != _systemId) _setId = null;
          _systemId = id;
        }),
        onNext: _systemId == null
            ? null
            : () => setState(() => _step = _Step.box),
      ),
      _Step.box => _BoxStep(
        systemId: _systemId!,
        selectedSetId: _setId,
        onSelected: (id) => setState(() => _setId = id),
        onFinish: _setId == null || _saving ? null : _finish,
      ),
    };
  }
}

/// Centres the step content at a readable width on large screens.
class _StepLayout extends StatelessWidget {
  const _StepLayout({
    required this.step,
    required this.title,
    required this.children,
    required this.action,
  });

  /// 1 or 2, shown as "1 of 2" with a two-part bar.
  final int step;
  final String title;
  final List<Widget> children;
  final Widget action;

  static const int steps = 2;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _StepIndicator(step: step, of: steps),
                  const SizedBox(height: Space.s3),
                  Text(title, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: Space.s4),
                  ...children,
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(width: double.infinity, child: action),
            ),
          ],
        ),
      ),
    );
  }
}

class _SystemStep extends StatelessWidget {
  const _SystemStep({
    required this.systems,
    required this.selectedId,
    required this.onSelected,
    required this.onNext,
  });

  final List<ColorSystemSummary> systems;
  final String? selectedId;
  final ValueChanged<String> onSelected;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return _StepLayout(
      step: 1,
      title: 'Which pencils do you have?',
      action: FilledButton(onPressed: onNext, child: const Text('Next')),
      children: [
        for (final s in systems)
          _ChoiceCard(
            title: s.name,
            subtitle: s.brand,
            selected: s.id == selectedId,
            onTap: () => onSelected(s.id),
            strip: _SystemStrip(systemId: s.id),
          ),
      ],
    );
  }
}

class _BoxStep extends ConsumerWidget {
  const _BoxStep({
    required this.systemId,
    required this.selectedSetId,
    required this.onSelected,
    required this.onFinish,
  });

  final String systemId;
  final String? selectedSetId;
  final ValueChanged<String> onSelected;
  final VoidCallback? onFinish;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(colorSystemProvider(systemId))) {
      AsyncData(value: final system) => _StepLayout(
        step: 2,
        title: 'Which ${system.name} box do you own?',
        action: FilledButton(onPressed: onFinish, child: const Text('Finish')),
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final w = (constraints.maxWidth - Space.s3) / 2;
              final hexOf = {for (final i in system.items) i.code: i.hex};
              return Wrap(
                spacing: Space.s3,
                runSpacing: Space.s3,
                children: [
                  for (final set in system.sets)
                    SizedBox(
                      width: w,
                      child: _ChoiceCard(
                        title: set.label,
                        subtitle: '${set.size} pencils',
                        count: '${set.size}',
                        selected: set.id == selectedSetId,
                        onTap: () => onSelected(set.id),
                        strip: _Strip(
                          colours: [
                            for (final c in _sample(set.codes, 24))
                              if (hexOf[c] case final hex?) colorFromHex(hex),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: Space.s4),
          const _CalibrationCard(),
        ],
      ),
      AsyncError(:final error) => EmptyState.error(
        title: 'Could not load the system',
        error: error,
        onRetry: () => ref.invalidate(colorSystemProvider(systemId)),
      ),
      _ => const SkeletonList(count: 3, rowHeight: 96, label: 'Loading…'),
    };
  }
}

/// "1 of 2" over a two-part bar.
class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.step, required this.of});

  final int step;
  final int of;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      label: 'Step $step of $of',
      excludeSemantics: true,
      child: Column(
        key: const ValueKey('onboarding-step'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$step OF $of',
            style: theme.textTheme.labelSmall!.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Space.s2),
          Row(
            children: [
              for (var i = 1; i <= of; i++) ...[
                if (i > 1) const SizedBox(width: Space.s1),
                Expanded(
                  child: SizedBox(
                    height: 2,
                    child: ColoredBox(
                      color: i <= step ? scheme.primary : scheme.outlineVariant,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Up to [n] codes spread evenly over [codes].
List<String> _sample(List<String> codes, int n) {
  if (codes.length <= n) return codes;
  return [for (var i = 0; i < n; i++) codes[i * codes.length ~/ n]];
}

/// A thin strip of pencil colours.
class _Strip extends StatelessWidget {
  const _Strip({required this.colours});

  final List<Color> colours;

  @override
  Widget build(BuildContext context) {
    if (colours.isEmpty) return const SizedBox(height: 12);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.xs),
        child: SizedBox(
          height: 12,
          child: Row(
            children: [
              for (final c in colours) Expanded(child: ColoredBox(color: c)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The colour strip of a system: a sample of its pencils.
class _SystemStrip extends ConsumerWidget {
  const _SystemStrip({required this.systemId});

  final String systemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final system = ref.watch(colorSystemProvider(systemId)).value;
    if (system == null) return const SizedBox(height: 12);
    final hexOf = {for (final i in system.items) i.code: i.hex};
    return _Strip(
      colours: [
        for (final c in _sample([for (final i in system.items) i.code], 24))
          colorFromHex(hexOf[c]!),
      ],
    );
  }
}

/// A large radio card: radio, title and subtitle (or the box size in
/// mono), and a strip of the pencils it holds.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.count,
    this.strip,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  /// The box size, shown large in mono.
  final String? count;
  final Widget? strip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: count == null ? Space.s3 : 0),
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        button: true,
        child: Material(
          color: selected
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
            side: BorderSide(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(Space.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (count case final count?)
                              Text(
                                count,
                                style: PigmentoText.dataLarge.copyWith(
                                  color: scheme.onSurface,
                                ),
                              ),
                            Text(title, style: theme.textTheme.titleMedium),
                            Text(
                              subtitle,
                              style: theme.textTheme.bodySmall!.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ExcludeSemantics(
                        child: Icon(
                          selected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: selected ? scheme.primary : scheme.outline,
                        ),
                      ),
                    ],
                  ),
                  if (strip case final strip?) ...[
                    const SizedBox(height: Space.s3),
                    strip,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Placeholder for the v1.1 calibration flow. Deliberately inert.
class _CalibrationCard extends StatelessWidget {
  const _CalibrationCard();

  @override
  Widget build(BuildContext context) {
    return const Card.outlined(
      child: ListTile(
        enabled: false,
        leading: Icon(Icons.tune),
        title: Text('Calibration — coming later'),
        subtitle: Text('Measure your own pencils for truer colours.'),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}
