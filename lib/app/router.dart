import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/extract/extract_screen.dart';
import '../features/pencils/pencils_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/swatches/swatches_screen.dart';
import '../features/wheel/wheel_screen.dart';
import '../ui/adaptive_scaffold.dart';
import 'routes.dart';

export 'routes.dart';

/// Builds the app router: a stateful shell with one branch per tab (order
/// matches [appDestinations]) plus a top-level `/settings` route that is
/// pushed on the root navigator, above the shell.
GoRouter createRouter({String initialLocation = AppRoutes.wheel}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AdaptiveScaffold(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.wheel,
                builder: (context, state) => const WheelScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.extract,
                builder: (context, state) => const ExtractScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.swatches,
                builder: (context, state) => const SwatchesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.pencils,
                builder: (context, state) => const PencilsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = createRouter();
  ref.onDispose(router.dispose);
  return router;
});
