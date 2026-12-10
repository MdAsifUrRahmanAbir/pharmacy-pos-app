import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_sizes.dart';
import '../utility/tap_scale.dart';

class AppNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const AppNavItem({required this.icon, required this.selectedIcon, required this.label});
}

/// White bottom bar with a hairline top border. The active tab gets a
/// teal bar along the top edge, a filled icon and a teal label.
class AppBottomNav extends StatelessWidget {
  final List<AppNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const AppBottomNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: AppSizes.bottomNavHeight,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: TapScale(
                    onTap: () => onSelected(i),
                    pressedScale: 0.9,
                    child: _NavCell(item: items[i], selected: i == selectedIndex),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavCell extends StatelessWidget {
  final AppNavItem item;
  final bool selected;

  const _NavCell({required this.item, required this.selected});

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;
    return Column(
      children: [
        Align(
          alignment: Alignment.topCenter,
          child: AnimatedContainer(
            duration: AppDurations.medium,
            curve: Curves.easeOut,
            width: selected ? AppSizes.xl : 0,
            height: AppSizes.navIndicator,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppSizes.navIndicator)),
            ),
          ),
        ),
        const Spacer(),
        AnimatedSwitcher(
            duration: AppDurations.fast,
            transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
          child: Icon(
            selected ? item.selectedIcon : item.icon,
            key: ValueKey(selected),
            color: color,
            size: AppSizes.iconMd + 2,
          ),
        ),
        const SizedBox(height: AppSizes.xxs),
        AnimatedDefaultTextStyle(
          duration: AppDurations.fast,
          style: TextStyle(
            color: color,
            fontSize: AppSizes.fontXs + 1,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            fontFamily: DefaultTextStyle.of(context).style.fontFamily,
          ),
          child: Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        const Spacer(),
      ],
    );
  }
}
