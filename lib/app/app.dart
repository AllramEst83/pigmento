import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/settings/settings_repository.dart';
import '../ui/theme.dart';
import '../ui/themes/theme_registry.dart';
import '../ui/tokens/pigmento_tokens.dart';
import 'router.dart';

class PigmentoApp extends ConsumerWidget {
  const PigmentoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id =
        ref.watch(themeIdProvider).value ?? SettingsRepository.defaultThemeId;
    final selection = ThemeSelection.fromId(id);
    final reduceMotion = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    return MaterialApp.router(
      title: 'Pigmento',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(selection.lightTokens),
      darkTheme: buildTheme(selection.darkTokens),
      themeMode: selection.mode,
      themeAnimationDuration: reduceMotion ? Duration.zero : Motion.medium,
      themeAnimationCurve: Easings.standard,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
