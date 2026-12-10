import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../common_models/subscription_models.dart';

/// Shown before buying while the current plan still has time left: what the
/// shop has now, what it is buying and the new end date (old days + new
/// days). Resolves to `true` when the owner continues.
class RenewalConfirmDialog extends StatelessWidget {
  final ShopSubscriptionModel current;
  final SubscriptionPlanModel plan;
  final DateTime now;

  const RenewalConfirmDialog({super.key, required this.current, required this.plan, required this.now});

  static Future<bool> show(
    BuildContext context, {
    required ShopSubscriptionModel current,
    required SubscriptionPlanModel plan,
    required DateTime now,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => RenewalConfirmDialog(current: current, plan: plan, now: now),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final ends = current.expiresAt!;
    final left = current.daysLeftAt(now) ?? 0;
    final newEnd = current.renewalEndAt(plan.durationDays, now);
    final samePlan = current.planId == plan.id;
    final pending = current.status == SubscriptionStatus.pendingPayment;

    return AlertDialog(
      title: Text(samePlan ? AppStrings.renewEarlyTitle : AppStrings.changePlanTitle, style: AppTextStyles.titleBold),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _row(AppStrings.renewCurrentPlan, current.planName.isEmpty ? '-' : current.planName),
            _row(AppStrings.renewEndsOn, '${DateFormatter.shortDate(ends)} · ${AppStrings.daysLeftCount(left)}'),
            const Divider(height: AppSizes.lg, color: AppColors.divider),
            _row(AppStrings.renewNewPlan, '${plan.name} · ${AppStrings.daysCount(plan.durationDays)}'),
            _row(AppStrings.renewNewEnd, DateFormatter.shortDate(newEnd), strong: true),
            const SizedBox(height: AppSizes.smd),
            Container(
              padding: const EdgeInsets.all(AppSizes.smd),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              ),
              child: Text(AppStrings.renewDaysAdded(left, plan.durationDays), style: AppTextStyles.body),
            ),
            if (pending) ...[
              const SizedBox(height: AppSizes.sm),
              Container(
                padding: const EdgeInsets.all(AppSizes.smd),
                decoration: BoxDecoration(
                  color: AppColors.errorSoft,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
                child: Text(
                  AppStrings.renewPendingWarning,
                  style: AppTextStyles.body.copyWith(color: AppColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(AppSizes.md, 0, AppSizes.md, AppSizes.md),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(AppStrings.cancel, style: TextStyle(color: AppColors.textSecondary)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusFull)),
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(AppStrings.continueLabel),
        ),
      ],
    );
  }

  Widget _row(String label, String value, {bool strong = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSizes.xxs),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: AppTextStyles.bodySecondary)),
        const SizedBox(width: AppSizes.sm),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: strong ? AppTextStyles.titleBold.copyWith(color: AppColors.primary) : AppTextStyles.title,
          ),
        ),
      ],
    ),
  );
}
