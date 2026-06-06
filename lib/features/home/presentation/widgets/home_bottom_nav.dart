import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/theme/app_colors.dart';

class HomeBottomNav extends StatelessWidget {
  const HomeBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<HomeNavItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.length != 4) {
      throw ArgumentError('HomeBottomNav expects exactly 4 items');
    }
    return BottomAppBar(
      color: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 14,
      shadowColor: Colors.black.withValues(alpha: 0.06),
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      padding: EdgeInsets.zero,
      height: 66,
      child: Row(
        children: [
          Expanded(
            child: _NavTile(
              item: items[0],
              index: 0,
              currentIndex: currentIndex,
              onTap: onTap,
            ),
          ),
          Expanded(
            child: _NavTile(
              item: items[1],
              index: 1,
              currentIndex: currentIndex,
              onTap: onTap,
            ),
          ),
          const SizedBox(width: 68),
          Expanded(
            child: _NavTile(
              item: items[2],
              index: 2,
              currentIndex: currentIndex,
              onTap: onTap,
            ),
          ),
          Expanded(
            child: _NavTile(
              item: items[3],
              index: 3,
              currentIndex: currentIndex,
              onTap: onTap,
            ),
          ),
        ],
      ),
    );
  }
}

class HomeNavItem {
  const HomeNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.item,
    required this.index,
    required this.currentIndex,
    required this.onTap,
  });

  final HomeNavItem item;
  final int index;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final active = index == currentIndex;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onTap(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  tween: Tween(begin: 0, end: active ? 1 : 0),
                  builder: (_, t, _) {
                    return Transform.scale(
                      scale: 1.0 + t * 0.06,
                      child: Icon(
                        active ? item.activeIcon : item.icon,
                        size: 24,
                        color: Color.lerp(AppColors.grey, AppColors.black, t),
                      ),
                    );
                  },
                ),
                if (item.badgeCount > 0)
                  Positioned(
                    right: -8,
                    top: -4,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text(
                        item.badgeCount > 99 ? '99+' : '${item.badgeCount}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppColors.black : AppColors.grey,
              ),
              child: Text(item.label),
            ),
          ],
        ),
      ),
    );
  }
}

class HomeIcons {
  HomeIcons._();

  static final IconData home = PhosphorIconsRegular.house;
  static final IconData homeFill = PhosphorIconsFill.house;
  static final IconData orders = PhosphorIconsRegular.clipboardText;
  static final IconData ordersFill = PhosphorIconsFill.clipboardText;
  static final IconData notifications = PhosphorIconsRegular.bell;
  static final IconData notificationsFill = PhosphorIconsFill.bell;
  static final IconData profile = PhosphorIconsRegular.user;
  static final IconData profileFill = PhosphorIconsFill.user;
  static final IconData plus = PhosphorIconsBold.plus;
}
