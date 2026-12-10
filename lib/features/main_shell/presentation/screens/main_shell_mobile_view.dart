import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/widgets/common/app_bottom_nav.dart';
import '../../../shop_settings/data/repositories/shop_settings_repository.dart';
import '../controllers/main_shell_controller.dart';
import '../widgets/shell_tab_body.dart';

class MainShellMobileView extends ConsumerWidget {
  const MainShellMobileView({super.key});

  static const Map<ShellTab, AppNavItem> _items = {
    ShellTab.home: AppNavItem(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: AppStrings.home),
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
    // Keeps the shop doc (shown in the admin site) in step with Shop settings.
    ref.watch(shopProfileSyncProvider);

    // Cashiers and staff don't get the dashboard (profit, expenses): they
    // start on Sell.
    final canManage = ref.watch(canManageShopProvider);
    final tabs = [for (final t in ShellTab.values) if (canManage || t != ShellTab.home) t];
    final homeTab = canManage ? ShellTab.home : ShellTab.sell;

    final selected = ref.watch(mainShellControllerProvider);
    final ctrl = ref.read(mainShellControllerProvider.notifier);
    final tab = tabs.contains(selected) ? selected : homeTab;
    if (tab != selected) WidgetsBinding.instance.addPostFrameCallback((_) => ctrl.select(tab));

    // Android back: go to the first tab, then leave the app.
    return PopScope(
      canPop: tab == homeTab,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ctrl.select(homeTab);
      },
      child: Scaffold(
        body: ShellTabBody(selected: tab),
        bottomNavigationBar: AppBottomNav(
          items: [for (final t in tabs) _items[t]!],
          selectedIndex: tabs.indexOf(tab),
          onSelected: (i) => ctrl.select(tabs[i]),
        ),
      ),
    );
  }
}
