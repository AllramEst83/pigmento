import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';

import '../../core/model/color_system.dart';
import '../../data/collection/collection_repository.dart';
import '../../data/settings/settings_repository.dart';
import '../pencils/collection_providers.dart';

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
          AsyncError(:final error) => _Message(
            'Could not load the colour systems: $error',
          ),
          _ => const Center(child: CircularProgressIndicator()),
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
    required this.title,
    required this.children,
    required this.action,
  });

  final String title;
  final List<Widget> children;
  final Widget action;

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
                  Text(title, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 16),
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
      title: 'Which pencils do you have?',
      action: FilledButton(onPressed: onNext, child: const Text('Next')),
      children: [
        for (final s in systems)
          _ChoiceCard(
            title: s.name,
            subtitle: s.brand,
            selected: s.id == selectedId,
            onTap: () => onSelected(s.id),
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
        title: 'Which ${system.name} box do you own?',
        action: FilledButton(onPressed: onFinish, child: const Text('Finish')),
        children: [
          for (final set in system.sets)
            _ChoiceCard(
              title: set.label,
              subtitle: '${set.size} pencils',
              selected: set.id == selectedSetId,
              onTap: () => onSelected(set.id),
            ),
          const SizedBox(height: 8),
          const _CalibrationCard(),
        ],
      ),
      AsyncError(:final error) => _Message('Could not load the system: $error'),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: selected ? scheme.secondaryContainer : null,
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: ListTile(
          minVerticalPadding: 12,
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
          ),
          onTap: onTap,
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
