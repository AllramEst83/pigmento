import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/routes.dart';
import 'breakpoints.dart';

/// One top-level shell destination. The order matches the shell branches
/// in `app/router.dart`.
class AppDestination {
  const AppDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const List<AppDestination> appDestinations = [
  AppDestination(
    label: 'Wheel',
    icon: Icons.palette_outlined,
    selectedIcon: Icons.palette,
  ),
  AppDestination(
    label: 'Extract',
    icon: Icons.colorize_outlined,
    selectedIcon: Icons.colorize,
  ),
  AppDestination(
    label: 'Swatches',
    icon: Icons.grid_view_outlined,
    selectedIcon: Icons.grid_view,
  ),
  AppDestination(
    label: 'My pencils',
    icon: Icons.edit_outlined,
    selectedIcon: Icons.edit,
  ),
];

/// The walkthrough section for the shell branch at [index] (the order of
/// [appDestinations]).
String walkthroughSectionOfBranch(int index) => switch (index) {
  0 => 'wheel',
  1 => 'extract',
  2 => 'swatches',
  _ => 'pencils',
};

/// Shell scaffold that picks its navigation from the available width:
/// a bottom bar (compact), a rail (medium) or an extended rail (expanded).
class AdaptiveScaffold extends StatelessWidget {
  const AdaptiveScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      // Re-tapping the current tab returns to that branch's root.
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final windowClass = windowClassForWidth(MediaQuery.sizeOf(context).width);
    final selectedIndex = navigationShell.currentIndex;

    final appBar = AppBar(
      title: Text(appDestinations[selectedIndex].label),
      actions: [
        if (navigationShell.shellRouteContext.routerState.uri.path ==
            AppRoutes.pencils)
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            tooltip: 'Shopping list',
            onPressed: () => context.go(AppRoutes.shopping),
          ),
        IconButton(
          icon: const Icon(Icons.help_outline),
          tooltip: 'Help',
          onPressed: () => context.push(
            AppRoutes.walkthroughAt(walkthroughSectionOfBranch(selectedIndex)),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.settings_outlined),
          tooltip: 'Settings',
          onPressed: () => context.push(AppRoutes.settings),
        ),
      ],
    );

    if (windowClass == WindowClass.compact) {
      return Scaffold(
        appBar: appBar,
        body: navigationShell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: _onDestinationSelected,
          destinations: [
            for (final d in appDestinations)
              NavigationDestination(
                icon: Icon(d.icon),
                selectedIcon: Icon(d.selectedIcon),
                label: d.label,
              ),
          ],
        ),
      );
    }

    final extended = windowClass == WindowClass.expanded;
    return Scaffold(
      appBar: appBar,
      body: Row(
        children: [
          NavigationRail(
            extended: extended,
            labelType: extended
                ? NavigationRailLabelType.none
                : NavigationRailLabelType.all,
            selectedIndex: selectedIndex,
            onDestinationSelected: _onDestinationSelected,
            destinations: [
              for (final d in appDestinations)
                NavigationRailDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon),
                  label: Text(d.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}
