// lib/shared/widgets/bottom_nav_widget.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/route_constants.dart';

class BottomNavWidget extends StatelessWidget {
  const BottomNavWidget({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _items = [
    _NavItem(RouteConstants.home,    'Home',   Icons.home_outlined,    Icons.home_rounded),
    _NavItem(RouteConstants.todos,   'Todos',  Icons.task_outlined,    Icons.task_rounded),
    _NavItem(RouteConstants.profile, 'Profil', Icons.person_outlined,  Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: navigationShell.currentIndex,
      onDestinationSelected: (index) {
        navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        );
      },
      destinations: _items.map((item) {
        final isSelected = _items.indexOf(item) == navigationShell.currentIndex;
        return NavigationDestination(
          icon: Icon(item.icon),
          selectedIcon: Icon(item.activeIcon),
          label: item.label,
        );
      }).toList(),
    );
  }
}

class _NavItem {
  const _NavItem(this.route, this.label, this.icon, this.activeIcon);

  final String route;
  final String label;
  final IconData icon;
  final IconData activeIcon;
}
