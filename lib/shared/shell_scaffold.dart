// lib/shared/shell_scaffold.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'widgets/bottom_nav_widget.dart';

class ShellScaffold extends StatelessWidget {
  const ShellScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Gunakan navigationShell sebagai body untuk mendukung persistence state antar tab
      body: navigationShell,
      bottomNavigationBar: BottomNavWidget(navigationShell: navigationShell),
    );
  }
}
