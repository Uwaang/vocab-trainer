import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/navigation/app_router.dart';
import 'package:flutter_app/common/extension/build_context.dart';

@RoutePage()
class RootPage extends StatelessWidget {
  const RootPage({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final destinations = [
      (icon: Icons.home_outlined, selectedIcon: Icons.home, label: context.locale.navHome),
      (icon: Icons.menu_book_outlined, selectedIcon: Icons.menu_book, label: context.locale.navWordbook),
      (icon: Icons.insights_outlined, selectedIcon: Icons.insights, label: context.locale.navStats),
      (icon: Icons.settings_outlined, selectedIcon: Icons.settings, label: context.locale.navSettings),
    ];

    return AutoTabsRouter(
      routes: const [HomeRoute(), WordbookRoute(), StatsRoute(), SettingsRoute()],
      homeIndex: 0,
      builder: (context, child) {
        final tabsRouter = AutoTabsRouter.of(context);

        // Use available layout width, not the current platform. This also
        // adapts when a desktop window or browser is resized at runtime.
        return LayoutBuilder(
          builder: (context, constraints) {
            final useRail = constraints.maxWidth >= 600;

            return Scaffold(
              body: useRail
                  ? Row(
                      children: [
                        SafeArea(
                          right: false,
                          child: NavigationRail(
                            selectedIndex: tabsRouter.activeIndex,
                            onDestinationSelected: tabsRouter.setActiveIndex,
                            labelType: NavigationRailLabelType.all,
                            destinations: [
                              for (final d in destinations)
                                NavigationRailDestination(
                                  icon: Icon(d.icon),
                                  selectedIcon: Icon(d.selectedIcon),
                                  label: Text(d.label),
                                ),
                            ],
                          ),
                        ),
                        const VerticalDivider(width: 1),
                        Expanded(child: child),
                      ],
                    )
                  : child,
              bottomNavigationBar: useRail
                  ? null
                  : NavigationBar(
                      selectedIndex: tabsRouter.activeIndex,
                      onDestinationSelected: tabsRouter.setActiveIndex,
                      destinations: [
                        for (final d in destinations)
                          NavigationDestination(icon: Icon(d.icon), selectedIcon: Icon(d.selectedIcon), label: d.label),
                      ],
                    ),
            );
          },
        );
      },
    );
  }
}
