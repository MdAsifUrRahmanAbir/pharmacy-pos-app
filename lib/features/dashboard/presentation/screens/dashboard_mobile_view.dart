import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/session/access_guard.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../../routes/route_names.dart';
import '../../../common_models/shop_settings_model.dart';
import '../../../invoices/presentation/widgets/invoice_tile.dart';
import '../../../main_shell/presentation/controllers/main_shell_controller.dart';
import '../../../reports/presentation/widgets/sales_chart_card.dart';
import '../../../products/data/repositories/products_repository.dart';
import '../../../sell/presentation/controllers/sell_filter_controller.dart';
import '../../../shop_settings/data/repositories/shop_settings_repository.dart';
import '../controllers/dashboard_controller.dart';
import '../states/dashboard_data.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/expiry_alert_card.dart';
import '../widgets/low_stock_sheet.dart';
import '../widgets/attention_card.dart';
import '../widgets/kpi_tile.dart';
import '../widgets/quick_action_grid.dart';
import '../widgets/setup_banner.dart';
import '../widgets/subscription_banner.dart';

/// Home: teal header with today's sales, key-number tiles, shortcut grid,
/// what needs attention (stock, dues, expiry), weekly chart, recent sales.
class DashboardMobileView extends ConsumerWidget {
  const DashboardMobileView({super.key});

  void _tab(WidgetRef ref, ShellTab tab) => ref.read(mainShellControllerProvider.notifier).select(tab);

  void _showAlerts(BuildContext context, WidgetRef ref, DashboardData? data) {
    CustomBottomSheet.show<void>(
      context,
      title: AppStrings.lowStockAlerts,
      child: LowStockSheet(
        products: data?.lowStock ?? const [],
        onOpen: (p) {
          if (AccessGuard.canManage(context, ref)) context.push(RouteNames.productForm, extra: p);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopSettingsProvider).value ?? const ShopSettingsModel();
    final dataAsync = ref.watch(dashboardProvider);
    final subscription = ref.watch(authSessionControllerProvider.select((s) => s.subscription));
    final data = dataAsync.value;
    final name = shop.shopName.isNotEmpty ? shop.shopName : shop.ownerName;
    final products = ref.watch(productsStreamProvider).value;
    final hasExpiryAlerts = products?.any((p) => p.hasExpiredStock || p.isExpiringSoon) ?? false;
    final canManage = AccessGuard.canManage;
    const pad = EdgeInsets.symmetric(horizontal: AppSizes.mdl);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Light status-bar icons over the teal header.
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: AppColors.transparent),
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSizes.xl),
        children: [
          DashboardHeader(
            name: name,
            logo: shop.logoBytes,
            hasAlerts: (data?.lowStock.isNotEmpty ?? false) || hasExpiryAlerts,
            onSearch: () => _tab(ref, ShellTab.sell),
            onAlerts: () => _showAlerts(context, ref, data),
            todaySales: data?.today.totalSales,
            summary: data == null ? '' : '${data.today.orders} ${AppStrings.orders.toLowerCase()} · ${AppStrings.profit} ${CurrencyFormatter.format(data.today.netProfit)}',
          ),
          if (SubscriptionBanner.shouldShow(subscription)) ...[
            const SizedBox(height: AppSizes.md),
            Padding(
              padding: pad,
              child: FadeSlideIn(
                child: SubscriptionBanner(
                  subscription: subscription,
                  onTap: () => context.push(RouteNames.subscription),
                ),
              ),
            ),
          ],
          if (!shop.isConfigured && ref.watch(shopSettingsProvider).hasValue) ...[
            const SizedBox(height: AppSizes.md),
            Padding(padding: pad, child: SetupBanner(onTap: () => context.push(RouteNames.shopSettings))),
          ],
          const SizedBox(height: AppSizes.mdl),
          Padding(
            padding: pad,
            child: dataAsync.when(
              loading: () => const SkeletonBox(height: AppSizes.kpiTileHeight * 2 + AppSizes.sm),
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(dashboardProvider)),
              data: (d) => FadeSlideIn(index: 1, child: _KpiGrid(data: d, onTab: (t) => _tab(ref, t))),
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          Padding(padding: pad, child: Text(AppStrings.quickActions.toUpperCase(), style: AppTextStyles.overline)),
          const SizedBox(height: AppSizes.sm),
          Padding(
            padding: pad,
            child: FadeSlideIn(
              index: 2,
              child: QuickActionGrid(
                actions: [
                  QuickAction(icon: Icons.point_of_sale_rounded, label: AppStrings.newSale, onTap: () => _tab(ref, ShellTab.sell)),
                  QuickAction(
                    icon: Icons.medication_rounded,
                    label: AppStrings.addProduct,
                    onTap: () { if (canManage(context, ref)) context.push(RouteNames.productForm); },
                  ),
                  QuickAction(icon: Icons.people_alt_outlined, label: AppStrings.customers, onTap: () => context.push(RouteNames.customers)),
                  QuickAction(icon: Icons.account_balance_wallet_outlined, label: AppStrings.expense, onTap: () => context.push(RouteNames.expenses)),
                  QuickAction(icon: Icons.local_shipping_outlined, label: AppStrings.suppliers, onTap: () => context.push(RouteNames.suppliers)),
                  QuickAction(icon: Icons.bar_chart_rounded, label: AppStrings.reports, onTap: () => context.push(RouteNames.reports)),
                ],
              ),
            ),
          ),
          if (data != null) ...[
            const SizedBox(height: AppSizes.lg),
            Padding(padding: pad, child: Text(AppStrings.needsAttention.toUpperCase(), style: AppTextStyles.overline)),
            const SizedBox(height: AppSizes.sm),
            Padding(
              padding: pad,
              child: FadeSlideIn(
                index: 3,
                child: AttentionCard(
                  items: [
                    AttentionItem(
                      icon: Icons.inventory_2_outlined,
                      title: AppStrings.lowStockAlerts,
                      subtitle: data.lowStock.isEmpty
                          ? AppStrings.stockHealthy
                          : '${data.lowStock.length} ${AppStrings.lowStockItems}',
                      alert: data.lowStock.isNotEmpty,
                      onTap: () {
                        if (data.lowStock.isEmpty) {
                          _tab(ref, ShellTab.products);
                        } else {
                          _showAlerts(context, ref, data);
                        }
                      },
                    ),
                    AttentionItem(
                      icon: Icons.request_quote_outlined,
                      title: AppStrings.customerDues,
                      subtitle: data.customersDue > 0
                          ? '${AppStrings.due} ${CurrencyFormatter.format(data.customersDue)} · ${data.customerCount} ${AppStrings.people}'
                          : AppStrings.noDues,
                      alert: data.customersDue > 0,
                      onTap: () => context.push(RouteNames.customers),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (products != null && products.isNotEmpty) ...[
            const SizedBox(height: AppSizes.sm),
            Padding(
              padding: pad,
              child: FadeSlideIn(
                index: 4,
                child: ExpiryAlertCard(
                  products: products,
                  onTap: () {
                    ref.read(productsFilterProvider.notifier).setCategory(AppStrings.expiringFilter);
                    _tab(ref, ShellTab.products);
                  },
                ),
              ),
            ),
          ],
          if (data != null) ...[
            const SizedBox(height: AppSizes.lg),
            Padding(
              padding: pad,
              child: FadeSlideIn(
                index: 5,
                child: SalesChartCard(
                  title: AppStrings.last7Days,
                  daily: data.week,
                  trailing: TextButton(
                    onPressed: () => context.push(RouteNames.reports),
                    child: const Text(AppStrings.fullReport),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSizes.lg),
            Padding(
              padding: pad,
              child: Row(
                children: [
                  Expanded(child: Text(AppStrings.recentSales.toUpperCase(), style: AppTextStyles.overline)),
                  TextButton(
                    onPressed: () => _tab(ref, ShellTab.invoices),
                    child: const Text(AppStrings.seeAll),
                  ),
                ],
              ),
            ),
            if (data.recentSales.isEmpty)
              const Padding(
                padding: pad,
                child: Text(AppStrings.noSalesYet, style: AppTextStyles.caption),
              ),
            for (var i = 0; i < data.recentSales.length; i++)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSizes.mdl, 0, AppSizes.mdl, AppSizes.sm),
                child: FadeSlideIn(
                  index: 6 + i,
                  child: InvoiceTile(
                    sale: data.recentSales[i],
                    showDate: true,
                    onTap: () => context.push(RouteNames.invoiceDetail, extra: data.recentSales[i].id),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Today's key numbers as a 2×2 grid (4 across on wide screens).
class _KpiGrid extends StatelessWidget {
  final DashboardData data;
  final ValueChanged<ShellTab> onTab;

  const _KpiGrid({required this.data, required this.onTab});

  @override
  Widget build(BuildContext context) {
    final lowCount = data.lowStock.length;
    final tiles = [
      KpiTile(
        icon: Icons.receipt_long_outlined,
        label: AppStrings.orders,
        value: '${data.today.orders}',
        caption: AppStrings.today,
        onTap: () => onTab(ShellTab.invoices),
      ),
      KpiTile(
        icon: Icons.trending_up_rounded,
        label: AppStrings.profit,
        value: CurrencyFormatter.compact(data.today.netProfit),
        caption: AppStrings.today,
        tone: data.today.netProfit < 0 ? AppColors.error : AppColors.success,
      ),
      KpiTile(
        icon: Icons.medication_outlined,
        label: AppStrings.products,
        value: '${data.productCount}',
        caption: lowCount == 0 ? AppStrings.inStock : '$lowCount ${AppStrings.lowStock.toLowerCase()}',
        alert: lowCount > 0,
        onTap: () => onTab(ShellTab.products),
      ),
      KpiTile(
        icon: Icons.account_balance_wallet_outlined,
        label: AppStrings.expenses,
        value: CurrencyFormatter.compact(data.today.expenses),
        caption: AppStrings.today,
        tone: AppColors.warning,
        onTap: () => context.push(RouteNames.expenses),
      ),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth > 560 ? 4 : 2;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppSizes.sm,
          crossAxisSpacing: AppSizes.sm,
          childAspectRatio: (c.maxWidth - AppSizes.sm * (columns - 1)) / columns / AppSizes.kpiTileHeight,
          children: tiles,
        );
      },
    );
  }
}
