import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

import 'package:pixelarticons/pixel.dart';

class BottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool showFocusBadge;

  const BottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.showFocusBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: currentIndex,
      onDestinationSelected: onTap,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      indicatorColor: AppColors.primary.withValues(alpha: 0.15),
      destinations: [
        NavigationDestination(
          icon: Badge(
            isLabelVisible: showFocusBadge,
            smallSize: 8,
            backgroundColor: AppColors.accent,
            child: const Icon(Pixel.hourglass),
          ),
          selectedIcon: Badge(
            isLabelVisible: showFocusBadge,
            smallSize: 8,
            backgroundColor: AppColors.accent,
            child: const Icon(Pixel.hourglass, color: AppColors.primary),
          ),
          label: 'Focus',
        ),
        const NavigationDestination(
          icon: Icon(Pixel.buildings),
          selectedIcon: Icon(Pixel.buildings, color: AppColors.primary),
          label: 'City',
        ),
        const NavigationDestination(
          icon: Icon(Pixel.chartbar),
          selectedIcon: Icon(Pixel.chartbar, color: AppColors.primary),
          label: 'Stats',
        ),
        const NavigationDestination(
          icon: Icon(Pixel.user),
          selectedIcon: Icon(Pixel.user, color: AppColors.primary),
          label: 'Profile',
        ),
      ],
    );
  }
}
