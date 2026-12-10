import 'package:flutter/material.dart';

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

/// Collect all or part of an invoice's due amount.
class ReceivePaymentSheet extends StatefulWidget {
  final double due;

  /// The shop's active payment methods (never empty).
  final List<PaymentMethodModel> methods;
  final Future<void> Function(double amount, PaymentMethodModel method) onSubmit;

  const ReceivePaymentSheet({super.key, required this.due, required this.methods, required this.onSubmit});

  @override
  State<ReceivePaymentSheet> createState() => _ReceivePaymentSheetState();
}

class _ReceivePaymentSheetState extends State<ReceivePaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController(text: CurrencyFormatter.qty(widget.due));
  late PaymentMethodModel _method = widget.methods.first;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  String? _validate(String? v) {
    final base = Validators.positiveNumber(v);
    if (base != null) return base;
    if (Validators.toDouble(v ?? '') > widget.due + 0.001) return AppStrings.errMoreThanDue;
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.onSubmit(Validators.toDouble(_amount.text), _method);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${AppStrings.dueAmount}: ${CurrencyFormatter.format(widget.due)}', style: AppTextStyles.bodySecondary),
          const SizedBox(height: AppSizes.md),
          PrimaryInputField(
            label: AppStrings.amount,
            controller: _amount,
            autofocus: true,
            prefixText: '${CurrencyFormatter.symbol} ',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: PrimaryInputField.decimalFormatters,
            validator: _validate,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: AppSizes.md),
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
          const SizedBox(height: AppSizes.lg),
          PrimaryButton(
            label: AppStrings.receivePayment,
            icon: Icons.payments_outlined,
            loading: _saving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
