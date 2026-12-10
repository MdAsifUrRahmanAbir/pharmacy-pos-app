import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../common_models/product_model.dart';

/// Pharmacy home card: how many medicines are expired or expire within
/// [ProductModel.expirySoonDays], with the soonest few listed.
class ExpiryAlertCard extends StatelessWidget {
  final List<ProductModel> products;
  final VoidCallback onTap;

  const ExpiryAlertCard({super.key, required this.products, required this.onTap});

  static const int _shown = 4;

  @override
  Widget build(BuildContext context) {
    final expired = products.where((p) => p.hasExpiredStock).toList();
    final soon = products.where((p) => !p.hasExpiredStock && p.isExpiringSoon).toList();
    final all = [...expired, ...soon]
      ..sort((a, b) => (a.nextExpiry ?? DateTime(9999)).compareTo(b.nextExpiry ?? DateTime(9999)));
    final ok = all.isEmpty;

    return AppCard(
      onTap: ok ? null : onTap,
      padding: const EdgeInsets.all(AppSizes.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconBubble(
                icon: ok ? Icons.verified_outlined : Icons.event_busy_rounded,
                color: ok ? AppColors.success : (expired.isNotEmpty ? AppColors.error : AppColors.warning),
              ),
              const SizedBox(width: AppSizes.smd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(AppStrings.expiryAlerts, style: AppTextStyles.titleBold),
                    const SizedBox(height: AppSizes.xxs),
                    Text(
                      ok
                          ? AppStrings.noExpiryAlerts
                          : [
                              if (expired.isNotEmpty) '${expired.length} ${AppStrings.expiredMedicines}',
                              if (soon.isNotEmpty) '${soon.length} ${AppStrings.expiringIn90}',
                            ].join(' · '),
                      style: AppTextStyles.caption.copyWith(
                        color: ok ? null : (expired.isNotEmpty ? AppColors.error : AppColors.warning),
                        fontWeight: ok ? null : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (!ok) const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
            ],
          ),
          if (!ok) ...[
            const SizedBox(height: AppSizes.smd),
            const Divider(height: 1),
            for (final p in all.take(_shown))
              Padding(
                padding: const EdgeInsets.only(top: AppSizes.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(p.displayName, style: AppTextStyles.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    if (p.trackStock)
                      Text(
                        '${CurrencyFormatter.qty(p.stock)} ${p.unit}  ',
                        style: AppTextStyles.caption,
                      ),
                    Text(
                      p.nextExpiry == null ? '' : DateFormatter.shortDate(p.nextExpiry!),
                      style: AppTextStyles.label.copyWith(
                        color: p.hasExpiredStock ? AppColors.error : AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
