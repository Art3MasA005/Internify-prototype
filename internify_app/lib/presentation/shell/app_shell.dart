import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../widgets/brand_mark.dart';

/// One bottom-navigation destination and the page it shows.
class NavTab {
  const NavTab({required this.key, required this.label, required this.icon, required this.selectedIcon, required this.page});

  /// Used by deep links to switch to this tab.
  final String key;
  final String label;
  final IconData icon, selectedIcon;
  final Widget page;
}

/// The frame around the main screens: brand app bar, bottom navigation, and the
/// current tab. Tabs stay alive (IndexedStack) so scroll position and forms are kept.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.tabs, required this.index, required this.onSelect, this.actions = const []});

  final List<NavTab> tabs;
  final int index;
  final ValueChanged<int> onSelect;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const BrandMark(),
          actions: [...actions, const SizedBox(width: 6)],
          shape: const Border(bottom: BorderSide(color: AppColors.border)),
        ),
        body: IndexedStack(index: index, children: [for (final t in tabs) t.page]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: onSelect,
          destinations: [
            for (final t in tabs) NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selectedIcon), label: t.label),
          ],
        ),
      );
}
