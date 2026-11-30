import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/model/color_system.dart';
import '../../core/model/swatch.dart';
import '../../data/swatches/swatch_repository.dart';
import '../../ui/context_ext.dart';
import '../../ui/tokens/glyphs.dart';
import '../../ui/tokens/pigmento_tokens.dart';
import '../pencils/collection_providers.dart';
import '../pencils/pencil_tile.dart' show colorFromHex;
import 'swatch_builders.dart';

/// Label of the badge on swatches and entries whose pencil is not owned.
const String notOwnedLabel = 'Not owned';

/// The active system and its owned codes, or null while either is loading.
final ownershipProvider = Provider<({String systemId, Set<String> codes})?>((
  ref,
) {
  final system = ref.watch(activeSystemProvider).value;
  final palette = ref.watch(activePaletteProvider).value;
  if (system == null || palette == null) return null;
  return (
    systemId: system.id,
    codes: {for (final ColorItem i in palette) i.code},
  );
});

/// The codes of [swatch] the user does not own (see [notOwnedCodes]); empty
/// while ownership is unknown.
Set<String> watchNotOwned(WidgetRef ref, Swatch swatch) {
  final o = ref.watch(ownershipProvider);
  if (o == null) return const {};
  return notOwnedCodes(swatch, o.systemId, o.codes);
}

/// The swatch's thumbnail file, or null when it has none or the folder is
/// not known yet.
File? watchThumbnail(WidgetRef ref, Swatch swatch) {
  final name = swatch.thumbnail;
  if (name == null) return null;
  final dir = ref.watch(swatchThumbnailDirectoryProvider).value;
  return dir == null ? null : File('${dir.path}/$name');
}

/// The entries' pencil colours side by side.
class SwatchColorStrip extends StatelessWidget {
  const SwatchColorStrip({super.key, required this.entries});

  final List<SwatchEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, e) in entries.indexed) ...[
          if (i > 0)
            SizedBox(
              width: 1,
              child: ColoredBox(color: context.pigmento.swatchDivider),
            ),
          Expanded(child: ColoredBox(color: colorFromHex(e.hex))),
        ],
      ],
    );
  }
}

/// A small "Not owned" badge: slashed circle and word in `grade-far` on
/// `warning-container`. Never the error colour: it is a state, not a fault.
class NotOwnedBadge extends StatelessWidget {
  const NotOwnedBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pigmento;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: p.warningContainer,
        border: Border.all(color: p.gradeFar),
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PigmentoGlyph(
            PigmentoGlyphType.notOwned,
            size: 14,
            color: p.gradeFar,
          ),
          const SizedBox(width: Space.s1),
          Text(
            notOwnedLabel,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: p.gradeFar),
          ),
        ],
      ),
    );
  }
}

/// "6 colours" / "1 colour".
String colourCount(int n) => '$n colour${n == 1 ? '' : 's'}';

/// One swatch in the library: thumbnail (or colour strip), name, date, entry
/// count and a badge when any pencil is not owned.
class SwatchLibraryCard extends ConsumerWidget {
  const SwatchLibraryCard({
    super.key,
    required this.swatch,
    required this.onTap,
    this.selected = false,
  });

  final Swatch swatch;
  final VoidCallback onTap;

  /// Shown as the selected item of the wide list (outlined in `primary`).
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final notOwned = watchNotOwned(ref, swatch).isNotEmpty;
    final thumbnail = watchThumbnail(ref, swatch);
    final strip = SwatchColorStrip(entries: swatch.entries);
    return Card(
      key: ValueKey('swatch-card-${swatch.id}'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: selected
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.md),
              side: BorderSide(color: theme.colorScheme.primary, width: 2),
            )
          : null,
      child: InkWell(
        onTap: onTap,
        child: Semantics(
          button: true,
          selected: selected,
          label:
              '${swatch.name}, ${colourCount(swatch.entries.length)}'
              '${notOwned ? ', has pencils not owned' : ''}',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: thumbnail == null
                    ? strip
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Image.file(
                              thumbnail,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => strip,
                            ),
                          ),
                          SizedBox(height: 16, child: strip),
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      swatch.name,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${formatDate(swatch.createdAt)} · '
                            '${colourCount(swatch.entries.length)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (notOwned)
                          const NotOwnedBadge(key: ValueKey('not-owned-badge')),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
