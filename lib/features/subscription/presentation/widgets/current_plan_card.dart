import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../common_models/subscription_models.dart';

/// Blue hero card: current plan, status and days left.
class CurrentPlanCard extends StatelessWidget {
  final ShopSubscriptionModel subscription;

  const CurrentPlanCard({super.key, required this.subscription});

  @override
  Widget build(BuildContext context) {
    final status = subscription.effectiveStatus;
    final days = subscription.daysLeft;
    final (statusLabel, statusColor) = switch (status) {
      SubscriptionStatus.active => (AppStrings.subActive, AppColors.accentLime),
      SubscriptionStatus.trial => (AppStrings.subTrial, AppColors.accentWarm),
      SubscriptionStatus.expired => (AppStrings.subExpired, AppColors.errorSoft),
      SubscriptionStatus.pendingPayment => (AppStrings.subPending, AppColors.accentWarm),
      SubscriptionStatus.cancelled => (AppStrings.subCancelled, AppColors.errorSoft),
      SubscriptionStatus.none => (AppStrings.subNone, AppColors.textOnPrimaryMuted),
    };
    final name = subscription.planName.isNotEmpty
        ? subscription.planName
        : status == SubscriptionStatus.none
            ? AppStrings.noPlanYet
            : AppStrings.subscription;

    return Container(
      padding: const EdgeInsets.all(AppSizes.mdl),
      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(AppSizes.radiusCard)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium_rounded, color: AppColors.textOnPrimary),
              const SizedBox(width: AppSizes.sm),
              const Expanded(child: Text(AppStrings.currentPlan, style: AppTextStyles.onPrimaryLabel)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.sm, vertical: AppSizes.xxs + 1),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                ),
                child: Text(
                  statusLabel,
                  style: const TextStyle(
                    color: AppColors.textOnPrimary,
                    fontSize: AppSizes.fontXs,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.smd),
          Text(name, style: AppTextStyles.onPrimaryValue.copyWith(fontSize: AppSizes.fontXxl)),
          const SizedBox(height: AppSizes.xs),
          if (status == SubscriptionStatus.pendingPayment && subscription.expiresAt == null)
            const Text(AppStrings.pendingPaymentHint, style: AppTextStyles.onPrimaryLabel)
          else if (subscription.expiresAt != null)
            Text(
              days != null && days >= 0
                  ? '${AppStrings.validTill} ${DateFormatter.shortDate(subscription.expiresAt!)} · '
                      '$days ${AppStrings.daysLeft}'
                  : '${AppStrings.expiredOn} ${DateFormatter.shortDate(subscription.expiresAt!)}',
              style: AppTextStyles.onPrimaryLabel,
            )
          else
            const Text(AppStrings.pickPlanBelow, style: AppTextStyles.onPrimaryLabel),
        ],
      ),
    );
  }
}
