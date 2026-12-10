import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/catalog.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../../core/widgets/common/rx_badge.dart';
import '../../../../core/widgets/common/status_pill.dart';
import '../../../common_models/product_model.dart';

/// One medicine on the Products tab, laid out like a stock register row:
/// icon, brand name (+ Rx), generic · manufacturer in teal, category /
/// expiry / rack, and on the right the stock count over the price. A
/// status pill flags expired, out-of-stock, low or expiring stock.
/// Tap = edit, long-press = quick stock adjust.
class ProductListRow extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const ProductListRow({super.key, required this.product, required this.onTap, required this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final stockColor = product.isOutOfStock
        ? AppColors.error
        : product.isLowStock
            ? AppColors.warning
            : AppColors.textPrimary;
    final StatusPill? status = product.hasExpiredStock
        ? const StatusPill(label: AppStrings.expired, tone: StatusTone.error)
        : product.isOutOfStock
            ? const StatusPill(label: AppStrings.outOfStock, tone: StatusTone.error)
            : product.isLowStock
                ? const StatusPill(label: AppStrings.lowStock, tone: StatusTone.warning)
                : product.isExpiringSoon
                    ? const StatusPill(label: AppStrings.expiringSoon, tone: StatusTone.warning)
                    : null;
    final details = [
      if (product.genericName.isNotEmpty) product.category,
      if (product.nextExpiry != null) '${AppStrings.expires} ${DateFormatter.shortDate(product.nextExpiry!)}',
      if (product.rackLocation.isNotEmpty) '${AppStrings.rack} ${product.rackLocation}',
    ].join(' · ');

    return AppCard(
      onTap: onTap,
      onLongPress: onLongPress,
      height: AppSizes.productRowHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.smd, vertical: AppSizes.sm),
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
                  [
                    product.genericName.isNotEmpty ? product.genericName : product.category,
                    if (product.manufacturer.isNotEmpty) product.manufacturer,
                  ].join(' · '),
                  style: AppTextStyles.caption.copyWith(color: AppColors.generic, fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSizes.xxs),
                Row(
                  children: [
                    if (status != null) ...[status, const SizedBox(width: AppSizes.xs)],
                    Flexible(
                      child: Text(
                        details,
                        style: AppTextStyles.caption.copyWith(
                          fontSize: AppSizes.fontXs + 1,
                          color: product.hasExpiredStock
                              ? AppColors.error
                              : product.isExpiringSoon
                                  ? AppColors.warning
                                  : null,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: product.trackStock ? CurrencyFormatter.qty(product.stock) : '∞',
                      style: AppTextStyles.titleBold.copyWith(color: stockColor),
                    ),
                    TextSpan(text: ' ${product.unit}', style: AppTextStyles.caption.copyWith(fontSize: AppSizes.fontXs)),
                  ],
                ),
              ),
              Text(CurrencyFormatter.format(product.price), style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}
