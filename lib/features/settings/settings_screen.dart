import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../app/routes.dart';
import '../../core/harmony/harmony_engine.dart' show WheelModel;
import '../../core/model/color_system.dart';
import '../../data/collection/collection_repository.dart';
import '../../data/settings/settings_repository.dart';
import '../../ui/breakpoints.dart';
import '../../ui/components/theme_selector.dart';
import '../../ui/tokens/pigmento_tokens.dart';
import '../pencils/collection_providers.dart';

/// User-facing label of a wheel model.
String wheelModelLabel(WheelModel model) => switch (model) {
  WheelModel.ryb => "Painter's RYB",
  WheelModel.oklch => 'Perceptual OKLCH',
};

/// The installed app's version and build number.
final appInfoProvider = FutureProvider<PackageInfo>(
  (ref) => PackageInfo.fromPlatform(),
);

/// "0.0.1 (build 42)": the version from pubspec.yaml and the build number
/// Codemagic passes with --build-number.
String appVersionLabel(PackageInfo info) => info.buildNumber.isEmpty
    ? info.version
    : '${info.version} (build ${info.buildNumber})';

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
    final wheelModel = ref.watch(wheelModelProvider).value;
    final haptics = ref.watch(hapticsEnabledProvider).value;

    final themeId = ref.watch(themeIdProvider).value;
    final appInfo = ref.watch(appInfoProvider).value;

    final pencils = _Section(
      title: 'PENCILS',
      children: [
        ListTile(
          leading: const Icon(Icons.category_outlined),
          title: const Text('Colour system'),
          subtitle: Text(
            ready == null ? '—' : '${ready.system.brand} ${ready.system.name}',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: ready == null
              ? null
              : () => _changeSystem(context, ref, ready.system.id),
        ),
        ListTile(
          leading: const Icon(Icons.inventory_2_outlined),
          title: const Text('Box'),
          subtitle: Text(ready == null ? '—' : setLabel ?? 'Singles only'),
          trailing: const Icon(Icons.chevron_right),
          onTap: ready == null
              ? null
              : () => _changeBox(
                  context,
                  ref,
                  ready.system,
                  ready.collection.baseSetId,
                ),
        ),
      ],
    );
    final wheel = _Section(
      title: 'WHEEL',
      children: [
        ListTile(
          leading: const Icon(Icons.palette_outlined),
          title: const Text('Wheel model'),
          subtitle: Text(
            wheelModel == null ? '—' : wheelModelLabel(wheelModel),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: wheelModel == null
              ? null
              : () => _changeWheelModel(context, ref, wheelModel),
        ),
        SwitchListTile(
          key: const ValueKey('haptics-switch'),
          secondary: const Icon(Icons.vibration),
          title: const Text('Haptics'),
          subtitle: const Text('Ticks as the wheel turns'),
          value: haptics ?? SettingsRepository.defaultHapticsEnabled,
          onChanged: haptics == null
              ? null
              : (on) => _setHaptics(context, ref, on),
        ),
      ],
    );
    final display = _Section(
      title: 'DISPLAY',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text('Theme', style: Theme.of(context).textTheme.titleSmall),
        ),
        ThemeSelector(
          selectedId: themeId ?? SettingsRepository.defaultThemeId,
          onChanged: themeId == null
              ? null
              : (id) => _setTheme(context, ref, id),
        ),
      ],
    );
    final help = _Section(
      title: 'HELP',
      children: [
        ListTile(
          leading: const Icon(Icons.help_outline),
          title: const Text('Walkthrough'),
          subtitle: const Text('How every screen and control works'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(AppRoutes.walkthrough),
        ),
        // Visible in all builds for v1; remove before release.
        ListTile(
          leading: const Icon(Icons.bug_report_outlined),
          title: const Text('Debug: colour match'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(AppRoutes.debugMatch),
        ),
        ListTile(
          key: const ValueKey('app-version'),
          leading: const Icon(Icons.info_outline),
          title: const Text('Version'),
          subtitle: Text(appInfo == null ? '—' : appVersionLabel(appInfo)),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide =
              windowClassForWidth(constraints.maxWidth) != WindowClass.compact;
          if (!wide) {
            return ListView(children: [pencils, wheel, display, help]);
          }
          return SingleChildScrollView(
            key: const ValueKey('settings-two-columns'),
            padding: const EdgeInsets.symmetric(horizontal: Space.s6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Column(children: [pencils, wheel])),
                const SizedBox(width: Space.s6),
                Expanded(child: Column(children: [display, help])),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _setTheme(BuildContext context, WidgetRef ref, String id) async {
    try {
      await ref.read(settingsRepositoryProvider).setThemeId(id);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  Future<void> _setHaptics(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    try {
      await ref.read(settingsRepositoryProvider).setHapticsEnabled(enabled);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  Future<void> _changeWheelModel(
    BuildContext context,
    WidgetRef ref,
    WheelModel current,
  ) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _PickerDialog(
        title: 'Wheel model',
        options: [
          for (final m in WheelModel.values) (m.name, wheelModelLabel(m)),
        ],
        selected: current.name,
      ),
    );
    if (name == null || name == current.name || !context.mounted) return;
    try {
      await ref
          .read(settingsRepositoryProvider)
          .setWheelModel(WheelModel.values.byName(name));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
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

/// A settings group under a `label-small` overline.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: theme.textTheme.labelSmall!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        ...children,
      ],
    );
  }
}
