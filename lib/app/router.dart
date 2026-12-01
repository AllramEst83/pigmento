import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/debug/color_match_debug_screen.dart';
import '../features/extract/extract_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/pencils/collection_providers.dart';
import '../features/pencils/pencils_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shopping/shopping_screen.dart';
import '../features/swatches/swatches_screen.dart';
import '../features/walkthrough/walkthrough_screen.dart';
import '../features/wheel/wheel_screen.dart';
import '../ui/adaptive_scaffold.dart';
import '../ui/tokens/glyphs.dart';
import '../ui/tokens/pigmento_tokens.dart';
import 'routes.dart';

export 'routes.dart';

/// Builds the app router: a stateful shell with one branch per tab (order
/// matches [appDestinations]) plus top-level `/settings` and `/debug/match`
/// routes that are pushed on the root navigator, above the shell, and the
/// `/onboarding` and splash routes outside the shell.
GoRouter createRouter({
  String initialLocation = AppRoutes.wheel,
  GoRouterRedirect? redirect,
  Listenable? refreshListenable,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    redirect: redirect,
    refreshListenable: refreshListenable,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const _SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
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
                routes: [
                  GoRoute(
                    path: ':id',
                    // One page key for every swatch id: going from one swatch
                    // to another (e.g. to a duplicate) updates the page in
                    // place instead of animating a new page in.
                    pageBuilder: (context, state) => MaterialPage(
                      key: const ValueKey('swatch-detail'),
                      child: SwatchRoute(
                        id: int.tryParse(state.pathParameters['id']!),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.pencils,
                builder: (context, state) => const PencilsScreen(),
                routes: [
                  GoRoute(
                    path: 'shopping',
                    builder: (context, state) => const ShoppingScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.walkthrough,
        builder: (context, state) => WalkthroughScreen(
          sectionId: state.uri.queryParameters['section'],
          afterSetup: state.uri.queryParameters['setup'] == '1',
        ),
      ),
      GoRoute(
        path: AppRoutes.debugMatch,
        builder: (context, state) => const ColorMatchDebugScreen(),
      ),
    ],
  );
}

/// First-launch gating: where to send [location] given the collection
/// [status], or null to stay.
///
/// No valid collection → onboarding; a valid one → never onboarding or the
/// splash. While the first load is pending, wait on the splash.
String? collectionGateRedirect(
  AsyncValue<CollectionStatus> status,
  String location,
) {
  String? goTo(String target) => location == target ? null : target;

  // The walkthrough opens straight after onboarding, possibly before the
  // new collection has loaded; it never needs the gate.
  if (Uri.parse(location).path == AppRoutes.walkthrough) return null;

  return switch (status.value) {
    CollectionReady() =>
      location == AppRoutes.onboarding || location == AppRoutes.splash
          ? AppRoutes.wheel
          : null,
    CollectionMissing() => goTo(AppRoutes.onboarding),
    // Never strand the user on the blank splash: onboarding lets them
    // pick a system and box again (it shows its own errors if the systems
    // cannot be loaded either).
    null when status.hasError => goTo(AppRoutes.onboarding),
    null => goTo(AppRoutes.splash),
  };
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(collectionStatusProvider, (_, _) => refresh.value++);
  final router = createRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) => collectionGateRedirect(
      ref.read(collectionStatusProvider),
      state.matchedLocation,
    ),
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

/// Shown while the collection gate decides where to go. Blank at first (the
/// system splash covers it); past 400 ms it shows the mark, a 2 dp bar and
/// "Loading your collection…".
class _SplashScreen extends StatefulWidget {
  const _SplashScreen();

  @override
  State<_SplashScreen> createState() => _SplashScreenState();
}

/// How long the splash stays blank before it shows progress.
const Duration splashProgressDelay = Duration(milliseconds: 400);

/// The splash's progress text.
const String splashLoadingText = 'Loading your collection…';

class _SplashScreenState extends State<_SplashScreen> {
  Timer? _timer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(splashProgressDelay, () {
      if (mounted) setState(() => _slow = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_slow) return const Scaffold();
    final theme = Theme.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      body: Center(
        child: Column(
          key: const ValueKey('splash-progress'),
          mainAxisSize: MainAxisSize.min,
          children: [
            const PigmentoGlyph(PigmentoGlyphType.wheel, size: 56),
            const SizedBox(height: Space.s6),
            SizedBox(
              width: 160,
              child: LinearProgressIndicator(
                minHeight: 2,
                // A still bar with reduced motion.
                value: reduce ? 0.5 : null,
              ),
            ),
            const SizedBox(height: Space.s3),
            Text(
              splashLoadingText,
              style: theme.textTheme.bodySmall!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
