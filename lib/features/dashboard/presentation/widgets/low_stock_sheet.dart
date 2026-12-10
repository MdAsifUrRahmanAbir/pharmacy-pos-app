import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/catalog.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../../core/widgets/common/status_pill.dart';
import '../../../common_models/product_model.dart';

/// Alerts sheet: products at or below their low-stock level.
class LowStockSheet extends StatelessWidget {
  final List<ProductModel> products;
  final ValueChanged<ProductModel> onOpen;

  const LowStockSheet({super.key, required this.products, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSizes.xl),
        child: Column(
          children: [
            IconBubble(icon: Icons.check_circle_outline_rounded, color: AppColors.success, size: AppSizes.avatarLg),
            SizedBox(height: AppSizes.md),
            Text(AppStrings.allStocked, style: AppTextStyles.titleBold),
          ],
        ),
      );
    }
    return Column(
      children: [
        for (final p in products)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: IconBubble(
              icon: Catalog.iconForCategory(p.category),
              size: AppSizes.iconBubbleSm,
              color: p.isOutOfStock ? AppColors.error : AppColors.warning,
            ),
            title: Text(p.name, style: AppTextStyles.title),
            subtitle: Text(
              '${AppStrings.alertAt} ${CurrencyFormatter.qty(p.lowStockAlert)} ${p.unit}',
              style: AppTextStyles.caption,
            ),
            trailing: StatusPill(
              label: p.isOutOfStock ? AppStrings.outOfStock : '${CurrencyFormatter.qty(p.sellableStock)} ${p.unit}',
              tone: p.isOutOfStock ? StatusTone.error : StatusTone.warning,
            ),
            onTap: () {
              Navigator.of(context).pop();
              onOpen(p);
            },
          ),
      ],
    );
  }
}
