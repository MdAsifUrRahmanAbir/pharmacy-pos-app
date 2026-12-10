import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/access_guard.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/circle_icon_button.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/utility/animated_amount.dart';
import '../../../../core/widgets/utility/confirm_dialog.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../routes/route_names.dart';
import '../controllers/cart_controller.dart';
import '../states/cart_state.dart';
import 'checkout_line_tile.dart';
import 'held_sales_sheet.dart';
import 'line_edit_sheet.dart';

/// Tablet counter: the current bill, always visible beside the medicine
/// grid. Change quantities right here, then go to checkout for customer,
/// discount and payment.
class BillPanel extends ConsumerWidget {
  const BillPanel({super.key});

  static const double width = 380;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartControllerProvider);
    final ctrl = ref.read(cartControllerProvider.notifier);

    void increment(CartLine line) {
      if (ctrl.increment(line.key) == AddResult.limitReached) {
        HapticFeedback.heavyImpact();
        CustomSnackBar.error(context, '${AppStrings.onlyInStock} ${CurrencyFormatter.qty(line.maxQty ?? 0)} ${line.unit}');
      }
    }

    void edit(CartLine line) {
      CustomBottomSheet.show<void>(
        context,
        child: LineEditSheet(
          name: line.name,
          unit: line.unit,
          qty: line.qty,
          price: line.price,
          maxQty: line.maxQty,
          onSave: (qty, price) {
            ctrl.setQty(line.key, qty);
            ctrl.setPrice(line.key, price);
          },
        ),
      );
    }

    Future<void> clear() async {
      final ok = await ConfirmDialog.show(
        context,
        title: AppStrings.clearCartTitle,
        message: AppStrings.clearCartMessage,
        confirmLabel: AppStrings.clear,
      );
      if (ok) ctrl.clear();
    }

    return Container(
      width: width,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(left: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        left: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.md, AppSizes.md, AppSizes.sm),
              child: Row(
                children: [
                  const Icon(Icons.receipt_long_rounded, color: AppColors.primary),
                  const SizedBox(width: AppSizes.sm),
                  const Expanded(child: Text(AppStrings.currentBill, style: AppTextStyles.pageTitle)),
                  if (!cart.isEmpty) ...[
                    CircleIconButton(
                      icon: Icons.pause_circle_outline_rounded,
                      tooltip: AppStrings.holdSale,
                      background: AppColors.background,
                      onTap: () => HeldSaleActions.holdCart(context, ref),
                    ),
                    const SizedBox(width: AppSizes.xs),
                    CircleIconButton(
                      icon: Icons.delete_sweep_outlined,
                      tooltip: AppStrings.clear,
                      background: AppColors.background,
                      onTap: clear,
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: cart.isEmpty
                  ? const EmptyState(
                      icon: Icons.medication_outlined,
                      title: AppStrings.cartEmptyTitle,
                      message: AppStrings.cartEmptyHint,
                    )
                  : ColoredBox(
                      color: AppColors.background,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(AppSizes.smd),
                        itemCount: cart.lines.length,
                        separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
                        itemBuilder: (context, i) {
                          final line = cart.lines[i];
                          return CheckoutLineTile(
                            key: ValueKey(line.key),
                            line: line,
                            onIncrement: () => increment(line),
                            onDecrement: () => ctrl.decrement(line.key),
                            onRemove: () => ctrl.remove(line.key),
                            onEdit: () => edit(line),
                          );
                        },
                      ),
                    ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.md, AppSizes.mdl, AppSizes.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Row(label: '${AppStrings.items} (${CurrencyFormatter.qty(cart.itemCount)})', value: cart.subtotal),
                  if (cart.discount > 0) _Row(label: AppStrings.discount, value: -cart.discount),
                  if (cart.vat > 0) _Row(label: AppStrings.vat, value: cart.vat),
                  const SizedBox(height: AppSizes.xs),
                  Row(
                    children: [
                      const Expanded(child: Text(AppStrings.total, style: AppTextStyles.titleBold)),
                      AnimatedAmount(
                        value: cart.total,
                        style: AppTextStyles.amountLarge.copyWith(color: AppColors.primary),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.md),
                  PrimaryButton(
                    label: AppStrings.checkout,
                    icon: Icons.arrow_forward_rounded,
                    onPressed: cart.isEmpty
                        ? null
                        : () {
                            if (AccessGuard.canWrite(context, ref)) context.push(RouteNames.checkout);
                          },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final double value;

  const _Row({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.xxs),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.bodySecondary)),
          Text(CurrencyFormatter.format(value), style: AppTextStyles.body),
        ],
      ),
    );
  }
}
