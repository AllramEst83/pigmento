import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/color/cielab.dart';
import '../../core/color/oklab.dart';
import '../../core/color/srgb.dart';
import '../../core/harmony/harmony_engine.dart';
import '../../core/matching/match_thresholds.dart';
import '../../core/matching/matcher.dart';
import '../../core/model/color_system.dart';
import '../../data/settings/settings_repository.dart';
import '../pencils/collection_providers.dart';
import '../pencils/pencil_tile.dart' show colorFromHex;

/// User-facing label of a match grade.
String gradeLabel(MatchGrade grade) => switch (grade) {
  MatchGrade.great => 'Great',
  MatchGrade.close => 'Close',
  MatchGrade.far => 'Far',
};

/// User-facing label of a harmony type.
String harmonyLabel(HarmonyType type) => switch (type) {
  HarmonyType.complementary => 'Complementary',
  HarmonyType.analogous => 'Analogous',
  HarmonyType.splitComplementary => 'Split complementary',
  HarmonyType.triadic => 'Triadic',
  HarmonyType.tetradic => 'Tetradic',
  HarmonyType.square => 'Square',
  HarmonyType.monochromatic => 'Monochromatic',
};

/// M1 debug screen: match a typed hex to owned pencils and show its
/// harmonies. The wheel model toggle starts from the stored setting; changing
/// it here is local and not persisted.
class ColorMatchDebugScreen extends ConsumerStatefulWidget {
  const ColorMatchDebugScreen({super.key});

  @override
  ConsumerState<ColorMatchDebugScreen> createState() =>
      _ColorMatchDebugScreenState();
}

class _ColorMatchDebugScreenState extends ConsumerState<ColorMatchDebugScreen> {
  final _controller = TextEditingController();
  String _hex = '';
  HarmonyType _type = HarmonyType.complementary;
  WheelModel? _localModel;

  /// The local choice, else the stored setting.
  WheelModel get _model =>
      _localModel ??
      ref.watch(wheelModelProvider).value ??
      SettingsRepository.defaultWheelModel;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// The typed colour, or null when the field is empty or invalid.
  Srgb? get _target {
    try {
      return Srgb.fromHex(_hex);
    } on FormatException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = ref.watch(activePaletteProvider);
    final target = _target;
    final invalid = _hex.trim().isNotEmpty && target == null;

    return Scaffold(
      appBar: AppBar(title: const Text('Debug: colour match')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const ValueKey('hex-field'),
            controller: _controller,
            decoration: InputDecoration(
              labelText: 'Colour',
              hintText: '#RRGGBB',
              errorText: invalid ? 'Enter a colour as #RRGGBB' : null,
              prefixIcon: target == null
                  ? null
                  : Padding(
                      padding: const EdgeInsets.all(10),
                      child: _Swatch(
                        key: const ValueKey('target-swatch'),
                        hex: target.toHex(),
                        size: 28,
                      ),
                    ),
            ),
            autocorrect: false,
            onChanged: (v) => setState(() => _hex = v),
          ),
          const SizedBox(height: 16),
          ...switch (palette) {
            AsyncData(:final value) when target != null => _results(
              context,
              value,
              target,
            ),
            AsyncData() => const <Widget>[],
            AsyncError(:final error) => [
              Text('Could not load pencils: $error'),
            ],
            _ => const [Center(child: CircularProgressIndicator())],
          },
        ],
      ),
    );
  }

  List<Widget> _results(
    BuildContext context,
    List<ColorItem> palette,
    Srgb target,
  ) {
    final theme = Theme.of(context);
    if (palette.isEmpty) {
      return const [Text('No pencils in your collection.')];
    }
    final matcher = Matcher(palette);
    final match = matcher.match(Lab.fromSrgb(target));
    final result = harmony(
      OkLab.fromSrgb(target).toOkLch(),
      _type,
      matcher,
      model: _model,
    );

    return [
      Text('Nearest pencils', style: theme.textTheme.titleMedium),
      for (final (i, c) in match.candidates.indexed)
        ListTile(
          key: ValueKey('match-$i'),
          contentPadding: EdgeInsets.zero,
          leading: _Swatch(hex: c.item.hex),
          title: Text('${c.item.code} ${c.item.name}'),
          subtitle: Text(
            'ΔE ${c.deltaE.toStringAsFixed(1)} · ${gradeLabel(c.grade)}',
          ),
        ),
      const SizedBox(height: 16),
      Text('Harmony', style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final t in HarmonyType.values)
            ChoiceChip(
              label: Text(harmonyLabel(t)),
              selected: t == _type,
              onSelected: (_) => setState(() => _type = t),
            ),
        ],
      ),
      const SizedBox(height: 12),
      SegmentedButton<WheelModel>(
        segments: const [
          ButtonSegment(value: WheelModel.ryb, label: Text("Painter's RYB")),
          ButtonSegment(value: WheelModel.oklch, label: Text('OKLCH')),
        ],
        selected: {_model},
        onSelectionChanged: (s) => setState(() => _localModel = s.single),
      ),
      if (result.lowChromaWarning) ...[
        const SizedBox(height: 12),
        Card(
          key: const ValueKey('low-chroma-warning'),
          color: theme.colorScheme.errorContainer,
          child: ListTile(
            leading: Icon(
              Icons.warning_amber_outlined,
              color: theme.colorScheme.onErrorContainer,
            ),
            title: Text(
              'This colour is nearly neutral, so hue harmonies are '
              'unreliable. Try a value-based scheme instead.',
              style: TextStyle(color: theme.colorScheme.onErrorContainer),
            ),
          ),
        ),
      ],
      const SizedBox(height: 8),
      _SlotTile(
        key: const ValueKey('slot-base'),
        label: 'Base',
        slot: result.baseSlot,
      ),
      for (final (i, s) in result.slots.indexed)
        _SlotTile(
          key: ValueKey('slot-$i'),
          label: _type == HarmonyType.monochromatic
              ? 'L ${s.targetOkLch.l.toStringAsFixed(2)}'
              : '${s.offset > 0 ? '+' : ''}${s.offset.toStringAsFixed(0)}°',
          slot: s,
        ),
    ];
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({super.key, required this.label, required this.slot});

  final String label;
  final HarmonySlot slot;

  @override
  Widget build(BuildContext context) {
    final c = slot.candidate;
    final nearest = c == null
        ? ''
        : '${c.item.code} ${c.item.name} · ΔE ${c.deltaE.toStringAsFixed(1)}';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Swatch(hex: slot.targetOkLch.toHex()),
          const SizedBox(width: 4),
          if (c != null && !slot.noClosePencil)
            _Swatch(hex: c.item.hex)
          else
            const SizedBox.square(dimension: 36, child: Icon(Icons.block)),
        ],
      ),
      title: Text(slot.noClosePencil ? 'No close pencil' : nearest),
      subtitle: Text(
        slot.noClosePencil && c != null ? '$label · nearest: $nearest' : label,
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({super.key, required this.hex, this.size = 36});

  final String hex;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colorFromHex(hex),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
    );
  }
}
