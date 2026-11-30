import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/nav_badges.dart';
import '../app/routes.dart';
import '../core/harmony/harmony_engine.dart' show WheelModel;
import '../data/settings/settings_repository.dart';
import 'breakpoints.dart';
import 'tokens/glyphs.dart';
import 'tokens/pigmento_tokens.dart';

/// One top-level shell destination. The order matches the shell branches
/// in `app/router.dart`.
class AppDestination {
  const AppDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final Widget icon;
  final Widget selectedIcon;
}

const List<AppDestination> appDestinations = [
  AppDestination(
    label: 'Wheel',
    icon: PigmentoGlyph(PigmentoGlyphType.wheel),
    selectedIcon: PigmentoGlyph(PigmentoGlyphType.wheel),
  ),
  AppDestination(
    label: 'Extract',
    icon: Icon(Icons.colorize_outlined),
    selectedIcon: Icon(Icons.colorize),
  ),
  AppDestination(
    label: 'Swatches',
    icon: Icon(Icons.grid_view_outlined),
    selectedIcon: Icon(Icons.grid_view),
  ),
  AppDestination(
    label: 'My pencils',
    icon: Icon(Icons.edit_outlined),
    selectedIcon: Icon(Icons.edit),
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
/// a bottom bar (compact), a rail (medium) or an extended rail with the
/// wordmark (expanded). The app bar gains a hairline once content scrolls
/// under it.
class AdaptiveScaffold extends ConsumerStatefulWidget {
  const AdaptiveScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AdaptiveScaffold> createState() => _AdaptiveScaffoldState();
}

class _AdaptiveScaffoldState extends ConsumerState<AdaptiveScaffold> {
  bool _scrolledUnder = false;

  StatefulNavigationShell get _shell => widget.navigationShell;

  void _onDestinationSelected(int index) {
    if (index != _shell.currentIndex) _scrolledUnder = false;
    _shell.goBranch(
      index,
      // Re-tapping the current tab returns to that branch's root.
      initialLocation: index == _shell.currentIndex,
    );
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
      final under = n.metrics.extentBefore > 0;
      if (under != _scrolledUnder) setState(() => _scrolledUnder = under);
    }
    return false;
  }

  /// [icon] with a 6 dp dot when [on]; the dot is announced as [meaning].
  Widget _badged(Widget icon, bool on, String meaning) {
    if (!on) return icon;
    return Semantics(
      label: meaning,
      child: Badge(
        smallSize: 6,
        backgroundColor: Theme.of(context).colorScheme.onSurface,
        child: icon,
      ),
    );
  }

  List<(AppDestination, Widget, Widget)> _destinations() {
    final badges = ref.watch(navBadgesProvider);
    return [
      for (final (i, d) in appDestinations.indexed)
        () {
          final (on, meaning) = switch (i) {
            2 => (badges.swatches, 'Some swatches have pencils not owned'),
            3 => (badges.pencils, 'The shopping list has suggestions'),
            _ => (false, ''),
          };
          return (
            d,
            _badged(d.icon, on, meaning),
            _badged(d.selectedIcon, on, meaning),
          );
        }(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final windowClass = windowClassForWidth(MediaQuery.sizeOf(context).width);
    final selectedIndex = _shell.currentIndex;
    final hairline = BorderSide(color: scheme.outlineVariant);

    final appBar = AppBar(
      title: Text(appDestinations[selectedIndex].label),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: SizedBox(
          key: const ValueKey('app-bar-hairline'),
          height: 1,
          child: ColoredBox(
            color: _scrolledUnder ? scheme.outlineVariant : Colors.transparent,
          ),
        ),
      ),
      actions: [
        if (_shell.shellRouteContext.routerState.uri.path == AppRoutes.pencils)
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            tooltip: 'Shopping list',
            onPressed: () => context.go(AppRoutes.shopping),
          ),
        if (selectedIndex == 0) const _ModelBadge(),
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
    final body = NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: _shell,
    );
    final destinations = _destinations();

    if (windowClass == WindowClass.compact) {
      return Scaffold(
        appBar: appBar,
        body: body,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(border: Border(top: hairline)),
          child: NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: _onDestinationSelected,
            destinations: [
              for (final (d, icon, selectedIcon) in destinations)
                NavigationDestination(
                  icon: icon,
                  selectedIcon: selectedIcon,
                  label: d.label,
                ),
            ],
          ),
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
            minExtendedWidth: Sizes.railExtended,
            // The extended rail marks the row with a tonal indicator.
            indicatorColor: extended ? scheme.primaryContainer : null,
            selectedIconTheme: extended
                ? IconThemeData(color: scheme.onPrimaryContainer)
                : null,
            labelType: extended
                ? NavigationRailLabelType.none
                : NavigationRailLabelType.all,
            leading: extended
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.s2,
                      Space.s2,
                      Space.s2,
                      Space.s4,
                    ),
                    child: SizedBox(
                      width: Sizes.railExtended - Space.s8,
                      child: Text(
                        'Pigmento',
                        key: const ValueKey('rail-wordmark'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  )
                : null,
            selectedIndex: selectedIndex,
            onDestinationSelected: _onDestinationSelected,
            destinations: [
              for (final (d, icon, selectedIcon) in destinations)
                NavigationRailDestination(
                  icon: icon,
                  selectedIcon: selectedIcon,
                  label: Text(d.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// "Model RYB" / "Model OKLCH" in the Wheel's app bar; opens Settings.
class _ModelBadge extends ConsumerWidget {
  const _ModelBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model =
        ref.watch(wheelModelProvider).value ??
        SettingsRepository.defaultWheelModel;
    final name = switch (model) {
      WheelModel.ryb => 'RYB',
      WheelModel.oklch => 'OKLCH',
    };
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: 'Wheel model',
      child: InkWell(
        key: const ValueKey('wheel-model-badge'),
        borderRadius: BorderRadius.circular(Radii.md),
        onTap: () => context.push(AppRoutes.settings),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.touch),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                border: Border.all(color: scheme.outline),
                borderRadius: BorderRadius.circular(Radii.sm),
              ),
              child: Text(
                'Model $name',
                semanticsLabel: 'Wheel model $name',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
