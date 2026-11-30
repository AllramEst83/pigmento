import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/theme.dart';
import '../ui/themes/graphite_dark.dart';
import '../ui/themes/graphite_light.dart';
import 'router.dart';

class PigmentoApp extends ConsumerWidget {
  const PigmentoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Pigmento',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(graphiteLight),
      darkTheme: buildTheme(graphiteDark),
      // Dark only until the Settings story adds a theme choice.
      themeMode: ThemeMode.dark,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
