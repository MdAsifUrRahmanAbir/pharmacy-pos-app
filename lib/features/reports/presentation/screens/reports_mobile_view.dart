import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/catalog.dart';
import '../../../../core/constants/payment_method.dart';
import '../../../../core/services/pdf_service.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/circle_icon_button.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/stat_strip_card.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../common_models/report_summary.dart';
import '../../../common_models/shop_settings_model.dart';
import '../../../shop_settings/data/repositories/shop_settings_repository.dart';
import '../controllers/reports_controller.dart';
import '../states/report_range.dart';
import '../widgets/breakdown_card.dart';
import '../widgets/metric_tile.dart';
import '../widgets/sales_chart_card.dart';

class ReportsMobileView extends ConsumerWidget {
  const ReportsMobileView({super.key});

  Future<void> _pickCustom(BuildContext context, WidgetRef ref) async {
    final r = ref.read(reportsControllerProvider);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: r.start, end: r.end.subtract(const Duration(days: 1))),
    );
    if (picked != null) ref.read(reportsControllerProvider.notifier).setCustom(picked.start, picked.end);
  }

  Future<void> _share(BuildContext context, WidgetRef ref, ReportSummary summary) async {
    try {
      final range = ref.read(reportsControllerProvider);
      final shop = ref.read(shopSettingsProvider).value ?? const ShopSettingsModel();
      final bytes = await PdfService.buildReport(summary, shop, range.preset.label);
      await PdfService.sharePdf(bytes, 'sales-report-${range.subtitle.replaceAll(' ', '')}.pdf');
    } catch (e) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(reportsControllerProvider);
    final summaryAsync = ref.watch(reportSummaryProvider);
    final summary = summaryAsync.value;

    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(
            title: AppStrings.salesReport,
            actions: [
              if (summary != null)
                CircleIconButton(
                  icon: Icons.picture_as_pdf_outlined,
                  onTap: () => _share(context, ref, summary),
                  tooltip: AppStrings.exportPdf,
                ),
            ],
          ),
          PillChipBar(
            options: [for (final p in RangePreset.values) p.label],
            selected: range.preset.label,
            onSelected: (label) {
              final preset = RangePreset.values.firstWhere((p) => p.label == label);
              if (preset == RangePreset.custom) {
                _pickCustom(context, ref);
              } else {
                ref.read(reportsControllerProvider.notifier).selectPreset(preset);
              }
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.sm, AppSizes.mdl, AppSizes.sm),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: AppSizes.iconXs, color: AppColors.textSecondary),
                const SizedBox(width: AppSizes.xs),
                Text(range.subtitle, style: AppTextStyles.caption),
              ],
            ),
          ),
          Expanded(
            child: summaryAsync.when(
              loading: () => const SkeletonList(count: 4, itemHeight: 120),
              error: (e, _) => ErrorState(error: e),
              data: (s) => _ReportBody(summary: s),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportBody extends StatelessWidget {
  final ReportSummary summary;

  const _ReportBody({required this.summary});

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final metrics = [
      MetricTile(icon: Icons.shopping_cart_outlined, label: AppStrings.avgOrder, value: CurrencyFormatter.format(s.avgOrder)),
      MetricTile(icon: Icons.inventory_2_outlined, label: AppStrings.itemsSold, value: CurrencyFormatter.qty(s.itemsSold)),
      MetricTile(
        icon: Icons.trending_up_rounded,
        label: AppStrings.grossProfit,
        value: CurrencyFormatter.format(s.grossProfit),
        color: AppColors.success,
      ),
      MetricTile(
        icon: Icons.account_balance_wallet_outlined,
        label: AppStrings.expenses,
        value: CurrencyFormatter.format(s.expenses),
        color: AppColors.error,
      ),
      MetricTile(
        icon: Icons.local_offer_outlined,
        label: AppStrings.discounts,
        value: CurrencyFormatter.format(s.discounts),
        color: AppColors.warning,
      ),
      MetricTile(
        icon: Icons.schedule_rounded,
        label: AppStrings.dueOutstanding,
        value: CurrencyFormatter.format(s.dueOutstanding),
        color: AppColors.warning,
      ),
      if (s.stockLoss > 0)
        MetricTile(
          icon: Icons.broken_image_outlined,
          label: AppStrings.stockLoss,
          value: CurrencyFormatter.format(s.stockLoss),
          color: AppColors.error,
        ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.xs, AppSizes.mdl, AppSizes.xl),
      children: [
        FadeSlideIn(
          child: StatStripCard(
            items: [
              StatStripItem(
                icon: Icons.payments_rounded,
                iconColor: AppColors.accentWarm,
                label: AppStrings.sales,
                value: CurrencyFormatter.compact(s.totalSales),
              ),
              StatStripItem(
                icon: Icons.receipt_long_rounded,
                iconColor: AppColors.accentSky,
                label: AppStrings.orders,
                value: '${s.orders}',
              ),
              StatStripItem(
                icon: Icons.savings_rounded,
                iconColor: AppColors.accentLime,
                label: AppStrings.netProfit,
                value: CurrencyFormatter.compact(s.netProfit),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.md),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppSizes.smd,
          crossAxisSpacing: AppSizes.smd,
          childAspectRatio: 2.1,
          children: [for (var i = 0; i < metrics.length; i++) FadeSlideIn(index: i + 1, child: metrics[i])],
        ),
        const SizedBox(height: AppSizes.md),
        FadeSlideIn(index: 3, child: SalesChartCard(title: AppStrings.dailySales, daily: s.daily)),
        const SizedBox(height: AppSizes.md),
        FadeSlideIn(
          index: 4,
          child: BreakdownCard(
            title: AppStrings.topProducts,
            titleIcon: Icons.star_outline_rounded,
            emptyText: AppStrings.noSalesInRange,
            rows: [
              for (final p in s.topProducts)
                BreakdownRow(label: p.name, value: p.revenue, caption: '×${CurrencyFormatter.qty(p.qty)}'),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.md),
        FadeSlideIn(
          index: 5,
          child: BreakdownCard(
            title: AppStrings.paymentMethods,
            titleIcon: Icons.account_balance_wallet_outlined,
            emptyText: AppStrings.noSalesInRange,
            rows: [
              for (final e in s.byPayment.entries)
                BreakdownRow(label: e.key, value: e.value, icon: (s.paymentTypes[e.key] ?? PaymentMethod.other).icon),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.md),
        FadeSlideIn(
          index: 6,
          child: BreakdownCard(
            title: AppStrings.expensesByCategory,
            titleIcon: Icons.pie_chart_outline_rounded,
            emptyText: AppStrings.noExpensesInRange,
            rows: [
              for (final e in s.expensesByCategory.entries)
                BreakdownRow(label: e.key, value: e.value, icon: Catalog.iconForExpense(e.key)),
            ],
          ),
        ),
      ],
    );
  }
}
