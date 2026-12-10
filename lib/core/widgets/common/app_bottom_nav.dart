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

/// White bottom bar from the design: outlined grey icons, the active one
/// filled blue with a blue label. The active icon gently lifts.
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
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedSlide(
          offset: selected ? const Offset(0, -0.08) : Offset.zero,
          duration: AppDurations.medium,
          curve: Curves.easeOutBack,
          child: AnimatedSwitcher(
            duration: AppDurations.fast,
            transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
            child: Icon(
              selected ? item.selectedIcon : item.icon,
              key: ValueKey(selected),
              color: color,
              size: AppSizes.iconLg,
            ),
          ),
        ),
        const SizedBox(height: AppSizes.xs),
        AnimatedDefaultTextStyle(
          duration: AppDurations.fast,
          style: TextStyle(
            color: color,
            fontSize: AppSizes.fontMd,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            fontFamily: DefaultTextStyle.of(context).style.fontFamily,
          ),
          child: Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}
