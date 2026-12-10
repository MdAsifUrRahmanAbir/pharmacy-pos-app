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

/// Catalog tile on the Products tab: icon, name, category, price and
/// stock. Tap = edit, long-press = quick stock adjust.
class ProductGridCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const ProductGridCard({super.key, required this.product, required this.onTap, required this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final stockColor = product.isOutOfStock
        ? AppColors.error
        : product.isLowStock
            ? AppColors.warning
            : AppColors.textPrimary;

    return AppCard(
      onTap: onTap,
      onLongPress: onLongPress,
      padding: const EdgeInsets.all(AppSizes.md),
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
              if (product.hasExpiredStock)
                const StatusPill(label: AppStrings.expired, tone: StatusTone.error)
              else if (product.isOutOfStock)
                const StatusPill(label: AppStrings.outOfStock, tone: StatusTone.error)
              else if (product.isLowStock)
                const StatusPill(label: AppStrings.lowStock, tone: StatusTone.warning)
              else if (product.isExpiringSoon)
                const StatusPill(label: AppStrings.expiringSoon, tone: StatusTone.warning)
              else if (product.barcode.isNotEmpty)
                const OutlineMarkIcon(icon: Icons.qr_code_2_rounded),
            ],
          ),
          const SizedBox(height: AppSizes.smd),
          Text(product.displayName, style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: AppSizes.xxs),
          Text(
            [
              product.genericName.isNotEmpty ? product.genericName : product.category,
              if (product.manufacturer.isNotEmpty) product.manufacturer,
            ].join(' · '),
            style: AppTextStyles.caption.copyWith(color: AppColors.generic, fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            [
              if (product.genericName.isNotEmpty) product.category,
              if (product.nextExpiry != null) '${AppStrings.expires} ${DateFormatter.shortDate(product.nextExpiry!)}',
              if (product.rackLocation.isNotEmpty) '${AppStrings.rack} ${product.rackLocation}',
            ].join(' · '),
            style: AppTextStyles.caption.copyWith(
              color: product.hasExpiredStock
                  ? AppColors.error
                  : product.isExpiringSoon
                      ? AppColors.warning
                      : null,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(CurrencyFormatter.format(product.price), style: AppTextStyles.amount),
                ),
              ),
              const SizedBox(width: AppSizes.xs),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    product.trackStock ? CurrencyFormatter.qty(product.stock) : '∞',
                    style: AppTextStyles.titleBold.copyWith(color: stockColor),
                  ),
                  Text(product.unit, style: AppTextStyles.caption.copyWith(fontSize: AppSizes.fontXs)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
