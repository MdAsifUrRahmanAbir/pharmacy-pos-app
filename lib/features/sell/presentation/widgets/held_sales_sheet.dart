import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/access_guard.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../../core/widgets/utility/confirm_dialog.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../common_models/customer_model.dart';
import '../../../common_models/employee_model.dart';
import '../../../common_models/held_sale_model.dart';
import '../../../customers/data/repositories/customers_repository.dart';
import '../../../employees/data/repositories/employees_repository.dart';
import '../../../products/data/repositories/products_repository.dart';
import '../../data/repositories/held_sales_repository.dart';
import '../controllers/cart_controller.dart';

/// Hold / resume flows, shared by the Sell and Checkout screens.
class HeldSaleActions {
  HeldSaleActions._();

  static const Duration _lookupTimeout = Duration(seconds: 3);

  /// Asks for an optional name, parks the cart and empties it. Returns
  /// true when the cart was held.
  static Future<bool> holdCart(BuildContext context, WidgetRef ref) async {
    if (ref.read(cartControllerProvider).isEmpty || !AccessGuard.canWrite(context, ref)) return false;
    final label = await CustomBottomSheet.show<String>(context, title: AppStrings.holdSale, child: const _HoldSheet());
    if (label == null) return false;
    try {
      await _holdCurrent(ref, label);
      HapticFeedback.mediumImpact();
      if (context.mounted) CustomSnackBar.success(context, AppStrings.saleHeld);
      return true;
    } catch (e) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
      return false;
    }
  }

  static Future<void> _holdCurrent(WidgetRef ref, String label) async {
    final session = ref.read(authSessionControllerProvider);
    final cart = ref.read(cartControllerProvider);
    await ref
        .read(heldSalesRepositoryProvider)
        .hold(
          cart.toHeld(
            label: label,
            heldById: session.uid ?? '',
            heldByName: session.user?.name ?? '',
            at: DateTime.now(),
          ),
        );
    ref.read(cartControllerProvider.notifier).clear();
  }

  /// The list of held carts (with "Hold current cart" when the cart has
  /// items).
  static Future<void> openList(BuildContext context, WidgetRef ref) {
    return CustomBottomSheet.show<void>(
      context,
      title: AppStrings.heldSales,
      child: _HeldSalesList(
        onHoldCurrent: () {
          Navigator.of(context).pop();
          holdCart(context, ref);
        },
        onResume: (held) {
          Navigator.of(context).pop();
          resume(context, ref, held);
        },
        onDiscard: (held) => discard(context, ref, held),
      ),
    );
  }

  /// Puts [held] back in the cart (holding the current cart first, if it
  /// has items) and deletes the held copy. Products that are gone or sold
  /// out are dropped and quantities are capped at the stock left.
  static Future<void> resume(BuildContext context, WidgetRef ref, HeldSaleModel held) async {
    if (!AccessGuard.canWrite(context, ref)) return;
    final cart = ref.read(cartControllerProvider);
    if (!cart.isEmpty) {
      final ok = await ConfirmDialog.show(
        context,
        title: AppStrings.replaceCartTitle,
        message: AppStrings.replaceCartMessage,
        confirmLabel: AppStrings.hold,
        destructive: false,
      );
      if (!ok) return;
    }
    try {
      if (!cart.isEmpty) await _holdCurrent(ref, '');
      final products = await _load(ref.read(productsStreamProvider.future));
      // A customer deleted meanwhile would make the sale's batch fail, so
      // only one that still exists is put back.
      final customers = held.hasCustomer ? await _load(ref.read(customersStreamProvider.future)) : <CustomerModel>[];
      final employees = held.employeeId.isEmpty
          ? <EmployeeModel>[]
          : await _load(ref.read(employeesStreamProvider.future));
      final result = ref
          .read(cartControllerProvider.notifier)
          .restoreHeld(
            held,
            products: {for (final p in products) p.id: p},
            customer: customers.where((c) => c.id == held.customerId).firstOrNull,
            employee: employees.where((e) => e.id == held.employeeId && e.active).firstOrNull,
            allowDiscount: cart.discountAllowed || ref.read(isOwnerProvider),
          );
      await ref.read(heldSalesRepositoryProvider).remove(held.id);
      if (!context.mounted) return;
      final notes = [
        if (result.dropped > 0) '${result.dropped} ${AppStrings.itemsDropped}',
        if (result.reduced > 0) '${result.reduced} ${AppStrings.itemsReduced}',
      ];
      if (notes.isEmpty) {
        CustomSnackBar.success(context, AppStrings.saleResumed);
      } else {
        CustomSnackBar.error(context, '${AppStrings.saleResumed} · ${notes.join(' · ')}');
      }
    } catch (e) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  static Future<bool> discard(BuildContext context, WidgetRef ref, HeldSaleModel held) async {
    if (!AccessGuard.canWrite(context, ref)) return false;
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.discardHeldTitle,
      message: AppStrings.discardHeldMessage,
      confirmLabel: AppStrings.discard,
    );
    if (!ok) return false;
    try {
      await ref.read(heldSalesRepositoryProvider).remove(held.id);
      if (context.mounted) CustomSnackBar.success(context, AppStrings.heldSaleDiscarded);
      return true;
    } catch (e) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
      return false;
    }
  }

  /// Live lists come from the offline cache almost at once; don't hang
  /// the counter if one never arrives.
  static Future<List<T>> _load<T>(Future<List<T>> future) =>
      future.timeout(_lookupTimeout, onTimeout: () => <T>[]).catchError((Object _) => <T>[]);
}

/// Optional name for the held cart. Pops with the name ('' = none).
class _HoldSheet extends StatefulWidget {
  const _HoldSheet();

  @override
  State<_HoldSheet> createState() => _HoldSheetState();
}

class _HoldSheetState extends State<_HoldSheet> {
  final _label = TextEditingController();

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_label.text.trim());

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(AppStrings.holdHint, style: AppTextStyles.bodySecondary),
        const SizedBox(height: AppSizes.md),
        PrimaryInputField(
          label: AppStrings.holdLabel,
          hint: AppStrings.holdLabelHint,
          controller: _label,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AppSizes.lg),
        PrimaryButton(label: AppStrings.holdSale, icon: Icons.pause_circle_outline_rounded, onPressed: _submit),
      ],
    );
  }
}

class _HeldSalesList extends ConsumerWidget {
  final VoidCallback onHoldCurrent;
  final ValueChanged<HeldSaleModel> onResume;
  final Future<bool> Function(HeldSaleModel held) onDiscard;

  const _HeldSalesList({required this.onHoldCurrent, required this.onResume, required this.onDiscard});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final held = ref.watch(heldSalesStreamProvider).value ?? const <HeldSaleModel>[];
    final cartHasItems = ref.watch(cartControllerProvider.select((c) => !c.isEmpty));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cartHasItems) ...[
          OutlinedButton.icon(
            onPressed: onHoldCurrent,
            style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
            icon: const Icon(Icons.pause_circle_outline_rounded),
            label: const Text(AppStrings.holdCurrentCart),
          ),
          const SizedBox(height: AppSizes.md),
        ],
        if (held.isEmpty)
          const EmptyState(
            icon: Icons.pause_circle_outline_rounded,
            title: AppStrings.noHeldSalesTitle,
            message: AppStrings.noHeldSalesMessage,
          ),
        for (final h in held)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSizes.sm),
            child: _HeldTile(held: h, onResume: () => onResume(h), onDiscard: () => onDiscard(h)),
          ),
      ],
    );
  }
}

class _HeldTile extends StatelessWidget {
  final HeldSaleModel held;
  final VoidCallback onResume;
  final VoidCallback onDiscard;

  const _HeldTile({required this.held, required this.onResume, required this.onDiscard});

  @override
  Widget build(BuildContext context) {
    final h = held;
    final sub = [
      '${CurrencyFormatter.qty(h.itemCount)} ${AppStrings.items}',
      '${DateFormatter.relativeDay(h.createdAt)} ${DateFormatter.time(h.createdAt)}',
      if (h.heldByName.isNotEmpty) '${AppStrings.heldBy} ${h.heldByName}',
    ].join(' · ');
    return AppCard(
      onTap: onResume,
      color: AppColors.background,
      padding: const EdgeInsets.fromLTRB(AppSizes.smd, AppSizes.smd, AppSizes.xs, AppSizes.smd),
      child: Row(
        children: [
          const IconBubble(icon: Icons.shopping_bag_outlined, size: AppSizes.iconBubbleSm),
          const SizedBox(width: AppSizes.smd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(h.title, style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(sub, style: AppTextStyles.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(CurrencyFormatter.format(h.total), style: AppTextStyles.titleBold),
              const Text(
                AppStrings.resume,
                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          IconButton(
            tooltip: AppStrings.discard,
            onPressed: onDiscard,
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
          ),
        ],
      ),
    );
  }
}
