import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../common_models/payment_method_model.dart';
import '../../../common_models/supplier_model.dart';
import '../../../common_models/supplier_transaction_model.dart';
import '../../../payment_methods/data/repositories/payment_methods_repository.dart';
import '../../data/repositories/suppliers_repository.dart';
import 'supplier_picker_sheet.dart';
import 'supplier_tile.dart';

/// State of the optional "bought from" section in the product form and
/// the restock sheet. Owned (and disposed) by that screen.
class SupplierPurchaseController extends ChangeNotifier {
  SupplierModel? _supplier;
  PaymentMethodModel? _method;

  /// The shop's active methods, kept current by [SupplierPurchaseFields];
  /// the first one is used until another is picked.
  List<PaymentMethodModel> availableMethods = const [];
  final TextEditingController total = TextEditingController();
  final TextEditingController paid = TextEditingController();

  SupplierPurchaseController({SupplierModel? supplier}) : _supplier = supplier;

  SupplierModel? get supplier => _supplier;

  set supplier(SupplierModel? value) {
    _supplier = value;
    notifyListeners();
  }

  PaymentMethodModel? get method => _method ?? (availableMethods.isEmpty ? null : availableMethods.first);

  void selectMethod(PaymentMethodModel m) {
    _method = m;
    notifyListeners();
  }

  /// The bill: what was typed, else [suggestedTotal] (qty × cost price).
  double billTotal(double suggestedTotal) {
    final typed = Validators.toDouble(total.text);
    return typed > 0 ? typed : suggestedTotal;
  }

  double get paidNow => Validators.toDouble(paid.text);

  /// The purchase to record, or null when no supplier was chosen.
  SupplierPurchase? result({required double suggestedTotal, String note = ''}) {
    final s = _supplier;
    if (s == null) return null;
    final amount = billTotal(suggestedTotal);
    return SupplierPurchase(
      supplier: s,
      amount: amount,
      paid: paidNow.clamp(0, amount).toDouble(),
      method: method,
      note: note,
    );
  }

  @override
  void dispose() {
    total.dispose();
    paid.dispose();
    super.dispose();
  }
}

/// Optional supplier for a product / restock: pick who it came from and,
/// when [showPurchase], the bill and how much was paid now. The bill
/// defaults to [suggestedTotal]. Unpaid money becomes the supplier's due.
class SupplierPurchaseFields extends ConsumerWidget {
  final SupplierPurchaseController controller;
  final double suggestedTotal;
  final bool showPurchase;
  final String? hint;

  const SupplierPurchaseFields({
    super.key,
    required this.controller,
    this.suggestedTotal = 0,
    this.showPurchase = true,
    this.hint,
  });

  Future<void> _pick(BuildContext context) async {
    final picked = await SupplierPickerSheet.show(context, selectedId: controller.supplier?.id);
    if (picked != null) controller.supplier = picked;
  }

  String? _validatePaid(String? v) {
    if ((v ?? '').trim().isEmpty) return null;
    final base = Validators.nonNegativeNumber(v);
    if (base != null) return base;
    if (Validators.toDouble(v ?? '') > controller.billTotal(suggestedTotal) + 0.001) {
      return AppStrings.errPaidMoreThanBill;
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final methods = ref.watch(activePaymentMethodsProvider);
    controller.availableMethods = methods;
    final suppliers = ref.watch(suppliersStreamProvider).value ?? const <SupplierModel>[];
    return ListenableBuilder(
      listenable: Listenable.merge([controller, controller.total, controller.paid]),
      builder: (context, _) {
        final s = controller.supplier;
        // A product stores only the supplier's id and name: show the live
        // balance when the supplier is still there.
        final live = s == null ? null : suppliers.where((x) => x.id == s.id).firstOrNull;
        final method = controller.method;
        final bill = controller.billTotal(suggestedTotal);
        final paid = controller.paidNow.clamp(0, bill < 0 ? 0 : bill).toDouble();
        final unpaid = bill - paid;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(AppStrings.supplierOptional, style: AppTextStyles.label),
            const SizedBox(height: AppSizes.sm),
            GestureDetector(
              onTap: () => _pick(context),
              child: InputDecorator(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.local_shipping_outlined),
                  suffixIcon: s == null
                      ? const Icon(Icons.chevron_right_rounded)
                      : IconButton(
                          tooltip: AppStrings.clear,
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => controller.supplier = null,
                        ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s?.name ?? AppStrings.tapToSelectSupplier,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.body.copyWith(color: s == null ? AppColors.textHint : null),
                      ),
                    ),
                    if (live != null) SupplierBalancePill(supplier: live),
                  ],
                ),
              ),
            ),
            if (s == null && hint != null) ...[
              const SizedBox(height: AppSizes.xs),
              Text(hint!, style: AppTextStyles.caption),
            ],
            if (s != null && showPurchase) ...[
              const SizedBox(height: AppSizes.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: PrimaryInputField(
                      label: AppStrings.billTotal,
                      hint: suggestedTotal > 0 ? CurrencyFormatter.qty(suggestedTotal) : '0',
                      controller: controller.total,
                      prefixText: '${CurrencyFormatter.symbol} ',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: PrimaryInputField.decimalFormatters,
                      validator: (v) => (v ?? '').trim().isEmpty ? null : Validators.nonNegativeNumber(v),
                    ),
                  ),
                  const SizedBox(width: AppSizes.smd),
                  Expanded(
                    child: PrimaryInputField(
                      label: AppStrings.paidNow,
                      hint: '0',
                      controller: controller.paid,
                      prefixText: '${CurrencyFormatter.symbol} ',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: PrimaryInputField.decimalFormatters,
                      validator: _validatePaid,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.xs),
              const Text(AppStrings.supplierPurchaseHint, style: AppTextStyles.caption),
              if (paid > 0 && method != null) ...[
                const SizedBox(height: AppSizes.sm),
                Wrap(
                  spacing: AppSizes.sm,
                  runSpacing: AppSizes.sm,
                  children: [
                    for (final m in methods)
                      PillChip(
                        label: m.name,
                        icon: m.type.icon,
                        compact: true,
                        selected: m.id == method.id,
                        onTap: () => controller.selectMethod(m),
                      ),
                  ],
                ),
              ],
              if (bill > 0) ...[
                const SizedBox(height: AppSizes.sm),
                Text(
                  [
                    '${AppStrings.bill} ${CurrencyFormatter.format(bill)}',
                    '${AppStrings.paid} ${CurrencyFormatter.format(paid)}',
                    if (unpaid > 0.0001) '${CurrencyFormatter.format(unpaid)} ${AppStrings.addedToDue}',
                  ].join(' · '),
                  style: AppTextStyles.label.copyWith(
                    color: unpaid > 0.0001 ? AppColors.warning : AppColors.success,
                  ),
                ),
              ],
            ],
          ],
        );
      },
    );
  }
}
