import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/ui/theme.dart';

void main() {
  test('AppTheme.dark is Material 3 and dark', () {
    final theme = AppTheme.dark();
    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.brightness, Brightness.dark);
  });

  test('AppTheme.light is Material 3 and light', () {
    final theme = AppTheme.light();
    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.brightness, Brightness.light);
  });

  test('both themes come from the same graphite seed and stay low-chroma', () {
    final dark = AppTheme.dark().colorScheme;
    final light = AppTheme.light().colorScheme;
    final seeded = ColorScheme.fromSeed(
      seedColor: AppTheme.seed,
      dynamicSchemeVariant: DynamicSchemeVariant.neutral,
    );
    expect(light.primary, seeded.primary);
    expect(dark.primary, isNot(light.primary));

    // Primary should be close to grey: small spread between RGB channels.
    for (final c in [dark.primary, light.primary]) {
      final channels = [c.r, c.g, c.b];
      final spread =
          channels.reduce((a, b) => a > b ? a : b) -
          channels.reduce((a, b) => a < b ? a : b);
      expect(spread, lessThan(0.15), reason: '$c is too saturated');
    }
  });
}
