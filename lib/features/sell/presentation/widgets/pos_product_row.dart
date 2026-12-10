import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/catalog.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../../core/widgets/common/rx_badge.dart';
import '../../../../core/widgets/common/status_pill.dart';
import '../../../../core/widgets/utility/tap_scale.dart';
import '../../../common_models/product_model.dart';

/// One medicine on the POS counter list: icon, brand name (+ Rx), generic
/// in teal, stock / rack / status, and the price with an add button that
/// turns into the in-cart quantity. Tap anywhere adds one; long-press opens
/// the quantity editor. [onAdd] gets the button's context so the
/// fly-to-cart animation can start from it.
class PosProductRow extends StatelessWidget {
  final ProductModel product;
  final double qtyInCart;
  final void Function(BuildContext originContext) onAdd;
  final VoidCallback? onLongPress;

  const PosProductRow({
    super.key,
    required this.product,
    required this.qtyInCart,
    required this.onAdd,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final inCart = qtyInCart > 0;
    final disabled = product.isOutOfStock;

    return Builder(
      builder: (rowContext) => AnimatedOpacity(
        duration: AppDurations.medium,
        opacity: disabled ? 0.55 : 1,
        child: AppCard(
          selected: inCart,
          height: AppSizes.productRowHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.smd, vertical: AppSizes.sm),
          onTap: () => onAdd(rowContext),
          onLongPress: onLongPress,
          child: Row(
            children: [
              IconBubble(icon: Catalog.iconForCategory(product.category), size: AppSizes.iconBubbleSm + AppSizes.xs),
              const SizedBox(width: AppSizes.smd),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            product.displayName,
                            style: AppTextStyles.titleBold.copyWith(fontSize: AppSizes.fontMd),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (product.prescriptionRequired) ...[
                          const SizedBox(width: AppSizes.xs),
                          const RxBadge(),
                        ],
                      ],
                    ),
                    Text(
                      product.genericName.isNotEmpty ? product.genericName : product.category,
                      style: AppTextStyles.caption.copyWith(color: AppColors.generic, fontWeight: FontWeight.w500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSizes.xxs),
                    _StockLine(product: product, qtyInCart: qtyInCart),
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.sm),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(CurrencyFormatter.format(product.price), style: AppTextStyles.amount.copyWith(fontSize: AppSizes.fontMd)),
                  const SizedBox(height: AppSizes.xs),
                  Builder(
                    builder: (buttonContext) => TapScale(
                      onTap: () => onAdd(buttonContext),
                      pressedScale: 0.85,
                      child: _AddButton(qty: qtyInCart),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StockLine extends StatelessWidget {
  final ProductModel product;
  final double qtyInCart;
  const _StockLine({required this.product, required this.qtyInCart});

  @override
  Widget build(BuildContext context) {
    final status = product.isOutOfStock
        ? const StatusPill(label: AppStrings.outOfStock, tone: StatusTone.error)
        : product.isLowStock
            ? const StatusPill(label: AppStrings.lowStock, tone: StatusTone.warning)
            : product.isExpiringSoon
                ? const StatusPill(label: AppStrings.expiringSoon, tone: StatusTone.warning)
                : null;
    final text = [
      if (product.trackStock) '${CurrencyFormatter.qty(product.sellableStock - qtyInCart)} ${product.unit} ${AppStrings.left}',
      if (product.rackLocation.isNotEmpty) '${AppStrings.rack} ${product.rackLocation}',
    ].join(' · ');

    return Row(
      children: [
        if (status != null) ...[status, const SizedBox(width: AppSizes.xs)],
        Flexible(
          child: Text(
            text,
            style: AppTextStyles.caption.copyWith(fontSize: AppSizes.fontXs + 1),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _AddButton extends StatelessWidget {
  final double qty;
  const _AddButton({required this.qty});

  @override
  Widget build(BuildContext context) {
    final inCart = qty > 0;
    return AnimatedContainer(
      duration: AppDurations.medium,
      curve: Curves.easeOut,
      constraints: const BoxConstraints(minWidth: AppSizes.smallCircleButton + AppSizes.xs),
      height: AppSizes.smallCircleButton - AppSizes.xs,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.sm),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: inCart ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: AppColors.primary),
      ),
      child: AnimatedSwitcher(
        duration: AppDurations.medium,
        transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
        child: inCart
            ? Text(
                '×${CurrencyFormatter.qty(qty)}',
                key: ValueKey(qty),
                style: const TextStyle(
                  color: AppColors.textOnPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: AppSizes.fontSm + 1,
                ),
              )
            : const Row(
                key: ValueKey('add'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, color: AppColors.primary, size: AppSizes.iconSm),
                  Text(
                    AppStrings.add,
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: AppSizes.fontSm),
                  ),
                ],
              ),
      ),
    );
  }
}
