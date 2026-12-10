import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/session/access_guard.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/circle_icon_button.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/utility/confirm_dialog.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../common_models/sale_model.dart';
import '../../../common_models/product_model.dart';
import '../../../common_models/shop_settings_model.dart';
import '../../../payment_methods/data/repositories/payment_methods_repository.dart';
import '../../../products/data/repositories/products_repository.dart';
import '../../../shop_settings/data/repositories/shop_settings_repository.dart';
import '../../data/repositories/sales_repository.dart';
import '../widgets/invoice_share_sheet.dart';
import '../widgets/receipt_card.dart';
import '../widgets/receive_payment_sheet.dart';

class InvoiceDetailMobileView extends ConsumerWidget {
  final String saleId;

  const InvoiceDetailMobileView({super.key, required this.saleId});

  Future<void> _void(BuildContext context, WidgetRef ref, SaleModel sale) async {
    if (!AccessGuard.canManage(context, ref)) return;
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.voidInvoiceTitle,
      message: AppStrings.voidInvoiceMessage,
      confirmLabel: AppStrings.voidLabel,
    );
    if (!ok) return;
    try {
      final products = {for (final p in ref.read(productsStreamProvider).value ?? const <ProductModel>[]) p.id: p};
      await ref.read(salesRepositoryProvider).voidSale(sale, products: products);
      if (!context.mounted) return;
      CustomSnackBar.success(context, AppStrings.invoiceVoided);
      context.pop();
    } catch (e) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  void _receive(BuildContext context, WidgetRef ref, SaleModel sale) {
    if (!AccessGuard.canWrite(context, ref)) return;
    CustomBottomSheet.show<bool>(
      context,
      title: AppStrings.receivePayment,
      child: ReceivePaymentSheet(
        due: sale.due,
        methods: ref.read(activePaymentMethodsProvider),
        onSubmit: (amount, method) =>
            ref.read(salesRepositoryProvider).receivePayment(sale: sale, amount: amount, method: method),
      ),
    ).then((done) {
      if (done == true && context.mounted) CustomSnackBar.success(context, AppStrings.paymentReceived);
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saleAsync = ref.watch(saleProvider(saleId));
    final shop = ref.watch(shopSettingsProvider).value ?? const ShopSettingsModel();
    final sale = saleAsync.value;

    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(
            title: sale?.invoiceNo ?? AppStrings.invoice,
            actions: [
              if (sale != null) ...[
                CircleIconButton(
                  icon: Icons.print_outlined,
                  onTap: () => InvoiceActions.print(context, ref, sale),
                  tooltip: AppStrings.print,
                ),
                CircleIconButton(
                  icon: Icons.ios_share_rounded,
                  onTap: () => InvoiceActions.showSheet(context, ref, sale),
                  tooltip: AppStrings.share,
                ),
                CircleIconButton(
                  icon: Icons.delete_outline_rounded,
                  iconColor: AppColors.error,
                  onTap: () => _void(context, ref, sale),
                  tooltip: AppStrings.voidLabel,
                ),
              ],
            ],
          ),
          Expanded(
            child: saleAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSizes.mdl),
                child: SkeletonBox(height: 420),
              ),
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(saleProvider(saleId))),
              data: (s) => s == null
                  ? const EmptyState(icon: Icons.receipt_long_outlined, title: AppStrings.invoiceNotFound)
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.xs, AppSizes.mdl, AppSizes.lg),
                      children: [FadeSlideIn(child: ReceiptCard(sale: s, shop: shop))],
                    ),
            ),
          ),
          if (sale != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.sm, AppSizes.mdl, AppSizes.md),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryButton(
                          label: AppStrings.whatsApp,
                          icon: Icons.chat_rounded,
                          onPressed: () => InvoiceActions.whatsApp(context, ref, sale),
                        ),
                      ),
                      const SizedBox(width: AppSizes.smd),
                      Expanded(
                        child: SecondaryButton(
                          label: AppStrings.email,
                          icon: Icons.email_outlined,
                          onPressed: () => InvoiceActions.email(context, ref, sale),
                        ),
                      ),
                    ],
                  ),
                  if (sale.hasDue) ...[
                    const SizedBox(height: AppSizes.sm),
                    PrimaryButton(
                      label: AppStrings.receivePayment,
                      icon: Icons.payments_outlined,
                      onPressed: () => _receive(context, ref, sale),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
