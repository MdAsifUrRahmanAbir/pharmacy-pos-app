import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/utility/animated_amount.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../routes/route_names.dart';
import '../../../common_models/sale_model.dart';
import '../../../invoices/presentation/widgets/invoice_share_sheet.dart';
import '../widgets/success_check.dart';

class SaleSuccessMobileView extends ConsumerWidget {
  final SaleModel sale;

  const SaleSuccessMobileView({super.key, required this.sale});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget row(String label, String value, {Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSizes.xs),
          child: Row(
            children: [
              Text(label, style: AppTextStyles.bodySecondary),
              const Spacer(),
              Text(value, style: AppTextStyles.label.copyWith(color: color, fontSize: AppSizes.fontMd)),
            ],
          ),
        );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.mdl),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: AppSizes.lg),
                    const SuccessCheck(),
                    const FadeSlideIn(
                      index: 3,
                      child: Text(AppStrings.saleCompleted, style: AppTextStyles.pageTitle),
                    ),
                    const SizedBox(height: AppSizes.xs),
                    FadeSlideIn(index: 4, child: Text(sale.invoiceNo, style: AppTextStyles.caption)),
                    const SizedBox(height: AppSizes.md),
                    FadeSlideIn(
                      index: 5,
                      child: AnimatedAmount(value: sale.total, style: AppTextStyles.amountLarge),
                    ),
                    const SizedBox(height: AppSizes.lg),
                    FadeSlideIn(
                      index: 6,
                      child: AppCard(
                        child: Column(
                          children: [
                            row(AppStrings.customer,
                                sale.customerName.isEmpty ? AppStrings.walkInCustomer : sale.customerName),
                            row(AppStrings.items, CurrencyFormatter.qty(sale.itemCount)),
                            row(AppStrings.payment, sale.paymentLabel),
                            if (sale.isSplitPayment)
                              for (final t in sale.tenders) row(t.name, CurrencyFormatter.format(t.amount))
                            else
                              row(AppStrings.paid, CurrencyFormatter.format(sale.tendered)),
                            if (sale.hasVat)
                              row('${AppStrings.vat} (${CurrencyFormatter.qty(sale.vatRate)}%)',
                                  CurrencyFormatter.format(sale.vat)),
                            if (sale.change > 0)
                              row(AppStrings.change, CurrencyFormatter.format(sale.change), color: AppColors.success),
                            if (sale.hasDue)
                              row(AppStrings.due, CurrencyFormatter.format(sale.due), color: AppColors.warning),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSizes.md),
                    FadeSlideIn(
                      index: 7,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: SecondaryButton(
                                  label: AppStrings.print,
                                  icon: Icons.print_outlined,
                                  onPressed: () => InvoiceActions.print(context, ref, sale),
                                ),
                              ),
                              const SizedBox(width: AppSizes.smd),
                              Expanded(
                                child: SecondaryButton(
                                  label: AppStrings.whatsApp,
                                  icon: Icons.chat_rounded,
                                  onPressed: () => InvoiceActions.whatsApp(context, ref, sale),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSizes.smd),
                          Row(
                            children: [
                              Expanded(
                                child: SecondaryButton(
                                  label: AppStrings.email,
                                  icon: Icons.email_outlined,
                                  onPressed: () => InvoiceActions.email(context, ref, sale),
                                ),
                              ),
                              const SizedBox(width: AppSizes.smd),
                              Expanded(
                                child: SecondaryButton(
                                  label: AppStrings.moreOptions,
                                  icon: Icons.ios_share_rounded,
                                  onPressed: () => InvoiceActions.showSheet(context, ref, sale),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.smd),
                    FadeSlideIn(
                      index: 8,
                      child: SecondaryButton(
                        label: AppStrings.viewInvoice,
                        icon: Icons.receipt_long_outlined,
                        onPressed: () => context.pushReplacement(RouteNames.invoiceDetail, extra: sale.id),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSizes.md),
            PrimaryButton(
              label: AppStrings.newSale,
              icon: Icons.add_shopping_cart_rounded,
              onPressed: () => context.pop(),
            ),
          ],
        ),
      ),
    );
  }
}
