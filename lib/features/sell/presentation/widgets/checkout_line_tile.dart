import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/catalog.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../../core/widgets/common/qty_stepper.dart';
import '../states/cart_state.dart';

/// One cart line: icon, name, unit price, line total and a stepper.
/// Swipe left to remove; tap to type an exact quantity / price.
class CheckoutLineTile extends StatelessWidget {
  final CartLine line;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;
  final VoidCallback onEdit;

  const CheckoutLineTile({
    super.key,
    required this.line,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey('line-${line.key}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSizes.lg),
        decoration: BoxDecoration(
          color: AppColors.errorSoft,
          borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
      ),
      child: AppCard(
        onTap: onEdit,
        padding: const EdgeInsets.all(AppSizes.smd),
        child: Row(
          children: [
            IconBubble(
              icon: line.isCustom ? Icons.edit_note_rounded : Catalog.iconForCategory(line.category),
              size: AppSizes.iconBubbleSm + AppSizes.xs,
            ),
            const SizedBox(width: AppSizes.smd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(line.name, style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(
                    '${CurrencyFormatter.format(line.price)} / ${line.unit}',
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: AppSizes.xxs),
                  Text(
                    CurrencyFormatter.format(line.total),
                    style: AppTextStyles.amount.copyWith(fontSize: AppSizes.fontMd),
                  ),
                ],
              ),
            ),
            QtyStepper(
              value: line.qty,
              unit: line.unit,
              onIncrement: onIncrement,
              onDecrement: onDecrement,
              onTapValue: onEdit,
            ),
          ],
        ),
      ),
    );
  }
}
