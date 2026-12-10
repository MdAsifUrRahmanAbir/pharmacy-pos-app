import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/status_pill.dart';
import '../../../common_models/app_config_model.dart';
import '../../../common_models/subscription_models.dart';

/// One plan: name, price in the subscription currency set in the admin site
/// (or Google Play's localized price), per-month equivalent, badge,
/// features and a subscribe button.
class PlanCard extends StatelessWidget {
  final SubscriptionPlanModel plan;
  final SubscriptionCurrency currency; // from app_config/public
  final String? storePrice; // Google Play's localized price, when loaded
  final bool isCurrent;
  final bool loading;
  final VoidCallback? onSubscribe;

  const PlanCard({
    super.key,
    required this.plan,
    required this.currency,
    this.storePrice,
    required this.isCurrent,
    this.loading = false,
    required this.onSubscribe,
  });

  String _money(num v) => CurrencyFormatter.format(v, symbol: currency.symbol);

  String get _period => switch (plan.durationMonths) {
        1 => AppStrings.perMonth,
        12 => AppStrings.perYear,
        final m => '/ $m ${AppStrings.months}',
      };

  @override
  Widget build(BuildContext context) {
    final price = storePrice ?? _money(plan.price);
    return AppCard(
      selected: isCurrent || plan.highlight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(plan.name, style: AppTextStyles.titleBold)),
              if (isCurrent)
                const StatusPill(label: AppStrings.currentPlan, tone: StatusTone.success)
              else if (plan.badge.isNotEmpty)
                Flexible(child: StatusPill(label: plan.badge, tone: StatusTone.info)),
            ],
          ),
          const SizedBox(height: AppSizes.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AnimatedSwitcher(
                duration: AppDurations.medium,
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(a),
                    child: child,
                  ),
                ),
                child: Text(
                  price,
                  key: ValueKey(price),
                  style: AppTextStyles.amountLarge.copyWith(fontSize: AppSizes.fontXxl + 4),
                ),
              ),
              const SizedBox(width: AppSizes.xs),
              Padding(
                padding: const EdgeInsets.only(bottom: AppSizes.xs),
                child: Text(_period, style: AppTextStyles.caption),
              ),
            ],
          ),
          if (plan.durationMonths > 1)
            Text(
              '${AppStrings.approxPrefix} ${_money(plan.perMonth)}${AppStrings.perMonthShort}',
              style: AppTextStyles.label.copyWith(color: AppColors.success),
            ),
          const SizedBox(height: AppSizes.smd),
          _FeatureRow(
            text: plan.isUnlimitedEmployees
                ? '${AppStrings.unlimitedEmployees[0].toUpperCase()}${AppStrings.unlimitedEmployees.substring(1)}'
                : '${AppStrings.upTo} ${plan.maxEmployees} ${AppStrings.employeesLower}',
          ),
          for (final f in plan.features) _FeatureRow(text: f),
          const SizedBox(height: AppSizes.smd),
          isCurrent
              ? SecondaryButton(label: AppStrings.renew, icon: Icons.autorenew_rounded, onPressed: onSubscribe)
              : PrimaryButton(
                  label: '${AppStrings.subscribe} · $price',
                  icon: Icons.workspace_premium_rounded,
                  loading: loading,
                  onPressed: onSubscribe,
                ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final String text;
  const _FeatureRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_rounded, color: AppColors.success, size: AppSizes.iconSm),
          const SizedBox(width: AppSizes.sm),
          Expanded(child: Text(text, style: AppTextStyles.body)),
        ],
      ),
    );
  }
}
