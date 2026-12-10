import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../../core/widgets/common/status_pill.dart';
import '../../../common_models/sale_model.dart';

/// Invoice row: receipt icon, number, customer · time, total and status.
class InvoiceTile extends StatelessWidget {
  final SaleModel sale;
  final VoidCallback onTap;
  final bool showDate;

  const InvoiceTile({super.key, required this.sale, required this.onTap, this.showDate = false});

  @override
  Widget build(BuildContext context) {
    final when = showDate ? DateFormatter.dateTime(sale.createdAt) : DateFormatter.time(sale.createdAt);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSizes.smd),
      child: Row(
        children: [
          IconBubble(
            icon: sale.hasDue ? Icons.schedule_rounded : Icons.receipt_long_rounded,
            size: AppSizes.iconBubbleSm + AppSizes.xs,
            color: sale.hasDue ? AppColors.warning : AppColors.primary,
          ),
          const SizedBox(width: AppSizes.smd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sale.customerName.isEmpty ? AppStrings.walkInCustomer : sale.customerName,
                  style: AppTextStyles.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text('${sale.invoiceNo} · $when', style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(CurrencyFormatter.format(sale.total), style: AppTextStyles.titleBold),
              const SizedBox(height: AppSizes.xxs),
              sale.hasDue
                  ? StatusPill(label: '${AppStrings.due} ${CurrencyFormatter.compact(sale.due)}', tone: StatusTone.warning)
                  : const StatusPill(label: AppStrings.paid, tone: StatusTone.success),
            ],
          ),
        ],
      ),
    );
  }
}
