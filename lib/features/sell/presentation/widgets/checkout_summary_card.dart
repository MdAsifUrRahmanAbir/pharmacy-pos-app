import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/utility/animated_amount.dart';
import '../states/cart_state.dart';

/// Blue totals card (same family as the stat strip in the design).
class CheckoutSummaryCard extends StatelessWidget {
  final CartState cart;

  const CheckoutSummaryCard({super.key, required this.cart});

  @override
  Widget build(BuildContext context) {
    const label = AppTextStyles.onPrimaryLabel;
    final value = AppTextStyles.onPrimaryLabel.copyWith(color: AppColors.textOnPrimary, fontWeight: FontWeight.w600);

    Widget row(String l, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSizes.xxs),
          child: Row(children: [Text(l, style: label), const Spacer(), Text(v, style: value)]),
        );

    return Container(
      padding: const EdgeInsets.all(AppSizes.mdl),
      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(AppSizes.radiusCard)),
      child: Column(
        children: [
          row('${AppStrings.subtotal} (${CurrencyFormatter.qty(cart.itemCount)} ${AppStrings.items})',
              CurrencyFormatter.format(cart.subtotal)),
          if (cart.discount > 0) row(AppStrings.discount, '-${CurrencyFormatter.format(cart.discount)}'),
          if (cart.vat > 0)
            row('${AppStrings.vat} (${CurrencyFormatter.qty(cart.vatRate)}%)', CurrencyFormatter.format(cart.vat)),
          const Divider(color: AppColors.onPrimaryDivider, height: AppSizes.lg),
          Row(
            children: [
              const Text(AppStrings.total, style: AppTextStyles.onPrimaryValue),
              const Spacer(),
              AnimatedAmount(
                value: cart.total,
                style: AppTextStyles.onPrimaryValue.copyWith(fontSize: AppSizes.fontXxl + 4),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
