import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_info.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/common/status_pill.dart';
import '../../../common_models/sale_model.dart';
import '../../../common_models/shop_settings_model.dart';

/// On-screen receipt — mirrors the printed one.
class ReceiptCard extends StatelessWidget {
  final SaleModel sale;
  final ShopSettingsModel shop;

  const ReceiptCard({super.key, required this.sale, required this.shop});

  @override
  Widget build(BuildContext context) {
    final logo = shop.invoiceLogo;
    Widget row(String l, String r, {TextStyle? style}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSizes.xxs + 1),
          child: Row(
            children: [
              Expanded(child: Text(l, style: style ?? AppTextStyles.bodySecondary)),
              Text(r, style: style ?? AppTextStyles.body),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(AppSizes.mdl),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppSizes.radiusCard)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (logo != null) ...[
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                child: Image.memory(logo, height: AppSizes.receiptLogo, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(height: AppSizes.sm),
          ],
          Text(
            shop.shopName.isEmpty ? AppInfo.appName : shop.shopName,
            textAlign: TextAlign.center,
            style: AppTextStyles.titleBold.copyWith(fontSize: AppSizes.fontXl),
          ),
          if (shop.invoiceAddress.isNotEmpty)
            Text(shop.invoiceAddress, textAlign: TextAlign.center, style: AppTextStyles.caption),
          if (shop.invoicePhone.isNotEmpty)
            Text(shop.invoicePhone, textAlign: TextAlign.center, style: AppTextStyles.caption),
          if (shop.invoiceEmail.isNotEmpty)
            Text(shop.invoiceEmail, textAlign: TextAlign.center, style: AppTextStyles.caption),
          if (shop.drugLicenseNo.trim().isNotEmpty)
            Text('${AppStrings.drugLicenseShort}: ${shop.drugLicenseNo.trim()}',
                textAlign: TextAlign.center, style: AppTextStyles.caption),
          const SizedBox(height: AppSizes.smd),
          Center(
            child: sale.hasDue
                ? const StatusPill(label: AppStrings.partiallyPaid, tone: StatusTone.warning)
                : const StatusPill(label: AppStrings.paid, tone: StatusTone.success),
          ),
          const _DashedDivider(),
          row(AppStrings.invoice, sale.invoiceNo, style: AppTextStyles.label),
          row(AppStrings.date, DateFormatter.dateTime(sale.createdAt)),
          row(AppStrings.customer, sale.customerName.isEmpty ? AppStrings.walkInCustomer : sale.customerName),
          if (sale.customerPhone.isNotEmpty) row(AppStrings.phone, sale.customerPhone),
          if (sale.employeeName.isNotEmpty) row(AppStrings.servedBy, sale.employeeName),
          const _DashedDivider(),
          for (final item in sale.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSizes.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.name, style: AppTextStyles.title.copyWith(fontSize: AppSizes.fontMd)),
                        Text(
                          '${CurrencyFormatter.qty(item.qty)} ${item.unit} × ${CurrencyFormatter.format(item.price)}',
                          style: AppTextStyles.caption,
                        ),
                        if (item.expiryDates.isNotEmpty)
                          Text(
                            '${AppStrings.expires}: '
                            '${{for (final d in item.expiryDates) DateFormatter.shortDate(d)}.join(', ')}',
                            style: AppTextStyles.caption.copyWith(fontSize: AppSizes.fontXs),
                          ),
                      ],
                    ),
                  ),
                  Text(CurrencyFormatter.format(item.total), style: AppTextStyles.label.copyWith(fontSize: AppSizes.fontMd)),
                ],
              ),
            ),
          const _DashedDivider(),
          row(AppStrings.subtotal, CurrencyFormatter.format(sale.subtotal)),
          if (sale.discount > 0) row(AppStrings.discount, '-${CurrencyFormatter.format(sale.discount)}'),
          if (sale.hasVat)
            row('${AppStrings.vat} (${CurrencyFormatter.qty(sale.vatRate)}%)', CurrencyFormatter.format(sale.vat)),
          row(AppStrings.total, CurrencyFormatter.format(sale.total), style: AppTextStyles.titleBold),
          for (final t in sale.paymentLines) row('${AppStrings.paid} (${t.name})', CurrencyFormatter.format(t.amount)),
          if (sale.change > 0) row(AppStrings.change, CurrencyFormatter.format(sale.change)),
          if (sale.hasDue)
            row(
              AppStrings.due,
              CurrencyFormatter.format(sale.due),
              style: AppTextStyles.titleBold.copyWith(color: AppColors.warning),
            ),
          if (sale.note.isNotEmpty) ...[
            const _DashedDivider(),
            Text('${AppStrings.note}: ${sale.note}', style: AppTextStyles.caption),
          ],
          const _DashedDivider(),
          if (shop.hasInvoicePolicy) ...[
            const Text(AppStrings.invoicePolicyTitle, style: AppTextStyles.label),
            const SizedBox(height: AppSizes.xxs),
            Text(shop.invoicePolicy.trim(), style: AppTextStyles.caption),
            const _DashedDivider(),
          ],
          if (shop.invoiceFooter.isNotEmpty)
            Text(shop.invoiceFooter, textAlign: TextAlign.center, style: AppTextStyles.caption),
          const SizedBox(height: AppSizes.smd),
          Text(
            '${AppInfo.appName} by ${AppInfo.developer} · ${AppStrings.getThisPos}: '
            'WhatsApp ${AppInfo.salesWhatsApp} · ${AppInfo.website}',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(fontSize: AppSizes.fontXs, color: AppColors.textHint),
          ),
        ],
      ),
    );
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.smd),
      child: LayoutBuilder(
        builder: (context, c) {
          const dash = 6.0;
          final count = (c.maxWidth / (dash * 2)).floor();
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              count,
              (_) => const SizedBox(
                width: dash,
                height: AppSizes.borderThin,
                child: ColoredBox(color: AppColors.border),
              ),
            ),
          );
        },
      ),
    );
  }
}
