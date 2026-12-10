import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../common_models/subscription_models.dart';

/// "Try Pharmacy POS free — 1-month free trial · up to 2 employees", shown
/// until the shop has used its trial. Length and limit come from the plan.
class TrialCard extends StatelessWidget {
  final SubscriptionPlanModel plan;
  final bool loading;
  final VoidCallback onStart;

  const TrialCard({super.key, required this.plan, required this.loading, required this.onStart});

  @override
  Widget build(BuildContext context) {
    final employees = plan.isUnlimitedEmployees
        ? AppStrings.unlimitedEmployees
        : '${AppStrings.upTo} ${plan.maxEmployees} ${AppStrings.employeesLower}';
    return AppCard(
      selected: true,
      color: AppColors.primarySoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBubble(icon: Icons.card_giftcard_rounded, background: AppColors.surface),
              const SizedBox(width: AppSizes.smd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(AppStrings.freeTrialTitle, style: AppTextStyles.titleBold),
                    Text('${plan.durationMonths}${AppStrings.monthFreeTrial} · $employees', style: AppTextStyles.caption),
                  ],
                ),
              ),
            ],
          ),
          if (plan.features.isNotEmpty) ...[
            const SizedBox(height: AppSizes.smd),
            for (final f in plan.features)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSizes.xs),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, color: AppColors.success, size: AppSizes.iconSm),
                    const SizedBox(width: AppSizes.sm),
                    Expanded(child: Text(f, style: AppTextStyles.body)),
                  ],
                ),
              ),
          ],
          const SizedBox(height: AppSizes.smd),
          PrimaryButton(
            label: AppStrings.startFreeTrial,
            icon: Icons.rocket_launch_rounded,
            loading: loading,
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}
