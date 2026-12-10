import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../common_models/subscription_models.dart';

/// Same look as [SetupBanner]: a trial / plan ending soon, a payment being
/// checked, or an expired (read-only) subscription. Tapping opens
/// Subscription. Returns nothing when there's nothing to say.
class SubscriptionBanner extends StatelessWidget {
  final ShopSubscriptionModel subscription;
  final VoidCallback onTap;

  /// Paid plans get a reminder this many days before they end.
  static const int warnDays = 3;

  const SubscriptionBanner({super.key, required this.subscription, required this.onTap});

  static bool shouldShow(ShopSubscriptionModel s) {
    final status = s.effectiveStatus;
    if (status == SubscriptionStatus.none) return false;
    if (!s.isUsable) return true;
    if (status == SubscriptionStatus.pendingPayment) return true;
    final days = s.daysLeft;
    return s.isTrial || (days != null && days <= warnDays);
  }

  @override
  Widget build(BuildContext context) {
    if (!shouldShow(subscription)) return const SizedBox.shrink();
    final status = subscription.effectiveStatus;
    final days = subscription.daysLeft ?? 0;

    final (IconData icon, Color color, Color background, String title, String message) = switch (status) {
      SubscriptionStatus.pendingPayment => (
          Icons.hourglass_top_rounded,
          AppColors.warning,
          AppColors.warningSoft,
          AppStrings.subPending,
          AppStrings.pendingPaymentHint,
        ),
      _ when !subscription.isUsable => (
          Icons.lock_clock_rounded,
          AppColors.error,
          AppColors.errorSoft,
          AppStrings.subExpiredBannerTitle,
          AppStrings.subExpiredBannerMessage,
        ),
      _ => (
          Icons.workspace_premium_rounded,
          AppColors.primary,
          AppColors.surface,
          '${subscription.isTrial ? AppStrings.trialEndsIn : AppStrings.planEndsIn} $days ${AppStrings.daysChoosePlan}',
          subscription.planName,
        ),
    };

    return AppCard(
      onTap: onTap,
      selected: true,
      color: background,
      padding: const EdgeInsets.all(AppSizes.md),
      child: Row(
        children: [
          IconBubble(icon: icon, color: color, background: AppColors.surface),
          const SizedBox(width: AppSizes.smd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.titleBold.copyWith(color: color == AppColors.primary ? null : color)),
                if (message.isNotEmpty) Text(message, style: AppTextStyles.caption),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: color),
        ],
      ),
    );
  }
}
