import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/presentation/screens/home_screen.dart';
import '../../transit/data/models/transit_line.dart';
import '../../transit/presentation/screens/transit_screen.dart';

/// The three main tabs: long distance trains, local trains and metro.
class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  // Built once and kept alive, so switching tabs does not reload anything.
  final _pages = const [
    HomeScreen(),
    TransitScreen(mode: TransitMode.local),
    TransitScreen(mode: TransitMode.metro),
  ];

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: pal.surface,
          indicatorColor: AppColors.accent.withValues(alpha: 0.18),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w800
                  : FontWeight.w600,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.train_outlined),
              selectedIcon: const Icon(Icons.train, color: AppColors.accent),
              label: context.tr('tab_trains'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.directions_railway_outlined),
              selectedIcon:
                  const Icon(Icons.directions_railway, color: AppColors.accent),
              label: context.tr('tab_local'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.subway_outlined),
              selectedIcon: const Icon(Icons.subway, color: AppColors.accent),
              label: context.tr('tab_metro'),
            ),
          ],
        ),
      ),
    );
  }
}
