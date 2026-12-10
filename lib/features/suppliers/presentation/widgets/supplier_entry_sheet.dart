import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../common_models/payment_method_model.dart';
import '../../../common_models/supplier_model.dart';
import '../../../common_models/supplier_transaction_model.dart';

/// Record a purchase / bill, a payment or an advance for one supplier.
/// [onSubmit] gets the amount (bill total, or money paid), what was paid
/// now (purchases only — equals amount otherwise), the method and a note.
class SupplierEntrySheet extends StatefulWidget {
  final SupplierModel supplier;
  final SupplierTxnType type;

  /// The shop's active payment methods (never empty).
  final List<PaymentMethodModel> methods;
  final Future<void> Function(double amount, double paid, PaymentMethodModel method, String note) onSubmit;

  const SupplierEntrySheet({
    super.key,
    required this.supplier,
    required this.type,
    required this.methods,
    required this.onSubmit,
  });

  @override
  State<SupplierEntrySheet> createState() => _SupplierEntrySheetState();
}

class _SupplierEntrySheetState extends State<SupplierEntrySheet> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    text: widget.type == SupplierTxnType.payment && widget.supplier.hasDue
        ? CurrencyFormatter.qty(widget.supplier.due)
        : '',
  );
  final _paid = TextEditingController();
  final _note = TextEditingController();
  late PaymentMethodModel _method = widget.methods.first;
  bool _saving = false;

  bool get _isPurchase => widget.type == SupplierTxnType.purchase;
  double get _amountValue => Validators.toDouble(_amount.text);
  double get _paidValue => _isPurchase ? Validators.toDouble(_paid.text) : _amountValue;

  @override
  void dispose() {
    for (final c in [_amount, _paid, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validatePaid(String? v) {
    if ((v ?? '').trim().isEmpty) return null;
    final base = Validators.nonNegativeNumber(v);
    if (base != null) return base;
    if (Validators.toDouble(v ?? '') > _amountValue + 0.001) return AppStrings.errPaidMoreThanBill;
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.onSubmit(_amountValue, _paidValue, _method, _note.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  /// What happens to the balance — "৳600 added to due", "৳200 kept as advance".
  String? _effect() {
    final s = widget.supplier;
    final amount = _amountValue;
    if (amount <= 0) return null;
    if (_isPurchase) {
      final unpaid = amount - _paidValue.clamp(0, amount);
      if (unpaid <= 0.0001) return null;
      final fromAdvance = unpaid < s.advance ? unpaid : s.advance;
      final toDue = unpaid - fromAdvance;
      return [
        if (fromAdvance > 0) '${CurrencyFormatter.format(fromAdvance)} ${AppStrings.takenFromAdvance}',
        if (toDue > 0) '${CurrencyFormatter.format(toDue)} ${AppStrings.addedToDue}',
      ].join(' · ');
    }
    final extra = amount - s.due;
    if (extra <= 0.0001) return null;
    return '${CurrencyFormatter.format(extra)} ${AppStrings.extraBecomesAdvance}';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.supplier;
    final effect = _effect();
    final showMethods = !_isPurchase || _paidValue > 0;
    final status = s.hasDue
        ? '${AppStrings.youOwe}: ${CurrencyFormatter.format(s.due)}'
        : s.hasAdvance
            ? '${AppStrings.advanceWithSupplier}: ${CurrencyFormatter.format(s.advance)}'
            : AppStrings.nothingOwed;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${s.name} · $status', style: AppTextStyles.bodySecondary),
          const SizedBox(height: AppSizes.md),
          PrimaryInputField(
            label: _isPurchase ? AppStrings.billTotal : AppStrings.amount,
            hint: '0',
            controller: _amount,
            autofocus: true,
            prefixText: '${CurrencyFormatter.symbol} ',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: PrimaryInputField.decimalFormatters,
            validator: Validators.positiveNumber,
            onChanged: (_) => setState(() {}),
          ),
          if (_isPurchase) ...[
            const SizedBox(height: AppSizes.md),
            PrimaryInputField(
              label: AppStrings.paidNow,
              hint: '0',
              controller: _paid,
              prefixText: '${CurrencyFormatter.symbol} ',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: PrimaryInputField.decimalFormatters,
              validator: _validatePaid,
              onChanged: (_) => setState(() {}),
            ),
          ],
          if (effect != null) ...[
            const SizedBox(height: AppSizes.xs),
            Text(effect, style: AppTextStyles.label.copyWith(color: AppColors.warning)),
          ],
          if (showMethods) ...[
            const SizedBox(height: AppSizes.md),
            const Text(AppStrings.paidWith, style: AppTextStyles.label),
            const SizedBox(height: AppSizes.sm),
            Wrap(
              spacing: AppSizes.sm,
              runSpacing: AppSizes.sm,
              children: [
                for (final m in widget.methods)
                  PillChip(
                    label: m.name,
                    icon: m.type.icon,
                    compact: true,
                    selected: m.id == _method.id,
                    onTap: () => setState(() => _method = m),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSizes.md),
          PrimaryInputField(
            label: AppStrings.noteOptional,
            controller: _note,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: AppSizes.lg),
          PrimaryButton(
            label: switch (widget.type) {
              SupplierTxnType.purchase => AppStrings.addPurchase,
              SupplierTxnType.payment => AppStrings.paySupplier,
              SupplierTxnType.advance => AppStrings.giveAdvance,
            },
            icon: widget.type.icon,
            loading: _saving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
