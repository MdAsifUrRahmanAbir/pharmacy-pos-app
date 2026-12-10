import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../../core/widgets/common/status_pill.dart';
import '../../../common_models/subscription_history_model.dart';

/// One trial / manual payment / Google Play event.
class SubscriptionHistoryTile extends StatelessWidget {
  final SubscriptionHistoryEntry entry;

  const SubscriptionHistoryTile({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final (icon, color, sourceLabel) = switch (e.source) {
      HistorySource.trial => (Icons.card_giftcard_rounded, AppColors.accentWarm, AppStrings.subTrial),
      HistorySource.manual => (Icons.receipt_long_rounded, AppColors.primary, AppStrings.histManual),
      HistorySource.play => (Icons.shop_rounded, AppColors.success, AppStrings.histPlay),
      HistorySource.admin => (Icons.support_agent_rounded, AppColors.accentSky, AppStrings.histAdmin),
    };
    final (statusLabel, tone) = switch (e.status) {
      HistoryStatus.running => (AppStrings.histRunning, StatusTone.success),
      HistoryStatus.ended => (AppStrings.histEnded, StatusTone.neutral),
      HistoryStatus.pending => (AppStrings.histPending, StatusTone.warning),
      HistoryStatus.approved => (AppStrings.histApproved, StatusTone.success),
      HistoryStatus.rejected => (AppStrings.histRejected, StatusTone.error),
      HistoryStatus.active => (AppStrings.histPaid, StatusTone.success),
      HistoryStatus.cancelled => (AppStrings.subCancelled, StatusTone.neutral),
      HistoryStatus.expired => (AppStrings.histExpired, StatusTone.neutral),
      HistoryStatus.failed => (AppStrings.histNotPaid, StatusTone.error),
      HistoryStatus.refunded => (AppStrings.histRefunded, StatusTone.error),
      HistoryStatus.planSet => (AppStrings.histPlanSet, StatusTone.success),
      HistoryStatus.extended => (
        e.days == null ? AppStrings.histExtended : '${AppStrings.histExtended} · +${AppStrings.daysCount(e.days!)}',
        StatusTone.success,
      ),
    };
    final title = e.planName.isNotEmpty ? e.planName : sourceLabel;
    final lines = <String>[
      [
        sourceLabel,
        if (e.method.isNotEmpty) e.method,
        DateFormatter.shortDate(e.at),
      ].join(' · '),
      if (e.trxId.isNotEmpty) '${AppStrings.histTrx}: ${e.trxId}',
      if (e.startedAt != null && e.source != HistorySource.trial && e.expiresAt != null)
        '${DateFormatter.shortDate(e.startedAt!)} – ${DateFormatter.shortDate(e.expiresAt!)}'
      else if (e.expiresAt != null)
        '${AppStrings.histValidUntil} ${DateFormatter.shortDate(e.expiresAt!)}',
      if (e.reviewedAt != null) '${AppStrings.histReviewed} ${DateFormatter.shortDate(e.reviewedAt!)}',
      if (e.status == HistoryStatus.pending)
        e.source == HistorySource.play ? AppStrings.histPendingPlay : AppStrings.histPendingManual,
    ];

    return AppCard(
      padding: const EdgeInsets.all(AppSizes.smd),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBubble(icon: icon, size: AppSizes.iconBubbleSm + AppSizes.xs, color: color),
          const SizedBox(width: AppSizes.smd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(title, style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    if (e.amount != null && e.amount! > 0) ...[
                      const SizedBox(width: AppSizes.sm),
                      Text(
                        CurrencyFormatter.format(e.amount!, symbol: e.currency.isEmpty ? '' : '${e.currency} '),
                        style: AppTextStyles.titleBold,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSizes.xxs),
                for (final l in lines) Text(l, style: AppTextStyles.caption),
                const SizedBox(height: AppSizes.xs),
                StatusPill(label: statusLabel, tone: tone),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
