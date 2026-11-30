import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/color/color_item_color.dart';
import '../../core/matching/match_thresholds.dart';
import '../../core/matching/matcher.dart';
import '../../app/routes.dart';
import '../pencils/collection_providers.dart';
import '../pencils/pencil_tile.dart' show colorFromHex;
import '../wheel/wheel_controller.dart';
import 'extract_controller.dart';
import 'photo_view.dart';

/// User-facing label of a match grade.
String gradeLabel(MatchGrade grade) => switch (grade) {
  MatchGrade.great => 'Great',
  MatchGrade.close => 'Close',
  MatchGrade.far => 'Far',
};

/// The semantics label of a swatch: pencil code, name and grade.
String swatchSemanticsLabel(ExtractSwatch s) {
  final p = s.pencil;
  final pencil = p == null
      ? 'No pencil'
      : '${p.item.code} ${p.item.name}, ${gradeLabel(p.grade)}';
  return '${s.number}. $pencil${s.locked ? ', locked' : ''}';
}

/// Snackbar text when Harmony cannot select the pencil on the wheel.
const String selectFailedMessage = "Couldn't select that pencil on the wheel";

/// Width and height of a swatch card.
const double swatchWidth = 136;
const double swatchHeight = 268;

/// The matched swatches, as a horizontal strip or a vertical column.
class SwatchStrip extends ConsumerWidget {
  const SwatchStrip({super.key, this.axis = Axis.horizontal});

  final Axis axis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = ref.watch(activePaletteProvider);
    if (palette.hasValue && palette.value!.isEmpty) {
      return const Center(child: Text('No pencils to match'));
    }
    final swatches = ref.watch(extractViewProvider).swatches;
    final valueCheck = ref.watch(
      extractControllerProvider.select((s) => s.settings.valueCheck),
    );
    return ListView.separated(
      key: const ValueKey('swatch-strip'),
      scrollDirection: axis,
      padding: const EdgeInsets.all(8),
      itemCount: swatches.length,
      separatorBuilder: (_, _) => const SizedBox.square(dimension: 8),
      itemBuilder: (context, i) => SizedBox(
        width: swatchWidth,
        height: swatchHeight,
        child: SwatchCard(swatch: swatches[i], valueCheck: valueCheck),
      ),
    );
  }
}

/// One swatch: photo colour(s) on top, the pencil below, code, name and
/// grade (or L* in the value check).
class SwatchCard extends ConsumerWidget {
  const SwatchCard({super.key, required this.swatch, required this.valueCheck});

  final ExtractSwatch swatch;
  final bool valueCheck;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pencil = swatch.pencil;
    final controller = ref.read(extractControllerProvider.notifier);
    final pencilLab = pencil?.item.lab;

    Color photoColor(int i) {
      final c = swatch.colors[i].shifted;
      return valueCheck ? greyColorOf(c) : colorOfOkLab(c);
    }

    final pencilColor = pencil == null
        ? scheme.surfaceContainerHighest
        : valueCheck
        ? greyColorOf(pencil.item.okLab)
        : colorFromHex(pencil.item.hex);

    final body = InkWell(
      key: ValueKey('swatch-body-${swatch.number}'),
      borderRadius: BorderRadius.circular(12),
      onTap: pencil == null ? null : () => _openActions(context, ref),
      child: Semantics(
        label: swatchSemanticsLabel(swatch),
        button: true,
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Row(
                children: [
                  for (var i = 0; i < swatch.colors.length; i++)
                    Expanded(
                      child: Container(
                        key: ValueKey('photo-colour-${swatch.number}-$i'),
                        color: photoColor(i),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(child: ColoredBox(color: pencilColor)),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pencil?.item.code ?? '—',
                    style: theme.textTheme.labelLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    pencil?.item.name ?? '',
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    valueCheck && pencilLab != null
                        ? 'L* ${pencilLab.l.round()}'
                        : pencil == null
                        ? ''
                        : gradeLabel(pencil.grade),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Card(
      key: ValueKey('swatch-${swatch.number}'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SizedBox(width: 8),
              CircleAvatar(
                radius: 12,
                backgroundColor: scheme.secondaryContainer,
                child: Text(
                  '${swatch.number}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSecondaryContainer,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                icon: Icon(swatch.locked ? Icons.lock : Icons.lock_open),
                tooltip: swatch.locked ? 'Unlock colour' : 'Lock colour',
                onPressed: () => controller.toggleLock(swatch.colorIndices),
              ),
            ],
          ),
          Expanded(child: body),
          if (swatch.nextBest case final next?)
            TextButton(
              key: ValueKey('split-${swatch.number}'),
              onPressed: () =>
                  controller.swap([swatch.colorIndices[1]], next.item.code),
              child: Text(
                'next best: ${next.item.code} ${next.item.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openActions(BuildContext context, WidgetRef ref) =>
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (sheetContext) => SwatchActions(swatch: swatch),
      );
}

/// Actions of a swatch: choose one of the top-3 pencils, lock, harmony.
class SwatchActions extends ConsumerWidget {
  const SwatchActions({super.key, required this.swatch});

  final ExtractSwatch swatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(extractControllerProvider.notifier);
    final pencil = swatch.pencil!;
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Choose a pencil',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final (i, c) in swatch.candidates.indexed)
              _CandidateTile(
                key: ValueKey('candidate-${i + 1}'),
                candidate: c,
                selected: c.item.code == pencil.item.code,
                onTap: () {
                  controller.swap(swatch.colorIndices, c.item.code);
                  Navigator.of(context).pop();
                },
              ),
            const Divider(),
            ListTile(
              leading: Icon(swatch.locked ? Icons.lock_open : Icons.lock),
              title: Text(swatch.locked ? 'Unlock colour' : 'Lock colour'),
              onTap: () {
                controller.toggleLock(swatch.colorIndices);
                Navigator.of(context).pop();
              },
            ),
            ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: const Text('Harmony'),
              subtitle: Text('Open ${pencil.item.code} on the wheel'),
              onTap: () {
                final router = GoRouter.of(context);
                final messenger = ScaffoldMessenger.of(context);
                Navigator.of(context).pop();
                final selected = ref
                    .read(wheelRotationProvider.notifier)
                    .selectPencil(pencil.item.code);
                if (!selected) {
                  messenger.showSnackBar(
                    const SnackBar(content: Text(selectFailedMessage)),
                  );
                }
                router.go(AppRoutes.wheel);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CandidateTile extends StatelessWidget {
  const _CandidateTile({
    super.key,
    required this.candidate,
    required this.selected,
    required this.onTap,
  });

  final MatchCandidate candidate;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final item = candidate.item;
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: colorFromHex(item.hex),
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      title: Text('${item.code} ${item.name}'),
      subtitle: Text(
        '${gradeLabel(candidate.grade)} · ΔE ${candidate.deltaE.toStringAsFixed(1)}',
      ),
      trailing: selected ? const Icon(Icons.check) : null,
      selected: selected,
      onTap: onTap,
    );
  }
}
