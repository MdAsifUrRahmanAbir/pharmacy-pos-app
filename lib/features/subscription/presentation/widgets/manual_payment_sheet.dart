import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/form_section.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../common_models/app_config_model.dart';

/// Manual mode only (APK outside Google Play): bKash / Nagad numbers from
/// `app_config/public.manualPayment`, then method + sender + TrxID. Never
/// shown in the Play Store build.
class ManualPaymentSheet extends StatefulWidget {
  final String planName;
  final String amount;
  final AppConfigModel config;
  final Future<void> Function(String method, String senderNumber, String trxId) onSubmit;

  const ManualPaymentSheet({
    super.key,
    required this.planName,
    required this.amount,
    required this.config,
    required this.onSubmit,
  });

  @override
  State<ManualPaymentSheet> createState() => _ManualPaymentSheetState();
}

class _ManualPaymentSheetState extends State<ManualPaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _sender = TextEditingController();
  final _trx = TextEditingController();
  late String _method = widget.config.manualMethods.isEmpty ? '' : widget.config.manualMethods.first.id;
  bool _saving = false;

  @override
  void dispose() {
    _sender.dispose();
    _trx.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.onSubmit(_method, _sender.text, _trx.text);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final methods = widget.config.manualMethods;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            color: AppColors.primarySoft,
            padding: const EdgeInsets.all(AppSizes.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.planName, style: AppTextStyles.titleBold),
                Text('${AppStrings.amountToPay}: ${widget.amount}', style: AppTextStyles.body),
                const SizedBox(height: AppSizes.sm),
                for (final m in methods)
                  Row(
                    children: [
                      Expanded(
                        child: Text('${AppStrings.sendMoneyTo} ${m.label}: ${m.number}', style: AppTextStyles.body),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded, size: AppSizes.iconSm),
                        onPressed: () => Clipboard.setData(ClipboardData(text: m.number)),
                      ),
                    ],
                  ),
                if (widget.config.manualInstructions.isNotEmpty) ...[
                  const SizedBox(height: AppSizes.xs),
                  Text(widget.config.manualInstructions, style: AppTextStyles.caption),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSizes.md),
          if (methods.isNotEmpty)
            DropdownField<String>(
              label: AppStrings.paymentMethod,
              value: _method,
              items: [for (final m in methods) m.id],
              itemLabel: (id) => methods.firstWhere((m) => m.id == id).label,
              onChanged: (v) => setState(() => _method = v ?? _method),
            ),
          const SizedBox(height: AppSizes.smd),
          PrimaryInputField(
            label: AppStrings.senderNumber,
            hint: AppStrings.phoneHint,
            controller: _sender,
            keyboardType: TextInputType.phone,
            validator: Validators.phone,
          ),
          const SizedBox(height: AppSizes.smd),
          PrimaryInputField(
            label: AppStrings.trxId,
            controller: _trx,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            validator: Validators.required,
          ),
          const SizedBox(height: AppSizes.lg),
          PrimaryButton(
            label: AppStrings.submitPayment,
            icon: Icons.send_rounded,
            loading: _saving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
