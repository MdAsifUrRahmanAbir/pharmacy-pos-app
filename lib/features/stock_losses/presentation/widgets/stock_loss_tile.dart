import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../common_models/stock_loss_model.dart';

/// Damage / waste row. Swipe left to undo (confirmed by [confirmUndo]).
class StockLossTile extends StatelessWidget {
  final StockLossModel loss;
  final Future<bool> Function() confirmUndo;

  const StockLossTile({super.key, required this.loss, required this.confirmUndo});

  @override
  Widget build(BuildContext context) {
    final l = loss;
    final details = [
      '${CurrencyFormatter.qty(l.qty)} ${l.unit}',
      l.reason.label,
      if (l.note.isNotEmpty) l.note,
      if (l.note.isEmpty && l.employeeName.isNotEmpty) l.employeeName,
    ].join(' · ');
    return Dismissible(
      key: ValueKey('loss-${l.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirmUndo(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSizes.lg),
        decoration: BoxDecoration(
          color: AppColors.warningSoft,
          borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        ),
        child: const Icon(Icons.undo_rounded, color: AppColors.warning),
      ),
      child: AppCard(
        padding: const EdgeInsets.all(AppSizes.smd),
        child: Row(
          children: [
            IconBubble(icon: l.reason.icon, size: AppSizes.iconBubbleSm + AppSizes.xs, color: AppColors.error),
            const SizedBox(width: AppSizes.smd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.productName, style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(details, style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            Text(
              '-${CurrencyFormatter.format(l.value)}',
              style: AppTextStyles.titleBold.copyWith(color: AppColors.error),
            ),
          ],
        ),
      ),
    );
  }
}
