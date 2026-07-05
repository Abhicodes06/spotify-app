import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Four-tab shell: Home, Search, Library, Profile.
class CustomBottomNav extends StatelessWidget {
  const CustomBottomNav({
    super.key,
    required this.index,
    required this.onChanged,
  });

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return NavigationBarTheme(
      data: NavigationBarThemeData(
        indicatorColor: AppColors.accent.withValues(alpha: .28),
      ),
      child: NavigationBar(
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        selectedIndex: index,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_rounded),
            selectedIcon: Icon(Icons.home_rounded, color: AppColors.accent),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_rounded),
            selectedIcon: Icon(Icons.search_rounded, color: AppColors.accent),
            label: 'Search',
          ),
          NavigationDestination(
            icon: Icon(Icons.library_music_rounded),
            selectedIcon:
                Icon(Icons.library_music_rounded, color: AppColors.accent),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: AppColors.accent),
            label: 'Profile',
          ),
        ],
        onDestinationSelected: onChanged,
      ),
    );
  }
}
