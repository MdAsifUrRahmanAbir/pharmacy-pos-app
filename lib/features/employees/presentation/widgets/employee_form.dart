import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/catalog.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/form_section.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../common_models/employee_model.dart';
import 'document_photo_picker.dart';

/// Add / edit employee. On create a password is required; on edit it's
/// optional ("leave blank to keep"). The plain password is only passed to
/// [onSubmit], which hashes it before anything is stored.
class EmployeeForm extends StatefulWidget {
  final EmployeeModel? initial;
  final Future<void> Function(EmployeeModel employee, String? password) onSubmit;

  const EmployeeForm({super.key, this.initial, required this.onSubmit});

  @override
  State<EmployeeForm> createState() => _EmployeeFormState();
}

class _EmployeeFormState extends State<EmployeeForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _phone = TextEditingController(text: widget.initial?.phone);
  late final _email = TextEditingController(text: widget.initial?.email);
  late final _nid = TextEditingController(text: widget.initial?.nidNumber);
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late String _role = widget.initial?.role ?? Catalog.employeeRoles.last;
  // A shop has exactly one owner — the account that created it.
  late final bool _isOwnerProfile = widget.initial?.isOwner ?? false;
  late final List<String> _roles = _isOwnerProfile
      ? const [Catalog.ownerRole]
      : [for (final r in Catalog.employeeRoles) if (r != Catalog.ownerRole) r];
  late String _docImage = widget.initial?.docImageBase64 ?? '';
  late bool _active = widget.initial?.active ?? true;
  bool _obscure = true;
  bool _saving = false;

  bool get _isEdit => widget.initial != null;

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _nid, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final employee = EmployeeModel(
      id: widget.initial?.id ?? '',
      name: _name.text,
      phone: _phone.text,
      email: _email.text,
      role: _roles.contains(_role) ? _role : _roles.last,
      nidNumber: _nid.text,
      docImageBase64: _docImage,
      active: _isOwnerProfile || _active,
      createdAt: widget.initial?.createdAt ?? DateTime.now(),
    );
    try {
      await widget.onSubmit(employee, _password.text.isEmpty ? null : _password.text);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibility = IconButton(
      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: AppColors.textSecondary),
      onPressed: () => setState(() => _obscure = !_obscure),
    );

    return Form(
      key: _formKey,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.xs, AppSizes.mdl, AppSizes.lg),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                FadeSlideIn(
                  child: FormSection(
                    title: AppStrings.profile,
                    icon: Icons.person_outline_rounded,
                    children: [
                      PrimaryInputField(
                        label: AppStrings.fullName,
                        controller: _name,
                        validator: Validators.required,
                        textCapitalization: TextCapitalization.words,
                      ),
                      PrimaryInputField(
                        label: AppStrings.phone,
                        hint: AppStrings.phoneHint,
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        validator: Validators.phone,
                      ),
                      DropdownField<String>(
                        label: AppStrings.role,
                        value: _roles.contains(_role) ? _role : _roles.last,
                        items: _roles,
                        itemLabel: (r) => r,
                        onChanged: (r) => setState(() => _role = r ?? _role),
                      ),
                      if (!_isOwnerProfile)
                        LabeledSwitch(
                          title: AppStrings.active,
                          subtitle: AppStrings.activeHint,
                          value: _active,
                          onChanged: (v) => setState(() => _active = v),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.smd),
                FadeSlideIn(
                  index: 1,
                  child: FormSection(
                    title: AppStrings.loginCredentials,
                    icon: Icons.lock_outline_rounded,
                    children: [
                      PrimaryInputField(
                        label: AppStrings.email,
                        hint: AppStrings.emailHint,
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        validator: Validators.email,
                      ),
                      PrimaryInputField(
                        label: _isEdit ? AppStrings.newPasswordOptional : AppStrings.password,
                        hint: _isEdit ? AppStrings.keepPasswordHint : AppStrings.passwordHint,
                        controller: _password,
                        obscureText: _obscure,
                        suffixIcon: visibility,
                        validator: _isEdit ? Validators.optionalPassword : Validators.password,
                        onChanged: (_) => setState(() {}),
                      ),
                      if (!_isEdit || _password.text.isNotEmpty)
                        PrimaryInputField(
                          label: AppStrings.confirmPassword,
                          controller: _confirm,
                          obscureText: _obscure,
                          validator: (v) => v != _password.text ? AppStrings.errPasswordMismatch : null,
                        ),
                      const Row(
                        children: [
                          Icon(Icons.shield_outlined, size: AppSizes.iconSm, color: AppColors.success),
                          SizedBox(width: AppSizes.xs),
                          Expanded(child: Text(AppStrings.passwordSecurityNote, style: AppTextStyles.caption)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.smd),
                FadeSlideIn(
                  index: 2,
                  child: FormSection(
                    title: AppStrings.identityOptional,
                    icon: Icons.badge_outlined,
                    children: [
                      PrimaryInputField(
                        label: AppStrings.nidNumber,
                        hint: AppStrings.nidHint,
                        controller: _nid,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                      ),
                      DocumentPhotoPicker(
                        base64Image: _docImage,
                        onChanged: (v) => setState(() => _docImage = v),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.sm, AppSizes.mdl, AppSizes.md),
            child: PrimaryButton(
              label: _isEdit ? AppStrings.saveChanges : AppStrings.addEmployee,
              icon: Icons.check_rounded,
              loading: _saving,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}
