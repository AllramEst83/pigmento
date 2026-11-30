import 'package:material_ui/material_ui.dart';

import '../../features/pencils/pencil_tile.dart' show colorFromHex;
import '../themes/theme_registry.dart';
import '../tokens/pigmento_tokens.dart';

/// The five pencils every theme preview shows: 010 Yellow, 030 Orange,
/// 070 Scarlet, 140 Ultramarine, 220 Grass green (chart hex values).
final List<Color> _previewPencils = [
  for (final hex in ['#FBC81E', '#F47216', '#DB1F26', '#1959A6', '#1AAE59'])
    colorFromHex(hex),
];

/// Radio list of themes: System, then every registered theme. The two
/// graphite themes come first; future named themes follow a divider.
class ThemeSelector extends StatelessWidget {
  const ThemeSelector({
    super.key,
    required this.selectedId,
    required this.onChanged,
  });

  /// [systemThemeId] or a registered theme id.
  final String selectedId;
  final ValueChanged<String>? onChanged;

  static const _graphite = {'graphite_dark', 'graphite_light'};

  @override
  Widget build(BuildContext context) {
    final dark = themeById(systemPair.dark)!.tokens;
    final light = themeById(systemPair.light)!.tokens;
    final core = pigmentoThemes.where((t) => _graphite.contains(t.id));
    final named = pigmentoThemes.where((t) => !_graphite.contains(t.id));
    return RadioGroup<String>(
      groupValue: selectedId,
      onChanged: (id) {
        if (id != null) onChanged?.call(id);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ThemeRow(
            id: systemThemeId,
            label: 'System',
            subtitle: 'Follows your phone',
            preview: _ThemePreview(tokens: dark, second: light),
            enabled: onChanged != null,
          ),
          for (final t in core)
            _ThemeRow(
              id: t.id,
              label: t.label,
              subtitle: t.id == systemPair.dark ? 'Default' : null,
              preview: _ThemePreview(tokens: t.tokens),
              enabled: onChanged != null,
            ),
          if (named.isNotEmpty) const Divider(),
          for (final t in named)
            _ThemeRow(
              id: t.id,
              label: t.label,
              subtitle: t.tokens.brightness == Brightness.dark
                  ? 'Dark'
                  : 'Light',
              preview: _ThemePreview(tokens: t.tokens),
              enabled: onChanged != null,
            ),
        ],
      ),
    );
  }
}

class _ThemeRow extends StatelessWidget {
  const _ThemeRow({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.preview,
    required this.enabled,
  });

  final String id;
  final String label;
  final String? subtitle;
  final Widget preview;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return RadioListTile<String>(
      key: ValueKey('theme-$id'),
      value: id,
      enabled: enabled,
      title: Text(label),
      subtitle: subtitle == null ? null : Text(subtitle!),
      secondary: preview,
    );
  }
}

/// A 72 × 40 chip: the theme's surface, a five-pencil strip and a 2 dp
/// primary bar. With [second], the right half shows that theme (System).
class _ThemePreview extends StatelessWidget {
  const _ThemePreview({required this.tokens, this.second});

  final PigmentoTokens tokens;
  final PigmentoTokens? second;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.sm),
        child: SizedBox(
          width: 72,
          height: 40,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.sm),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: second == null
                ? _half(tokens)
                : Row(
                    children: [
                      Expanded(child: _half(tokens)),
                      Expanded(child: _half(second!)),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _half(PigmentoTokens t) {
    return ColoredBox(
      color: t.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Row(
                children: [
                  for (final c in _previewPencils)
                    Expanded(child: ColoredBox(color: c)),
                ],
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(height: 2, child: ColoredBox(color: t.primary)),
          ],
        ),
      ),
    );
  }
}
