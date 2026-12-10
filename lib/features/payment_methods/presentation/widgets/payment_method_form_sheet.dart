import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/payment_method.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/form_section.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../common_models/payment_method_model.dart';

/// Add / edit a payment method. Pops `true` when saved.
class PaymentMethodFormSheet extends StatefulWidget {
  final PaymentMethodModel? initial;

  /// Every method of the shop (for the duplicate-name and "keep one on"
  /// checks).
  final List<PaymentMethodModel> all;
  final Future<void> Function(PaymentMethodModel method) onSubmit;

  const PaymentMethodFormSheet({super.key, this.initial, required this.all, required this.onSubmit});

  @override
  State<PaymentMethodFormSheet> createState() => _PaymentMethodFormSheetState();
}

class _PaymentMethodFormSheetState extends State<PaymentMethodFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _details = TextEditingController(text: widget.initial?.details);
  late PaymentMethod _type = widget.initial?.type ?? PaymentMethod.mobileBanking;
  late bool _active = widget.initial?.active ?? true;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _details.dispose();
    super.dispose();
  }

  String? _validateName(String? v) {
    final base = Validators.required(v);
    if (base != null) return base;
    final name = v!.trim().toLowerCase();
    final taken = widget.all.any((m) => m.id != widget.initial?.id && m.name.trim().toLowerCase() == name);
    return taken ? AppStrings.errMethodNameTaken : null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final othersOn = widget.all.any((m) => m.id != widget.initial?.id && m.active);
    if (!_active && !othersOn) {
      CustomSnackBar.error(context, AppStrings.errLastPaymentMethod);
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now();
    final maxOrder = widget.all.fold<int>(-1, (m, x) => x.sortOrder > m ? x.sortOrder : m);
    final method =
        (widget.initial ??
                PaymentMethodModel(
                  id: '',
                  name: '',
                  type: _type,
                  sortOrder: maxOrder + 1,
                  createdAt: now,
                  updatedAt: now,
                ))
            .copyWith(name: _name.text.trim(), type: _type, details: _details.text.trim(), active: _active);
    try {
      await widget.onSubmit(method);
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
          PrimaryInputField(
            label: AppStrings.methodName,
            hint: AppStrings.methodNameHint,
            controller: _name,
            autofocus: widget.initial == null,
            validator: _validateName,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: AppSizes.md),
          const Text(AppStrings.methodType, style: AppTextStyles.label),
          const SizedBox(height: AppSizes.sm),
          Wrap(
            spacing: AppSizes.sm,
            runSpacing: AppSizes.sm,
            children: [
              for (final t in PaymentMethod.selectable)
                PillChip(
                  label: t.label,
                  icon: t.icon,
                  compact: true,
                  selected: t == _type,
                  onTap: () => setState(() => _type = t),
                ),
            ],
          ),
          const SizedBox(height: AppSizes.md),
          PrimaryInputField(
            label: AppStrings.methodDetails,
            hint: AppStrings.methodDetailsHint,
            controller: _details,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: AppSizes.md),
          LabeledSwitch(
            title: AppStrings.showAtCheckout,
            value: _active,
            onChanged: (v) => setState(() => _active = v),
          ),
          const SizedBox(height: AppSizes.lg),
          PrimaryButton(
            label: widget.initial == null ? AppStrings.addPaymentMethod : AppStrings.saveChanges,
            icon: Icons.check_rounded,
            loading: _saving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
