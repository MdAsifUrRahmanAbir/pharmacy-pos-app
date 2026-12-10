import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../common_models/supplier_transaction_model.dart';

/// One ledger line: purchase (with product / qty), payment or advance.
class SupplierTransactionTile extends StatelessWidget {
  final SupplierTransactionModel entry;
  final VoidCallback? onTap;

  const SupplierTransactionTile({super.key, required this.entry, this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = entry;
    final isPurchase = t.type == SupplierTxnType.purchase;
    final color = switch (t.type) {
      SupplierTxnType.purchase => AppColors.warning,
      SupplierTxnType.payment => AppColors.success,
      SupplierTxnType.advance => AppColors.primary,
    };
    final title = isPurchase && t.productName.isNotEmpty
        ? '${t.productName}${t.qty > 0 ? ' × ${CurrencyFormatter.qty(t.qty)} ${t.unit}' : ''}'
        : t.type.label;
    final details = [
      DateFormatter.dateTime(t.createdAt),
      if (t.methodName.isNotEmpty) t.methodName,
      if (t.note.isNotEmpty) t.note,
    ].join(' · ');

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSizes.smd),
      child: Row(
        children: [
          IconBubble(icon: t.type.icon, color: color),
          const SizedBox(width: AppSizes.smd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(details, style: AppTextStyles.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatter.format(t.amount),
                style: AppTextStyles.title.copyWith(color: isPurchase ? AppColors.textPrimary : color),
              ),
              if (isPurchase)
                Text(
                  t.paid > 0
                      ? '${AppStrings.paid} ${CurrencyFormatter.format(t.paid)}'
                      : AppStrings.bill,
                  style: AppTextStyles.caption,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
