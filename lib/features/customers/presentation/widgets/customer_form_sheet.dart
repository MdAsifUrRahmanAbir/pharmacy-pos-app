import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../common_models/customer_model.dart';

/// Add / edit customer form, shown in a bottom sheet. [onSubmit] does the
/// saving and returns the saved customer; the sheet closes with it.
class CustomerFormSheet extends StatefulWidget {
  final CustomerModel? initial;
  final Future<CustomerModel> Function(CustomerModel draft) onSubmit;

  const CustomerFormSheet({super.key, this.initial, required this.onSubmit});

  @override
  State<CustomerFormSheet> createState() => _CustomerFormSheetState();
}

class _CustomerFormSheetState extends State<CustomerFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _phone = TextEditingController(text: widget.initial?.phone);
  late final _email = TextEditingController(text: widget.initial?.email);
  late final _address = TextEditingController(text: widget.initial?.address);
  late final _note = TextEditingController(text: widget.initial?.note);
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _address, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final base = widget.initial ?? CustomerModel(id: '', name: '', phone: '', createdAt: DateTime.now());
    final draft = base.copyWith(
      name: _name.text,
      phone: _phone.text,
      email: _email.text,
      address: _address.text,
      note: _note.text,
    );
    try {
      final saved = await widget.onSubmit(draft);
      if (mounted) Navigator.of(context).pop(saved);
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
        children: [
          PrimaryInputField(
            label: AppStrings.fullName,
            hint: AppStrings.customerNameHint,
            controller: _name,
            validator: Validators.required,
            textCapitalization: TextCapitalization.words,
            autofocus: widget.initial == null,
          ),
          const SizedBox(height: AppSizes.md),
          PrimaryInputField(
            label: AppStrings.phone,
            hint: AppStrings.phoneHint,
            controller: _phone,
            keyboardType: TextInputType.phone,
            validator: Validators.phone,
          ),
          const SizedBox(height: AppSizes.md),
          PrimaryInputField(
            label: AppStrings.emailOptional,
            hint: AppStrings.emailHint,
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            validator: Validators.optionalEmail,
          ),
          const SizedBox(height: AppSizes.md),
          PrimaryInputField(
            label: AppStrings.addressOptional,
            controller: _address,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: AppSizes.md),
          PrimaryInputField(
            label: AppStrings.noteOptional,
            controller: _note,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: AppSizes.lg),
          PrimaryButton(
            label: widget.initial == null ? AppStrings.addCustomer : AppStrings.saveChanges,
            icon: Icons.check_rounded,
            loading: _saving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
