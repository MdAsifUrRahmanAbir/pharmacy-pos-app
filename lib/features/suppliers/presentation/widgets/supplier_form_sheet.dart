import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../common_models/supplier_model.dart';

/// Add / edit supplier form, shown in a bottom sheet. [onSubmit] saves
/// (with the previous due, for a new supplier) and returns the saved
/// supplier; the sheet closes with it.
class SupplierFormSheet extends StatefulWidget {
  final SupplierModel? initial;
  final Future<SupplierModel> Function(SupplierModel draft, double openingDue) onSubmit;

  const SupplierFormSheet({super.key, this.initial, required this.onSubmit});

  @override
  State<SupplierFormSheet> createState() => _SupplierFormSheetState();
}

class _SupplierFormSheetState extends State<SupplierFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _company = TextEditingController(text: widget.initial?.company);
  late final _phone = TextEditingController(text: widget.initial?.phone);
  late final _address = TextEditingController(text: widget.initial?.address);
  late final _note = TextEditingController(text: widget.initial?.note);
  final _openingDue = TextEditingController();
  bool _saving = false;

  bool get _isNew => widget.initial == null;

  @override
  void dispose() {
    for (final c in [_name, _company, _phone, _address, _note, _openingDue]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final base = widget.initial ?? SupplierModel(id: '', name: '', createdAt: DateTime.now());
    final draft = base.copyWith(
      name: _name.text,
      company: _company.text,
      phone: _phone.text,
      address: _address.text,
      note: _note.text,
    );
    try {
      final saved = await widget.onSubmit(draft, _isNew ? Validators.toDouble(_openingDue.text) : 0);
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
            hint: AppStrings.supplierNameHint,
            controller: _name,
            validator: Validators.required,
            textCapitalization: TextCapitalization.words,
            autofocus: _isNew,
          ),
          const SizedBox(height: AppSizes.md),
          PrimaryInputField(
            label: AppStrings.companyOptional,
            controller: _company,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: AppSizes.md),
          PrimaryInputField(
            label: AppStrings.phoneOptional,
            hint: AppStrings.phoneHint,
            controller: _phone,
            keyboardType: TextInputType.phone,
            validator: Validators.optionalPhone,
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
          if (_isNew) ...[
            const SizedBox(height: AppSizes.md),
            PrimaryInputField(
              label: AppStrings.openingDueOptional,
              hint: AppStrings.openingDueHint,
              controller: _openingDue,
              prefixText: '${CurrencyFormatter.symbol} ',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: PrimaryInputField.decimalFormatters,
              validator: (v) => (v ?? '').trim().isEmpty ? null : Validators.nonNegativeNumber(v),
              textInputAction: TextInputAction.done,
            ),
          ],
          const SizedBox(height: AppSizes.lg),
          PrimaryButton(
            label: _isNew ? AppStrings.addSupplier : AppStrings.saveChanges,
            icon: Icons.check_rounded,
            loading: _saving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
