import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/core/color/oklab.dart';
import 'package:pigmento/ui/theme.dart';
import 'package:pigmento/ui/themes/theme_registry.dart';
import 'package:pigmento/ui/tokens/pigmento_colors.dart';
import 'package:pigmento/ui/tokens/pigmento_tokens.dart';

/// The contract every registered theme must meet (docs/design/design-system/
/// 01-themes.md, "Rules every theme must meet").

String _hex(Color c) {
  String h(double v) =>
      (v * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  return '#${h(c.r)}${h(c.g)}${h(c.b)}'.toUpperCase();
}

double _chroma(Color c) => OkLab.fromHex(_hex(c)).toOkLch().c;

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

const _surfaces = [
  'surface',
  'surface-dim',
  'surface-container-lowest',
  'surface-container-low',
  'surface-container',
  'surface-container-high',
  'surface-container-highest',
];

/// README › Contrast: (foreground, background, minimum).
const _pairs = [
  ('on-surface', 'surface', 4.5),
  ('on-surface-variant', 'surface', 4.5),
  ('on-surface-variant', 'surface-container-low', 4.5),
  ('on-surface-variant', 'surface-container', 4.5),
  ('on-surface-variant', 'surface-container-high', 4.5),
  ('outline', 'surface', 3.0),
  ('outline', 'surface-container', 3.0),
  ('on-primary', 'primary', 4.5),
  ('primary', 'surface', 3.0),
  ('on-primary-container', 'primary-container', 4.5),
  ('grade-great', 'surface', 4.5),
  ('grade-close', 'surface', 4.5),
  ('grade-far', 'surface', 4.5),
  ('grade-great', 'surface-container-low', 4.5),
  ('grade-close', 'surface-container-low', 4.5),
  ('grade-far', 'surface-container-low', 4.5),
  ('grade-far', 'warning-container', 4.5),
  ('on-warning-container', 'warning-container', 4.5),
  ('on-surface', 'warning-container', 4.5),
  ('inverse-on-surface', 'inverse-surface', 4.5),
  ('inverse-primary', 'inverse-surface', 4.5),
  ('on-error-container', 'error-container', 4.5),
  ('focus-ring', 'surface', 3.0),
  ('wheel-tick', 'surface', 4.5),
  ('wheel-pointer', 'surface', 3.0),
  ('on-paper', 'paper', 4.5),
  ('on-paper-variant', 'paper', 4.5),
];

void main() {
  test('the registry has unique ids and the system pair is registered', () {
    final ids = pigmentoThemes.map((s) => s.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(themeById(systemPair.dark)!.tokens.brightness, Brightness.dark);
    expect(themeById(systemPair.light)!.tokens.brightness, Brightness.light);
    expect(themeById('nope'), isNull);
  });

  test('graphite themes match tokens.json role for role', () {
    final json = jsonDecode(
      File('docs/design/design-system/tokens.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final tokens = (json['color'] as Map)['tokens'] as List;
    final byMode = {
      'dark': themeById('graphite_dark')!.tokens.roles,
      'light': themeById('graphite_light')!.tokens.roles,
    };
    expect(byMode['dark']!.length, tokens.length);
    for (final t in tokens) {
      final name = t['name'] as String;
      for (final mode in ['dark', 'light']) {
        final want = (t['value'][mode] as String).toUpperCase();
        final got = byMode[mode]![name];
        expect(got, isNotNull, reason: '$name missing');
        final alpha = (got!.a * 255).round();
        final gotHex = want.length == 9
            ? '${_hex(got)}${alpha.toRadixString(16).padLeft(2, '0')}'
                  .toUpperCase()
            : _hex(got);
        expect(gotHex, want, reason: '$mode $name');
      }
    }
  });

  for (final spec in pigmentoThemes) {
    final roles = spec.tokens.roles;
    group(spec.id, () {
      test('id and roles are complete', () {
        expect(spec.id, spec.tokens.id);
        expect(spec.id, matches(RegExp(r'^[a-z]+_(dark|light)$')));
        expect(roles.length, 48);
      });

      test('surfaces behind swatches are neutral (chroma ≤ 0.010)', () {
        for (final name in _surfaces) {
          expect(
            _chroma(roles[name]!),
            lessThanOrEqualTo(0.010),
            reason: '${spec.id} $name',
          );
        }
      });

      test('primary is graphite (chroma ≤ 0.04)', () {
        expect(_chroma(spec.tokens.primary), lessThanOrEqualTo(0.04));
      });

      test('paper is white and on-paper reads at 7:1', () {
        expect(spec.tokens.paper, const Color(0xFFFFFFFF));
        expect(
          _contrast(spec.tokens.onPaper, spec.tokens.paper),
          greaterThanOrEqualTo(7),
        );
      });

      test('every README contrast pair meets its minimum', () {
        for (final (fg, bg, min) in _pairs) {
          expect(
            _contrast(roles[fg]!, roles[bg]!),
            greaterThanOrEqualTo(min),
            reason: '${spec.id} $fg on $bg',
          );
        }
      });

      test('error is not a grade colour', () {
        for (final g in ['grade-great', 'grade-close', 'grade-far']) {
          expect(roles[g], isNot(spec.tokens.error), reason: g);
        }
      });

      test('buildTheme wires the tokens', () {
        final theme = buildTheme(spec.tokens);
        expect(theme.useMaterial3, isTrue);
        expect(theme.brightness, spec.tokens.brightness);
        expect(theme.colorScheme.surface, spec.tokens.surface);
        expect(theme.colorScheme.primary, spec.tokens.primary);
        expect(theme.colorScheme.surfaceTint, const Color(0x00000000));
        expect(theme.textTheme.bodyMedium!.fontFamily, 'NotoSans');
        expect(
          theme.extension<PigmentoColors>()!.gradeFar,
          spec.tokens.gradeFar,
        );
      });
    });
  }

  test('the contract catches a tinted surface', () {
    // A warm surface well beyond the neutral limit.
    expect(_chroma(const Color(0xFF3A2A1A)), greaterThan(0.010));
  });

  test('space, radius and motion constants follow tokens.json', () {
    expect(Space.s4, 16);
    expect(Radii.md, 6);
    expect(Motion.long, const Duration(milliseconds: 300));
    expect(Sizes.sidePanel, 320);
  });
}
