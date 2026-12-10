import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/constants/app_info.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/app_bottom_nav.dart';
import '../../../../core/widgets/utility/tap_scale.dart';
import '../../../shop_settings/data/repositories/shop_settings_repository.dart';
import '../controllers/main_shell_controller.dart';
import '../widgets/shell_tab_body.dart';

/// Tablet shell: a side navigation rail instead of the bottom bar, so the
/// counter gets the full height of the screen. The rail shows labels next
/// to the icons on wide (landscape) tablets.
class MainShellTabView extends ConsumerWidget {
  const MainShellTabView({super.key});

  static const double _wideBreakpoint = 1100;

  static const Map<ShellTab, AppNavItem> _items = {
    ShellTab.home: AppNavItem(
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      label: AppStrings.home,
    ),
    ShellTab.products: AppNavItem(
      icon: Icons.medication_outlined,
      selectedIcon: Icons.medication_rounded,
      label: AppStrings.products,
    ),
    ShellTab.sell: AppNavItem(
      icon: Icons.point_of_sale_outlined,
      selectedIcon: Icons.point_of_sale_rounded,
      label: AppStrings.sell,
    ),
    ShellTab.invoices: AppNavItem(
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
      label: AppStrings.invoices,
    ),
    ShellTab.more: AppNavItem(icon: Icons.grid_view_outlined, selectedIcon: Icons.grid_view_rounded, label: AppStrings.more),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keeps the shop doc (shown in the admin site) in step with settings.
    ref.watch(shopProfileSyncProvider);

    // Cashiers and staff don't get the dashboard: they start on Sell.
    final canManage = ref.watch(canManageShopProvider);
    final tabs = [for (final t in ShellTab.values) if (canManage || t != ShellTab.home) t];
    final homeTab = canManage ? ShellTab.home : ShellTab.sell;

    final selected = ref.watch(mainShellControllerProvider);
    final ctrl = ref.read(mainShellControllerProvider.notifier);
    final tab = tabs.contains(selected) ? selected : homeTab;
    if (tab != selected) WidgetsBinding.instance.addPostFrameCallback((_) => ctrl.select(tab));

    final wide = MediaQuery.sizeOf(context).width >= _wideBreakpoint;

    return PopScope(
      canPop: tab == homeTab,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ctrl.select(homeTab);
      },
      child: Scaffold(
        body: Row(
          children: [
            _SideRail(
              items: [for (final t in tabs) _items[t]!],
              selectedIndex: tabs.indexOf(tab),
              extended: wide,
              onSelected: (i) => ctrl.select(tabs[i]),
            ),
            Expanded(child: ShellTabBody(selected: tab)),
          ],
        ),
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  final List<AppNavItem> items;
  final int selectedIndex;
  final bool extended;
  final ValueChanged<int> onSelected;

  const _SideRail({
    required this.items,
    required this.selectedIndex,
    required this.extended,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppDurations.medium,
      curve: Curves.easeOut,
      width: extended ? 208.0 : 92.0,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            const SizedBox(height: AppSizes.mdl),
            _Brand(extended: extended),
            const SizedBox(height: AppSizes.lg),
            for (var i = 0; i < items.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.smd, vertical: AppSizes.xs),
                child: _RailItem(
                  item: items[i],
                  selected: i == selectedIndex,
                  extended: extended,
                  onTap: () => onSelected(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  final bool extended;
  const _Brand({required this.extended});

  @override
  Widget build(BuildContext context) {
    final logo = Container(
      width: AppSizes.circleButton,
      height: AppSizes.circleButton,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      ),
      child: const Icon(Icons.local_pharmacy_rounded, color: AppColors.textOnPrimary),
    );
    if (!extended) return logo;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
      child: Row(
        children: [
          logo,
          const SizedBox(width: AppSizes.smd),
          const Expanded(
            child: Text(AppInfo.appName, style: AppTextStyles.titleBold, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  final AppNavItem item;
  final bool selected;
  final bool extended;
  final VoidCallback onTap;

  const _RailItem({required this.item, required this.selected, required this.extended, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;
    final icon = Icon(selected ? item.selectedIcon : item.icon, color: color, size: AppSizes.iconMd);
    final label = Text(
      item.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: color,
        fontSize: extended ? AppSizes.fontMd : AppSizes.fontXs,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: TapScale(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppDurations.medium,
          curve: Curves.easeOut,
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: extended ? AppSizes.md : AppSizes.xs,
            vertical: extended ? AppSizes.smd : AppSizes.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : AppColors.transparent,
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          ),
          child: extended
              ? Row(children: [icon, const SizedBox(width: AppSizes.smd), Expanded(child: label)])
              : Column(mainAxisSize: MainAxisSize.min, children: [icon, const SizedBox(height: AppSizes.xxs), label]),
        ),
      ),
    );
  }
}
