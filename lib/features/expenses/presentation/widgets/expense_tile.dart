import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/catalog.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../common_models/expense_model.dart';

/// Expense row. Swipe left to delete (confirmed by [confirmDelete]).
class ExpenseTile extends StatelessWidget {
  final ExpenseModel expense;
  final VoidCallback onTap;
  final Future<bool> Function() confirmDelete;

  const ExpenseTile({super.key, required this.expense, required this.onTap, required this.confirmDelete});

  @override
  Widget build(BuildContext context) {
    final e = expense;
    return Dismissible(
      key: ValueKey('expense-${e.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirmDelete(),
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
        onTap: onTap,
        padding: const EdgeInsets.all(AppSizes.smd),
        child: Row(
          children: [
            IconBubble(
              icon: Catalog.iconForExpense(e.category),
              size: AppSizes.iconBubbleSm + AppSizes.xs,
              color: AppColors.tintFor(e.category),
            ),
            const SizedBox(width: AppSizes.smd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.title, style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(
                    e.note.isEmpty ? '${e.category} · ${e.paymentMethod.label}' : '${e.category} · ${e.note}',
                    style: AppTextStyles.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Text(
              '-${CurrencyFormatter.format(e.amount)}',
              style: AppTextStyles.titleBold.copyWith(color: AppColors.error),
            ),
          ],
        ),
      ),
    );
  }
}
