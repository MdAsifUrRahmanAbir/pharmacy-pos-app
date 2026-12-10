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

/// Product tile on the POS grid, styled like the device cards in the
/// design. Tap anywhere to add one; the + button turns into the in-cart
/// quantity and pops on every add. [onAdd] receives the button's context
/// so the fly-to-cart animation can start from it.
class PosProductCard extends StatelessWidget {
  final ProductModel product;
  final double qtyInCart;
  final void Function(BuildContext originContext) onAdd;
  final VoidCallback? onLongPress;

  const PosProductCard({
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
      builder: (cardContext) => AnimatedOpacity(
        duration: AppDurations.medium,
        opacity: disabled ? 0.55 : 1,
        child: AppCard(
          selected: inCart,
          padding: const EdgeInsets.all(AppSizes.md),
          onTap: () => onAdd(cardContext),
          onLongPress: onLongPress,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconBubble(icon: Catalog.iconForCategory(product.category)),
                  if (product.prescriptionRequired) ...[
                    const SizedBox(width: AppSizes.xs),
                    const RxBadge(),
                  ],
                  const Spacer(),
                  _StockMark(product: product),
                ],
              ),
              const SizedBox(height: AppSizes.smd),
              Text(product.displayName, style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: AppSizes.xxs),
              Text(
                product.genericName.isNotEmpty ? product.genericName : product.category,
                style: AppTextStyles.caption.copyWith(color: AppColors.generic, fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                [
                  if (product.trackStock)
                    '${CurrencyFormatter.qty(product.sellableStock - qtyInCart)} ${product.unit} ${AppStrings.left}'
                  else
                    product.category,
                  if (product.rackLocation.isNotEmpty) '${AppStrings.rack} ${product.rackLocation}',
                ].join(' · '),
                style: AppTextStyles.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(CurrencyFormatter.format(product.price), style: AppTextStyles.amount),
                    ),
                  ),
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

class _StockMark extends StatelessWidget {
  final ProductModel product;
  const _StockMark({required this.product});

  @override
  Widget build(BuildContext context) {
    if (product.isOutOfStock) return const StatusPill(label: AppStrings.outOfStock, tone: StatusTone.error);
    if (product.isLowStock) return const StatusPill(label: AppStrings.lowStock, tone: StatusTone.warning);
    if (product.isExpiringSoon) return const StatusPill(label: AppStrings.expiringSoon, tone: StatusTone.warning);
    if (product.barcode.isNotEmpty) return const OutlineMarkIcon(icon: Icons.qr_code_2_rounded);
    return const SizedBox.shrink();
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
      curve: Curves.easeOutBack,
      constraints: const BoxConstraints(minWidth: AppSizes.smallCircleButton + AppSizes.xs),
      height: AppSizes.smallCircleButton + AppSizes.xs,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.sm),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: inCart ? AppColors.primary : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppSizes.radiusFull),
      ),
      child: AnimatedSwitcher(
        duration: AppDurations.medium,
        transitionBuilder: (child, anim) => ScaleTransition(
          scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut),
          child: child,
        ),
        child: inCart
            ? Text(
                '×${CurrencyFormatter.qty(qty)}',
                key: ValueKey(qty),
                style: const TextStyle(
                  color: AppColors.textOnPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: AppSizes.fontMd,
                ),
              )
            : const Icon(Icons.add_rounded, key: ValueKey('add'), color: AppColors.primary),
      ),
    );
  }
}
