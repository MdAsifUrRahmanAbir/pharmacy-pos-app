import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/session/access_guard.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/pill_button.dart';
import '../../../../core/widgets/common/section_header.dart';
import '../../../../core/widgets/common/stat_strip_card.dart';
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
import '../widgets/overview_card.dart';
import '../widgets/quick_action_chips.dart';
import '../widgets/setup_banner.dart';
import '../widgets/subscription_banner.dart';

/// Home: greeting, today's numbers, shortcuts, store overview, weekly
/// chart and recent sales — laid out like the reference design.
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
    final name = shop.ownerName.isNotEmpty ? shop.ownerName : shop.shopName;
    final products = ref.watch(productsStreamProvider).value;
    final hasExpiryAlerts = products?.any((p) => p.hasExpiredStock || p.isExpiringSoon) ?? false;
    const pad = EdgeInsets.symmetric(horizontal: AppSizes.mdl);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(top: AppSizes.md, bottom: AppSizes.xl),
        children: [
          Padding(
            padding: pad,
            child: DashboardHeader(
              name: name,
              logo: shop.logoBytes,
              hasAlerts: (data?.lowStock.isNotEmpty ?? false) || hasExpiryAlerts,
              onSearch: () => _tab(ref, ShellTab.sell),
              onAlerts: () => _showAlerts(context, ref, data),
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          const Padding(
            padding: pad,
            child: FadeSlideIn(child: Text(AppStrings.headline, style: AppTextStyles.headline)),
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
          const SizedBox(height: AppSizes.lg),
          Padding(
            padding: pad,
            child: FadeSlideIn(
              index: 1,
              child: StatStripCard(
                items: [
                  StatStripItem(
                    icon: Icons.payments_rounded,
                    iconColor: AppColors.accentWarm,
                    label: AppStrings.todaySales,
                    value: data == null ? '—' : CurrencyFormatter.compact(data.today.totalSales),
                  ),
                  StatStripItem(
                    icon: Icons.receipt_long_rounded,
                    iconColor: AppColors.accentSky,
                    label: AppStrings.orders,
                    value: data == null ? '—' : '${data.today.orders}',
                  ),
                  StatStripItem(
                    icon: Icons.bolt_rounded,
                    iconColor: AppColors.accentWarm,
                    label: AppStrings.profit,
                    value: data == null ? '—' : CurrencyFormatter.compact(data.today.netProfit),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          FadeSlideIn(
            index: 2,
            child: QuickActionChips(
              actions: [
                QuickAction(emoji: '🧾', label: AppStrings.newSale, onTap: () => _tab(ref, ShellTab.sell)),
                QuickAction(
                  emoji: '💊',
                  label: AppStrings.addProduct,
                  onTap: () { if (AccessGuard.canManage(context, ref)) context.push(RouteNames.productForm); },
                ),
                QuickAction(emoji: '👥', label: AppStrings.customers, onTap: () => context.push(RouteNames.customers)),
                QuickAction(emoji: '💸', label: AppStrings.expense, onTap: () => context.push(RouteNames.expenses)),
                QuickAction(emoji: '🚚', label: AppStrings.suppliers, onTap: () => context.push(RouteNames.suppliers)),
                QuickAction(emoji: '📊', label: AppStrings.reports, onTap: () => context.push(RouteNames.reports)),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          Padding(
            padding: pad,
            child: SectionHeader(
              title: AppStrings.storeOverview,
              count: data?.productCount ?? 0,
              trailing: PillButton(
                label: AppStrings.add,
                icon: Icons.add_rounded,
                onTap: () { if (AccessGuard.canManage(context, ref)) context.push(RouteNames.productForm); },
              ),
            ),
          ),
          const SizedBox(height: AppSizes.mdl),
          Padding(
            padding: pad,
            child: dataAsync.when(
              loading: () => const SkeletonBox(height: AppSizes.overviewCardHeight * 2 + AppSizes.md),
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(dashboardProvider)),
              data: (d) => _OverviewGrid(data: d, onTab: (t) => _tab(ref, t)),
            ),
          ),
          if (products != null && products.isNotEmpty) ...[
            const SizedBox(height: AppSizes.md),
            Padding(
              padding: pad,
              child: FadeSlideIn(
                index: 6,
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
            const SizedBox(height: AppSizes.md),
            Padding(
              padding: pad,
              child: FadeSlideIn(
                index: 7,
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
              child: SectionHeader(
                title: AppStrings.recentSales,
                trailing: TextButton(
                  onPressed: () => _tab(ref, ShellTab.invoices),
                  child: const Text(AppStrings.seeAll),
                ),
              ),
            ),
            const SizedBox(height: AppSizes.sm),
            if (data.recentSales.isEmpty)
              const Padding(
                padding: pad,
                child: Text(AppStrings.noSalesYet, style: AppTextStyles.caption),
              ),
            for (var i = 0; i < data.recentSales.length; i++)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSizes.mdl, 0, AppSizes.mdl, AppSizes.sm),
                child: FadeSlideIn(
                  index: 8 + i,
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

class _OverviewGrid extends StatelessWidget {
  final DashboardData data;
  final ValueChanged<ShellTab> onTab;

  const _OverviewGrid({required this.data, required this.onTab});

  @override
  Widget build(BuildContext context) {
    final lowCount = data.lowStock.length;
    final cards = [
      OverviewCard(
        icon: Icons.medication_outlined,
        markIcon: Icons.qr_code_2_rounded,
        title: AppStrings.products,
        subtitle: lowCount == 0 ? AppStrings.stockHealthy : '$lowCount ${AppStrings.lowStockItems}',
        alert: lowCount > 0,
        footer: '${data.productCount} ${AppStrings.items}',
        onTap: () => onTab(ShellTab.products),
      ),
      OverviewCard(
        icon: Icons.people_outline_rounded,
        markIcon: Icons.call_outlined,
        title: AppStrings.customers,
        subtitle: '${AppStrings.due} ${CurrencyFormatter.format(data.customersDue)}',
        alert: data.customersDue > 0,
        footer: '${data.customerCount} ${AppStrings.people}',
        onTap: () => context.push(RouteNames.customers),
      ),
      OverviewCard(
        icon: Icons.receipt_long_outlined,
        markIcon: Icons.print_outlined,
        title: AppStrings.invoices,
        subtitle: '${AppStrings.today} ${CurrencyFormatter.format(data.today.totalSales)}',
        footer: '${data.today.orders} ${AppStrings.today.toLowerCase()}',
        onTap: () => onTab(ShellTab.invoices),
      ),
      OverviewCard(
        icon: Icons.account_balance_wallet_outlined,
        markIcon: Icons.trending_down_rounded,
        title: AppStrings.expenses,
        subtitle: '${AppStrings.today} ${CurrencyFormatter.format(data.today.expenses)}',
        footer: AppStrings.track,
        onTap: () => context.push(RouteNames.expenses),
      ),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth > 560 ? 4 : 2;
        return GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: AppSizes.md,
            crossAxisSpacing: AppSizes.md,
            mainAxisExtent: AppSizes.overviewCardHeight,
          ),
          itemCount: cards.length,
          itemBuilder: (context, i) => FadeSlideIn(index: 3 + i, child: cards[i]),
        );
      },
    );
  }
}
