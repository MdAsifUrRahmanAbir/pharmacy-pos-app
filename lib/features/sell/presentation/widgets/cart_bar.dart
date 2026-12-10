import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/utility/animated_amount.dart';
import '../../../../core/widgets/utility/tap_scale.dart';
import '../states/cart_state.dart';

/// Floating cart bar above the bottom nav. Turns blue once items are in
/// the cart; the bag icon bounces on every add ([CartState.addTick]) and
/// is the landing target ([iconKey]) for the fly-to-cart animation.
class CartBar extends StatelessWidget {
  final CartState cart;
  final GlobalKey iconKey;
  final VoidCallback onCheckout;

  const CartBar({super.key, required this.cart, required this.iconKey, required this.onCheckout});

  @override
  Widget build(BuildContext context) {
    final empty = cart.isEmpty;
    final fg = empty ? AppColors.textPrimary : AppColors.textOnPrimary;

    return TapScale(
      onTap: empty ? null : onCheckout,
      child: AnimatedContainer(
        duration: AppDurations.medium,
        curve: Curves.easeOut,
        height: AppSizes.cartBarHeight,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.sm),
        decoration: BoxDecoration(
          color: empty ? AppColors.surface : AppColors.primary,
          borderRadius: BorderRadius.circular(AppSizes.radiusFull),
          boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 18, offset: Offset(0, 6))],
        ),
        child: Row(
          children: [
            TweenAnimationBuilder<double>(
              key: ValueKey(cart.addTick),
              tween: Tween<double>(begin: cart.addTick == 0 ? 1.0 : 1.35, end: 1.0),
              duration: AppDurations.slow,
              curve: Curves.elasticOut,
              builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    key: iconKey,
                    width: AppSizes.circleButton,
                    height: AppSizes.circleButton,
                    decoration: BoxDecoration(
                      color: empty ? AppColors.primarySoft : AppColors.surface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.shopping_bag_outlined, color: AppColors.primary),
                  ),
                  if (!empty)
                    Positioned(
                      right: -AppSizes.xs,
                      top: -AppSizes.xs,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppSizes.xs + 2, vertical: AppSizes.xxs),
                        decoration: BoxDecoration(
                          color: AppColors.accentWarm,
                          borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                        ),
                        child: Text(
                          '${cart.lineCount}',
                          style: const TextStyle(
                            fontSize: AppSizes.fontXs,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSizes.smd),
            Expanded(
              child: AnimatedSwitcher(
                duration: AppDurations.medium,
                child: empty
                    ? const Align(
                        key: ValueKey('empty'),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          AppStrings.cartEmptyHint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: AppColors.textSecondary, fontSize: AppSizes.fontMd),
                        ),
                      )
                    : Column(
                        key: const ValueKey('filled'),
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${CurrencyFormatter.qty(cart.itemCount)} ${AppStrings.items}',
                            style: TextStyle(color: fg.withValues(alpha: 0.8), fontSize: AppSizes.fontSm),
                          ),
                          AnimatedAmount(
                            value: cart.total,
                            duration: AppDurations.medium,
                            style: TextStyle(color: fg, fontSize: AppSizes.fontXl, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
              ),
            ),
            AnimatedOpacity(
              duration: AppDurations.medium,
              opacity: empty ? 0 : 1,
              child: Container(
                height: AppSizes.circleButton,
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppStrings.checkout,
                      style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: AppSizes.fontMd),
                    ),
                    SizedBox(width: AppSizes.xs),
                    Icon(Icons.arrow_forward_rounded, color: AppColors.primary, size: AppSizes.iconSm),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
