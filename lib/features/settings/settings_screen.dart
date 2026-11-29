import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/model/color_system.dart';
import '../../data/collection/collection_repository.dart';
import '../pencils/collection_providers.dart';

/// Settings, shown full-screen above the navigation shell.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(collectionStatusProvider).value;
    final ready = status is CollectionReady ? status : null;
    final setLabel = ready?.system.sets
        .where((s) => s.id == ready.collection.baseSetId)
        .firstOrNull
        ?.label;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.category_outlined),
            title: const Text('Colour system'),
            subtitle: Text(
              ready == null
                  ? '—'
                  : '${ready.system.brand} ${ready.system.name}',
            ),
            onTap: ready == null
                ? null
                : () => _changeSystem(context, ref, ready.system.id),
          ),
          ListTile(
            leading: const Icon(Icons.inventory_2_outlined),
            title: const Text('Box'),
            subtitle: Text(ready == null ? '—' : setLabel ?? 'Singles only'),
            onTap: ready == null
                ? null
                : () => _changeBox(
                    context,
                    ref,
                    ready.system,
                    ready.collection.baseSetId,
                  ),
          ),
          // Visible in all builds for v1; remove before release.
          ListTile(
            leading: const Icon(Icons.bug_report_outlined),
            title: const Text('Debug: colour match'),
            onTap: () => context.push(AppRoutes.debugMatch),
          ),
        ],
      ),
    );
  }

  Future<void> _changeBox(
    BuildContext context,
    WidgetRef ref,
    ColorSystem system,
    String? currentSetId,
  ) async {
    final setId = await _pickSet(context, system, currentSetId);
    if (setId == null || setId == currentSetId || !context.mounted) return;
    await _save(context, ref, system.id, setId);
  }

  Future<void> _changeSystem(
    BuildContext context,
    WidgetRef ref,
    String currentSystemId,
  ) async {
    final systems = await ref.read(systemSummariesProvider.future);
    if (!context.mounted) return;
    final systemId = await showDialog<String>(
      context: context,
      builder: (context) => _PickerDialog(
        title: 'Colour system',
        options: [for (final s in systems) (s.id, '${s.brand} ${s.name}')],
        selected: currentSystemId,
      ),
    );
    if (systemId == null || !context.mounted) return;

    final repo = ref.read(collectionRepositoryProvider);
    final system = await ref.read(colorSystemProvider(systemId).future);
    final stored = await repo.collection(systemId);
    if (!context.mounted) return;
    final setId = await _pickSet(context, system, stored?.baseSetId);
    if (setId == null || !context.mounted) return;
    await _save(context, ref, systemId, setId);
  }

  Future<String?> _pickSet(
    BuildContext context,
    ColorSystem system,
    String? currentSetId,
  ) {
    return showDialog<String>(
      context: context,
      builder: (context) => _PickerDialog(
        title: 'Box',
        options: [
          for (final s in system.sets) (s.id, '${s.label} (${s.size})'),
        ],
        selected: currentSetId,
      ),
    );
  }

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    String systemId,
    String setId,
  ) async {
    try {
      await ref.read(collectionRepositoryProvider).setBase(systemId, setId);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }
}

/// A single-choice dialog over `(id, label)` options; pops the chosen id.
class _PickerDialog extends StatelessWidget {
  const _PickerDialog({
    required this.title,
    required this.options,
    required this.selected,
  });

  final String title;
  final List<(String, String)> options;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    return SimpleDialog(
      title: Text(title),
      children: [
        RadioGroup<String>(
          groupValue: selected,
          onChanged: (id) => Navigator.of(context).pop(id),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (id, label) in options)
                RadioListTile<String>(value: id, title: Text(label)),
            ],
          ),
        ),
      ],
    );
  }
}
