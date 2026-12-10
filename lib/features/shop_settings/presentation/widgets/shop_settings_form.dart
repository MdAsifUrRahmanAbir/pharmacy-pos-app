import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/catalog.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/form_section.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../common_models/shop_settings_model.dart';
import 'shop_logo_picker.dart';

/// Shop profile, invoice layout and sales rules (discount, VAT). Used on
/// the dashboard greeting and on every invoice. Owner only.
class ShopSettingsForm extends StatefulWidget {
  final ShopSettingsModel initial;
  final Future<void> Function(ShopSettingsModel settings) onSubmit;

  const ShopSettingsForm({super.key, required this.initial, required this.onSubmit});

  @override
  State<ShopSettingsForm> createState() => _ShopSettingsFormState();
}

class _ShopSettingsFormState extends State<ShopSettingsForm> {
  final _formKey = GlobalKey<FormState>();
  late final _shopName = TextEditingController(text: widget.initial.shopName);
  late final _owner = TextEditingController(text: widget.initial.ownerName);
  late final _phone = TextEditingController(text: widget.initial.phone);
  late final _email = TextEditingController(text: widget.initial.email);
  late final _address = TextEditingController(text: widget.initial.address);
  late final _currency = TextEditingController(text: widget.initial.currencySymbol);
  late final _footer = TextEditingController(text: widget.initial.invoiceFooter);
  late final _vatRate = TextEditingController(text: CurrencyFormatter.qty(widget.initial.vatRate));
  late final _vatRegNo = TextEditingController(text: widget.initial.vatRegNo);
  late final _drugLicense = TextEditingController(text: widget.initial.drugLicenseNo);
  late final _pharmacist = TextEditingController(text: widget.initial.pharmacistName);
  late final _policy = TextEditingController(text: widget.initial.invoicePolicy);
  late String _type = widget.initial.businessType;
  late String _logo = widget.initial.logoBase64;
  late InvoiceFormat _format = widget.initial.invoiceFormat;
  late int _thermalWidth = widget.initial.thermalWidthMm;
  late bool _allowDiscount = widget.initial.allowDiscount;
  late bool _vatEnabled = widget.initial.vatEnabled;
  late bool _showLogo = widget.initial.invoiceShowLogo;
  late bool _showAddress = widget.initial.invoiceShowAddress;
  late bool _showPhone = widget.initial.invoiceShowPhone;
  late bool _showEmail = widget.initial.invoiceShowEmail;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_shopName, _owner, _phone, _email, _address, _currency, _footer, _vatRate, _vatRegNo, _policy, _drugLicense, _pharmacist]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await widget.onSubmit(ShopSettingsModel(
        shopName: _shopName.text,
        ownerName: _owner.text,
        phone: _phone.text,
        email: _email.text,
        address: _address.text,
        businessType: _type,
        currencySymbol: _currency.text.trim().isEmpty ? '৳' : _currency.text,
        invoiceFooter: _footer.text,
        logoBase64: _logo,
        invoiceFormat: _format,
        thermalWidthMm: _thermalWidth,
        invoiceShowLogo: _showLogo,
        invoiceShowAddress: _showAddress,
        invoiceShowPhone: _showPhone,
        invoiceShowEmail: _showEmail,
        invoicePolicy: _policy.text,
        allowDiscount: _allowDiscount,
        vatEnabled: _vatEnabled,
        vatRate: Validators.toDouble(_vatRate.text),
        vatRegNo: _vatRegNo.text,
        drugLicenseNo: _drugLicense.text,
        pharmacistName: _pharmacist.text,
      ));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _validateVat(String? v) {
    if (!_vatEnabled) return null;
    final rate = Validators.toDouble(v ?? '', fallback: -1);
    if (rate <= 0) return AppStrings.errPositive;
    if (rate > 100) return AppStrings.errVatRate;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final types = [for (final b in Catalog.businessTypes) b.$2];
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
                    title: AppStrings.shopProfile,
                    icon: Icons.local_pharmacy_outlined,
                    children: [
                      ShopLogoPicker(base64Image: _logo, onChanged: (v) => setState(() => _logo = v)),
                      PrimaryInputField(
                        label: AppStrings.shopName,
                        hint: AppStrings.shopNameHint,
                        controller: _shopName,
                        validator: Validators.required,
                        textCapitalization: TextCapitalization.words,
                      ),
                      PrimaryInputField(
                        label: AppStrings.ownerName,
                        controller: _owner,
                        textCapitalization: TextCapitalization.words,
                      ),
                      DropdownField<String>(
                        label: AppStrings.businessType,
                        value: types.contains(_type) ? _type : types.first,
                        items: types,
                        itemLabel: (t) => '${Catalog.emojiForBusiness(t)}  $t',
                        onChanged: (t) => setState(() => _type = t ?? _type),
                      ),
                      PrimaryInputField(
                        label: AppStrings.phone,
                        hint: AppStrings.phoneHint,
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        validator: Validators.optionalPhone,
                      ),
                      PrimaryInputField(
                        label: AppStrings.emailOptional,
                        hint: AppStrings.emailHint,
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        validator: Validators.optionalEmail,
                      ),
                      PrimaryInputField(
                        label: AppStrings.address,
                        controller: _address,
                        maxLines: 2,
                        textCapitalization: TextCapitalization.sentences,
                      ),
                      PrimaryInputField(
                        label: AppStrings.drugLicense,
                        hint: AppStrings.drugLicenseHint,
                        controller: _drugLicense,
                        textCapitalization: TextCapitalization.characters,
                      ),
                      PrimaryInputField(
                        label: AppStrings.pharmacistName,
                        hint: AppStrings.pharmacistNameHint,
                        controller: _pharmacist,
                        textCapitalization: TextCapitalization.words,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.smd),
                FadeSlideIn(
                  index: 1,
                  child: FormSection(
                    title: AppStrings.invoiceSettings,
                    icon: Icons.receipt_long_outlined,
                    children: [
                      _ChoiceRow<InvoiceFormat>(
                        label: AppStrings.printFormat,
                        options: const [
                          (InvoiceFormat.thermal, AppStrings.thermalPrinter, Icons.receipt_outlined),
                          (InvoiceFormat.a4, AppStrings.a4Printer, Icons.description_outlined),
                        ],
                        selected: _format,
                        onSelected: (f) => setState(() => _format = f),
                      ),
                      if (_format == InvoiceFormat.thermal)
                        _ChoiceRow<int>(
                          label: AppStrings.paperWidth,
                          options: const [
                            (58, '58 mm', Icons.straighten_rounded),
                            (80, '80 mm', Icons.straighten_rounded),
                          ],
                          selected: _thermalWidth,
                          onSelected: (w) => setState(() => _thermalWidth = w),
                        ),
                      const Text(AppStrings.invoiceFormatHint, style: AppTextStyles.caption),
                      PrimaryInputField(
                        label: AppStrings.currencySymbol,
                        hint: '৳',
                        controller: _currency,
                      ),
                      PrimaryInputField(
                        label: AppStrings.invoiceFooter,
                        controller: _footer,
                        maxLines: 2,
                        textCapitalization: TextCapitalization.sentences,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.smd),
                FadeSlideIn(
                  index: 2,
                  child: FormSection(
                    title: AppStrings.invoiceContent,
                    icon: Icons.tune_rounded,
                    children: [
                      const Text(AppStrings.invoiceContentHint, style: AppTextStyles.caption),
                      LabeledSwitch(
                        title: AppStrings.showLogoOnInvoice,
                        subtitle: _logo.isEmpty ? AppStrings.noLogoYet : null,
                        value: _showLogo,
                        onChanged: (v) => setState(() => _showLogo = v),
                      ),
                      LabeledSwitch(
                        title: AppStrings.showAddressOnInvoice,
                        subtitle: _address.text.trim().isEmpty ? AppStrings.noAddressYet : null,
                        value: _showAddress,
                        onChanged: (v) => setState(() => _showAddress = v),
                      ),
                      LabeledSwitch(
                        title: AppStrings.showPhoneOnInvoice,
                        value: _showPhone,
                        onChanged: (v) => setState(() => _showPhone = v),
                      ),
                      LabeledSwitch(
                        title: AppStrings.showEmailOnInvoice,
                        value: _showEmail,
                        onChanged: (v) => setState(() => _showEmail = v),
                      ),
                      PrimaryInputField(
                        label: AppStrings.invoicePolicyLabel,
                        hint: AppStrings.invoicePolicyHint,
                        controller: _policy,
                        maxLines: 5,
                        inputFormatters: [LengthLimitingTextInputFormatter(ShopSettingsModel.maxPolicyLength)],
                        textCapitalization: TextCapitalization.sentences,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.smd),
                FadeSlideIn(
                  index: 3,
                  child: FormSection(
                    title: AppStrings.salesRules,
                    icon: Icons.rule_rounded,
                    children: [
                      LabeledSwitch(
                        title: AppStrings.allowDiscount,
                        subtitle: AppStrings.allowDiscountHint,
                        value: _allowDiscount,
                        onChanged: (v) => setState(() => _allowDiscount = v),
                      ),
                      LabeledSwitch(
                        title: AppStrings.chargeVat,
                        subtitle: AppStrings.chargeVatHint,
                        value: _vatEnabled,
                        onChanged: (v) => setState(() => _vatEnabled = v),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                        child: !_vatEnabled
                            ? const SizedBox(width: double.infinity)
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: PrimaryInputField(
                                      label: AppStrings.vatRate,
                                      hint: '5',
                                      controller: _vatRate,
                                      suffixIcon: const Padding(
                                        padding: EdgeInsets.all(AppSizes.md),
                                        child: Text('%'),
                                      ),
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      inputFormatters: PrimaryInputField.decimalFormatters,
                                      validator: _validateVat,
                                    ),
                                  ),
                                  const SizedBox(width: AppSizes.smd),
                                  Expanded(
                                    child: PrimaryInputField(
                                      label: AppStrings.vatRegNoOptional,
                                      controller: _vatRegNo,
                                    ),
                                  ),
                                ],
                              ),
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
              label: AppStrings.saveChanges,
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

/// Label plus a row of pill choices.
class _ChoiceRow<T> extends StatelessWidget {
  final String label;
  final List<(T, String, IconData)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  const _ChoiceRow({required this.label, required this.options, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label),
        const SizedBox(height: AppSizes.sm),
        Wrap(
          spacing: AppSizes.sm,
          runSpacing: AppSizes.sm,
          children: [
            for (final (value, text, icon) in options)
              PillChip(
                label: text,
                icon: icon,
                compact: true,
                selected: value == selected,
                onTap: () => onSelected(value),
              ),
          ],
        ),
      ],
    );
  }
}
