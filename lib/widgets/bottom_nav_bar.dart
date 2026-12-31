import 'package:flutter/material.dart';

import '../providers/locale_provider.dart';
import '../theme/app_colors.dart';

class BottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final LocaleProvider localeProvider;

  const BottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
    required this.localeProvider,
  });

  bool get isArabic => localeProvider.isArabic;

  static const List<_NavItem> items = [
    _NavItem(
      label: 'Home',
      icon: Icons.home_rounded,
      activeIcon: Icons.home_rounded,
    ),
    _NavItem(
      label: 'Favorites',
      icon: Icons.favorite_border_rounded,
      activeIcon: Icons.favorite_rounded,
    ),
    _NavItem(
      label: 'Borrow Request',
      icon: Icons.shopping_bag_outlined,
      activeIcon: Icons.shopping_bag_rounded,
    ),
    _NavItem(
      label: 'My Loans',
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
    ),
    _NavItem(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
  ];

  String _label(String label) {
    if (!isArabic) return label;

    switch (label) {
      case 'Home':
        return 'الرئيسية';
      case 'Favorites':
        return 'المفضلة';
      case 'Borrow Request':
        return 'طلب استعارة';
      case 'My Loans':
        return 'إعاراتي';
      case 'Profile':
        return 'حسابي';
      default:
        return label;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.lightBrown,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.lightBrown.withOpacity(0.18),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: List.generate(items.length, (index) {
          final item = items[index];
          final isSelected = selectedIndex == index;

          return Expanded(
            child: InkWell(
              onTap: () => onItemSelected(index),
              borderRadius: BorderRadius.circular(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isSelected ? item.activeIcon : item.icon,
                    color: isSelected
                        ? AppColors.secondary
                        : AppColors.white.withOpacity(0.75),
                    size: 23,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _label(item.label),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? AppColors.white
                          : AppColors.white.withOpacity(0.75),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}
