import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pigmento/ui/themes/graphite_dark.dart';
import 'package:pigmento/ui/themes/graphite_light.dart';
import 'package:pigmento/ui/themes/theme_registry.dart';

void main() {
  test('Dark resolves to graphite_dark in dark mode', () {
    final s = ThemeSelection.fromId('graphite_dark');
    expect(s.mode, ThemeMode.dark);
    expect(s.darkTokens, graphiteDark);
    expect(s.lightTokens, graphiteLight);
  });

  test('Light resolves to graphite_light in light mode', () {
    final s = ThemeSelection.fromId('graphite_light');
    expect(s.mode, ThemeMode.light);
    expect(s.lightTokens, graphiteLight);
  });

  test('System follows the phone with the system pair', () {
    final s = ThemeSelection.fromId(systemThemeId);
    expect(s.mode, ThemeMode.system);
    expect(s.id, systemThemeId);
    expect(s.darkTokens, graphiteDark);
    expect(s.lightTokens, graphiteLight);
  });

  test('an unknown stored id falls back to Dark', () {
    final s = ThemeSelection.fromId('old_theme');
    expect(s.id, 'graphite_dark');
    expect(s.mode, ThemeMode.dark);
  });
}
