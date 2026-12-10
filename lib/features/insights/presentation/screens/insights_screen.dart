import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/stat_strip_card.dart';
import '../../../../core/widgets/common/status_pill.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../../core/widgets/utility/tablet_frame.dart';
import '../../../../routes/route_names.dart';
import '../../../shop_settings/data/repositories/shop_settings_repository.dart';
import '../../data/insights_providers.dart';
import '../../domain/insights_engine.dart';
import '../widgets/insight_section.dart';
import '../widgets/peak_hours_chart.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: InsightsMobileView(),
        tablet: TabletFrame(child: InsightsMobileView()),
      ),
    );
  }
}

/// Smart insights: reorder, expiry, forecast, slow stock, busy hours,
/// product pairs, dues, lapsed customers, unusual activity (owner), price
/// check and profit leaks — all worked out on the phone.
class InsightsMobileView extends ConsumerWidget {
  const InsightsMobileView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(insightsReportProvider);
    final isOwner = ref.watch(isOwnerProvider);
    final shopName = ref.watch(shopSettingsProvider).value?.shopName ?? '';

    return SafeArea(
      child: Column(
        children: [
          const AppHeaderBar(title: AppStrings.smartInsights),
          Expanded(
            child: async.when(
              loading: () => const SkeletonList(),
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(insightsReportProvider)),
              data: (r) {
                final sections = <Widget>[
                  _summary(r),
                  _forecast(r.forecast),
                  _reorder(r.reorder),
                  _expiry(r.expiry),
                  _dues(context, r.dueRisks, shopName),
                  _leaks(r.leaks),
                  _margins(r.marginAlerts, r.missingCost),
                  _slow(r.slowStock),
                  _peaks(r.peaks),
                  _together(r.pairs),
                  _lapsed(context, r.lapsed, shopName),
                  if (isOwner) _unusual(r.anomalies),
                ];
                return ListView(
                  padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.xs, AppSizes.mdl, AppSizes.xl),
                  children: [
                    for (var i = 0; i < sections.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSizes.smd),
                        child: FadeSlideIn(index: i, child: sections[i]),
                      ),
                    const Text(AppStrings.smartInsightsFootnote, style: AppTextStyles.caption, textAlign: TextAlign.center),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ---- helpers ----

  static String _money(double v) => CurrencyFormatter.format(v);
  static String _qty(double v, String unit) => '${CurrencyFormatter.qty(v)} $unit';
  static String _pct(double v) => '${v.toStringAsFixed(v.abs() >= 10 ? 0 : 1)}%';

  static String _weekdayName(int weekday) {
    // 2024-01-01 was a Monday.
    return DateFormatter.weekday(DateTime(2024, 1, weekday));
  }

  // ---- summary ----

  Widget _summary(InsightsReport r) {
    final dueAtRisk = r.dueRisks.where((d) => d.level != RiskLevel.low).fold<double>(0, (t, d) => t + d.due);
    return StatStripCard(
      items: [
        StatStripItem(
          icon: Icons.inventory_2_rounded,
          iconColor: AppColors.accentSky,
          label: AppStrings.insToReorder,
          value: '${r.reorder.length}',
        ),
        StatStripItem(
          icon: Icons.event_busy_rounded,
          iconColor: AppColors.accentWarm,
          label: AppStrings.insExpiring,
          value: '${r.expiry.length}',
        ),
        StatStripItem(
          icon: Icons.account_balance_wallet_rounded,
          iconColor: AppColors.accentLime,
          label: AppStrings.insDueAtRisk,
          value: CurrencyFormatter.compact(dueAtRisk),
        ),
      ],
    );
  }

  // ---- #3 forecast ----

  Widget _forecast(SalesForecast f) {
    final change = f.changePct;
    return InsightSection(
      icon: Icons.insights_rounded,
      color: AppColors.primary,
      title: AppStrings.insForecast,
      emptyText: AppStrings.insForecastNeedsData,
      header: !f.hasEnoughData
          ? const Text(AppStrings.insForecastNeedsData, style: AppTextStyles.bodySecondary)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _figure(
                        '${AppStrings.insTomorrow} (${DateFormatter.weekday(f.tomorrow)})',
                        _money(f.tomorrowAmount),
                      ),
                    ),
                    Expanded(child: _figure(AppStrings.insNext7, _money(f.next7Days))),
                  ],
                ),
                const SizedBox(height: AppSizes.sm),
                Row(
                  children: [
                    Text('${AppStrings.insLast7}: ${_money(f.last7Days)}', style: AppTextStyles.caption),
                    const SizedBox(width: AppSizes.sm),
                    if (change != null)
                      StatusPill(
                        label: '${change >= 0 ? '+' : ''}${_pct(change)} ${AppStrings.insVsPrevWeek}',
                        tone: change >= 0 ? StatusTone.success : StatusTone.error,
                      ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _figure(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.caption),
          Text(value, style: AppTextStyles.amount),
        ],
      );

  // ---- #1 reorder ----

  Widget _reorder(List<ReorderItem> items) {
    return InsightSection(
      icon: Icons.add_shopping_cart_rounded,
      color: AppColors.primary,
      title: AppStrings.insReorder,
      hint: AppStrings.insReorderHint,
      emptyText: AppStrings.insReorderNone,
      rows: [
        for (final i in items)
          InsightRow(
            title: i.product.name,
            subtitle: [
              '${CurrencyFormatter.qty(i.available)} ${i.product.unit}',
              '${CurrencyFormatter.qty(double.parse(i.dailyRate.toStringAsFixed(1)))}${AppStrings.insPerDay}',
            ].join(' · '),
            badge: i.available <= 0
                ? const StatusPill(label: AppStrings.insOutNow, tone: StatusTone.error)
                : StatusPill(
                    label: '${i.daysLeft.floor()} ${AppStrings.insDaysLeft}',
                    tone: i.daysLeft < 3 ? StatusTone.error : StatusTone.warning,
                  ),
            value: '${AppStrings.insOrder} ${_qty(i.suggestQty, i.product.unit)}',
            valueColor: AppColors.primary,
          ),
      ],
    );
  }

  // ---- #2 expiry ----

  Widget _expiry(List<ExpiryRisk> items) {
    return InsightSection(
      icon: Icons.event_busy_rounded,
      color: AppColors.warning,
      title: AppStrings.insExpiry,
      hint: AppStrings.insExpiryHint,
      emptyText: AppStrings.insExpiryNone,
      rows: [
        for (final e in items)
          InsightRow(
            title: e.product.name,
            subtitle: e.isExpired
                ? '${_qty(e.unsoldQty, e.product.unit)} · ${DateFormatter.shortDate(e.expiryDate)}'
                : '${_qty(e.unsoldQty, e.product.unit)} ${AppStrings.insLikelyUnsold} · ${_money(e.valueAtRisk)}',
            badge: StatusPill(
              label: e.isExpired
                  ? AppStrings.insExpiredOnShelf
                  : e.daysToExpiry == 0
                      ? AppStrings.insExpiresToday
                      : '${AppStrings.insExpiresIn} ${e.daysToExpiry} ${AppStrings.insDays}',
              tone: e.isExpired || e.daysToExpiry <= 3 ? StatusTone.error : StatusTone.warning,
            ),
            value: e.discountPct == null
                ? _money(e.valueAtRisk)
                : '${AppStrings.insTryDiscount} ${e.discountPct}% ${AppStrings.insOff}',
            valueColor: e.discountPct == null ? AppColors.error : AppColors.warning,
          ),
      ],
    );
  }

  // ---- #7 dues ----

  Widget _dues(BuildContext context, List<DueRisk> items, String shopName) {
    return InsightSection(
      icon: Icons.request_quote_rounded,
      color: AppColors.error,
      title: AppStrings.insDueRisk,
      hint: AppStrings.insDueRiskHint,
      emptyText: AppStrings.insDueRiskNone,
      rows: [
        for (final d in items)
          InsightRow(
            title: d.customer.name,
            subtitle: d.oldestDueDays == null
                ? '${AppStrings.insOldestDue} ${AppStrings.insOver8Weeks}'
                : '${AppStrings.insOldestDue} ${d.oldestDueDays} ${AppStrings.insDaysAgo}',
            badge: StatusPill(
              label: switch (d.level) {
                RiskLevel.high => AppStrings.insRiskHigh,
                RiskLevel.medium => AppStrings.insRiskMedium,
                RiskLevel.low => AppStrings.insRiskLow,
              },
              tone: switch (d.level) {
                RiskLevel.high => StatusTone.error,
                RiskLevel.medium => StatusTone.warning,
                RiskLevel.low => StatusTone.neutral,
              },
            ),
            value: _money(d.due),
            valueColor: AppColors.error,
            onTap: () => context.push(RouteNames.customerDetail, extra: d.customer.id),
            action: d.customer.phone.isEmpty
                ? null
                : TextButton.icon(
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: EdgeInsets.zero),
                    onPressed: () => ExternalLauncher.whatsApp(
                      phone: d.customer.phone,
                      text: InsightsEngine.dueReminder(
                        shopName: shopName,
                        customerName: d.customer.name,
                        amount: _money(d.due),
                      ),
                    ),
                    icon: const Icon(Icons.chat_rounded, size: AppSizes.iconSm),
                    label: const Text(AppStrings.insRemind),
                  ),
          ),
      ],
    );
  }

  // ---- #11 profit leaks ----

  Widget _leaks(ProfitLeaks l) {
    Widget line(String label, double amount, {Color? color, bool share = true}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSizes.xxs),
          child: Row(
            children: [
              Expanded(child: Text(label, style: AppTextStyles.body)),
              if (share && amount > 0 && l.itemProfit > 0)
                Padding(
                  padding: const EdgeInsets.only(right: AppSizes.sm),
                  child: Text('${_pct(l.shareOf(amount))} ${AppStrings.insOfProfit}', style: AppTextStyles.caption),
                ),
              Text(_money(amount), style: AppTextStyles.title.copyWith(color: color)),
            ],
          ),
        );
    return InsightSection(
      icon: Icons.water_drop_rounded,
      color: AppColors.error,
      title: AppStrings.insLeaks,
      hint: AppStrings.insLeaksHint,
      emptyText: '',
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          line(AppStrings.insItemProfit, l.itemProfit, color: AppColors.success, share: false),
          line('− ${AppStrings.insDiscounts}', l.discounts, color: AppColors.error),
          line('− ${AppStrings.insStockLoss}', l.stockLoss, color: AppColors.error),
          line('− ${AppStrings.insExpenses}', l.expenses, color: AppColors.error),
          const Divider(color: AppColors.divider),
          line(
            AppStrings.insNetProfit,
            l.netProfit,
            color: l.netProfit >= 0 ? AppColors.success : AppColors.error,
            share: false,
          ),
          if (l.belowCostLoss > 0 || l.expiredOnHand > 0 || l.deadStockValue > 0) ...[
            const SizedBox(height: AppSizes.sm),
            if (l.belowCostLoss > 0) line(AppStrings.insBelowCost, l.belowCostLoss, color: AppColors.warning),
            if (l.expiredOnHand > 0)
              line(AppStrings.insExpiredOnHand, l.expiredOnHand, color: AppColors.warning, share: false),
            if (l.deadStockValue > 0)
              line(AppStrings.insDeadMoney, l.deadStockValue, color: AppColors.warning, share: false),
          ],
        ],
      ),
    );
  }

  // ---- #10 margins ----

  Widget _margins(List<MarginAlert> items, int missingCost) {
    return InsightSection(
      icon: Icons.price_check_rounded,
      color: AppColors.warning,
      title: AppStrings.insMargins,
      hint: AppStrings.insMarginsHint,
      emptyText: AppStrings.insMarginsNone,
      footer: missingCost == 0 ? null : Text('$missingCost ${AppStrings.insMissingCost}', style: AppTextStyles.caption),
      rows: [
        for (final m in items)
          Builder(
            builder: (context) => InsightRow(
              title: m.product.name,
              subtitle: '${_money(m.product.cost)} → ${_money(m.product.price)}',
              value: m.belowCost ? AppStrings.insLoss : '${AppStrings.insMargin} ${_pct(m.marginPct)}',
              valueColor: m.belowCost ? AppColors.error : AppColors.warning,
              onTap: () => context.push(RouteNames.productForm, extra: m.product),
            ),
          ),
      ],
    );
  }

  // ---- #4 slow stock ----

  Widget _slow(List<SlowStockItem> items) {
    return InsightSection(
      icon: Icons.hourglass_bottom_rounded,
      color: AppColors.textSecondary,
      title: AppStrings.insSlow,
      hint: AppStrings.insSlowHint,
      emptyText: AppStrings.insSlowNone,
      rows: [
        for (final s in items)
          InsightRow(
            title: s.product.name,
            subtitle: _qty(s.available, s.product.unit),
            badge: StatusPill(
              label: s.lastSoldDaysAgo == null
                  ? AppStrings.insNotSoldYet
                  : s.isDead
                      ? AppStrings.insNoSale30
                      : '${AppStrings.insLastsAbout} ${s.daysOfCover!.round()} ${AppStrings.insDays}',
              tone: s.isDead ? StatusTone.error : StatusTone.warning,
            ),
            value: _money(s.tiedValue),
          ),
      ],
    );
  }

  // ---- #5 busy hours ----

  Widget _peaks(PeakTimes p) {
    String hour(int h) {
      final h12 = h % 12 == 0 ? 12 : h % 12;
      return '$h12 ${h < 12 ? 'AM' : 'PM'}';
    }

    return InsightSection(
      icon: Icons.schedule_rounded,
      color: AppColors.primary,
      title: AppStrings.insPeaks,
      hint: AppStrings.insPeaksHint,
      emptyText: AppStrings.insPeaksNone,
      header: !p.hasData
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PeakHoursChart(byHour: p.byHour, highlight: p.topHours.toSet()),
                const SizedBox(height: AppSizes.sm),
                Wrap(
                  spacing: AppSizes.sm,
                  runSpacing: AppSizes.xs,
                  children: [
                    StatusPill(
                      label: '${AppStrings.insBusiest}: ${p.topHours.map((h) => '${hour(h)}–${hour((h + 1) % 24)}').join(', ')}',
                    ),
                    if (p.bestWeekday != null)
                      StatusPill(
                        label: '${AppStrings.insBestDay}: ${_weekdayName(p.bestWeekday!)}',
                        tone: StatusTone.success,
                      ),
                    if (p.quietWeekday != null)
                      StatusPill(
                        label: '${AppStrings.insQuietDay}: ${_weekdayName(p.quietWeekday!)}',
                        tone: StatusTone.neutral,
                      ),
                  ],
                ),
              ],
            ),
    );
  }

  // ---- #6 bought together ----

  Widget _together(List<ProductPair> pairs) {
    return InsightSection(
      icon: Icons.join_inner_rounded,
      color: AppColors.success,
      title: AppStrings.insTogether,
      hint: AppStrings.insTogetherHint,
      emptyText: AppStrings.insTogetherNone,
      rows: [
        for (final p in pairs)
          InsightRow(
            title: '${p.aName} + ${p.bName}',
            subtitle: '${p.together} ${AppStrings.insSales}',
            value: _pct(p.confidence * 100),
            valueColor: AppColors.success,
          ),
      ],
    );
  }

  // ---- #8 lapsed customers ----

  Widget _lapsed(BuildContext context, List<LapsedCustomer> items, String shopName) {
    return InsightSection(
      icon: Icons.person_off_rounded,
      color: AppColors.accentWarm,
      title: AppStrings.insLapsed,
      hint: AppStrings.insLapsedHint,
      emptyText: AppStrings.insLapsedNone,
      rows: [
        for (final c in items)
          InsightRow(
            title: c.customer.name,
            subtitle: '${AppStrings.insLastVisit} ${c.daysSince} ${AppStrings.insDaysAgo} · '
                '${AppStrings.insUsuallyEvery} ${c.usualGapDays} ${AppStrings.insDays}',
            value: _money(c.customer.totalSpent),
            onTap: () => context.push(RouteNames.customerDetail, extra: c.customer.id),
            action: c.customer.phone.isEmpty
                ? null
                : IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.chat_rounded, color: AppColors.success, size: AppSizes.iconSm),
                    onPressed: () => ExternalLauncher.whatsApp(
                      phone: c.customer.phone,
                      text: '${c.customer.name}, ${AppStrings.insMissYou}'
                          '${shopName.isEmpty ? '' : ' — $shopName'}',
                    ),
                  ),
          ),
      ],
    );
  }

  // ---- #9 unusual activity (owner) ----

  Widget _unusual(List<Anomaly> items) {
    return InsightSection(
      icon: Icons.policy_rounded,
      color: AppColors.error,
      title: AppStrings.insUnusual,
      hint: AppStrings.insUnusualHint,
      emptyText: AppStrings.insUnusualNone,
      footer: const Text(AppStrings.insVoidNote, style: AppTextStyles.caption),
      rows: [
        for (final a in items)
          InsightRow(
            title: a.who.isEmpty ? AppStrings.insUnknownStaff : a.who,
            subtitle: switch (a.kind) {
              AnomalyKind.highDiscount =>
                '${AppStrings.insHighDiscount} · ${_pct(a.ratio)} · ${a.count} ${AppStrings.insSales}',
              AnomalyKind.belowCostSale => '${AppStrings.insBelowCostSales} · ${a.count} ${AppStrings.insItems}',
              AnomalyKind.lossSpike => [
                  AppStrings.insLossSpike,
                  if (a.ratio > 0) '${a.ratio.toStringAsFixed(1)}${AppStrings.insTimesUsual}',
                  '${a.count} ${AppStrings.insRecords}',
                ].join(' · '),
            },
            value: _money(a.amount),
            valueColor: AppColors.error,
          ),
      ],
    );
  }
}
