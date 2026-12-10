import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/utils/phone_utils.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/form_section.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../routes/route_names.dart';
import '../../../common_models/subscription_models.dart';
import '../../../legal/presentation/widgets/policy_links_text.dart';
import '../../data/repositories/account_repository.dart';

/// Create account: name, email, WhatsApp number, password, address and
/// country, saved to Firestore (shop + owner account, password hashed).
/// The new shop has no plan yet, so the router opens Subscription next.
class RegisterMobileView extends ConsumerStatefulWidget {
  const RegisterMobileView({super.key});

  @override
  ConsumerState<RegisterMobileView> createState() => _RegisterMobileViewState();
}

class _RegisterMobileViewState extends ConsumerState<RegisterMobileView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _whatsApp = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _address = TextEditingController();
  final _dialCode = TextEditingController(text: PhoneUtils.bangladeshDialCode);
  final _countryCode = TextEditingController();

  bool _bangladesh = true;
  bool _agreed = false;
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _whatsApp, _password, _confirm, _address, _dialCode, _countryCode]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _dial => _bangladesh ? PhoneUtils.bangladeshDialCode : _dialCode.text;

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    if (!_agreed) {
      CustomSnackBar.error(context, AppStrings.errAgreeTerms);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await ref.read(authSessionControllerProvider.notifier).register(
            ShopRegistration(
              ownerName: _name.text,
              email: _email.text,
              whatsAppE164: PhoneUtils.toE164(_dial, _whatsApp.text),
              password: _password.text,
              address: _address.text,
              country: _bangladesh ? PlanCurrency.bangladesh : _countryCode.text.trim().toUpperCase(),
            ),
          );
      // The session loads the new shop and the router opens Subscription.
    } catch (e) {
      if (mounted) {
        CustomSnackBar.error(context, getErrorMessage(e));
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibility = IconButton(
      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: AppColors.textSecondary),
      onPressed: () => setState(() => _obscure = !_obscure),
    );

    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(title: AppStrings.registerTitle, onBack: () => context.go(RouteNames.welcome)),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.xs, AppSizes.mdl, AppSizes.xl),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  FadeSlideIn(
                    child: FormSection(
                      title: AppStrings.createAccountSubtitle,
                      icon: Icons.person_outline_rounded,
                      children: [
                        PrimaryInputField(
                          label: AppStrings.yourName,
                          controller: _name,
                          validator: Validators.required,
                          textCapitalization: TextCapitalization.words,
                          prefixIcon: const Icon(Icons.badge_outlined),
                        ),
                        PrimaryInputField(
                          label: AppStrings.email,
                          hint: AppStrings.emailHint,
                          controller: _email,
                          validator: Validators.email,
                          keyboardType: TextInputType.emailAddress,
                          prefixIcon: const Icon(Icons.mail_outline_rounded),
                        ),
                        PrimaryInputField(
                          label: AppStrings.password,
                          hint: AppStrings.passwordHint,
                          controller: _password,
                          validator: Validators.password,
                          obscureText: _obscure,
                          suffixIcon: visibility,
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                        ),
                        PrimaryInputField(
                          label: AppStrings.confirmPassword,
                          controller: _confirm,
                          obscureText: _obscure,
                          validator: (v) => v != _password.text ? AppStrings.errPasswordMismatch : null,
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSizes.smd),
                  FadeSlideIn(
                    index: 1,
                    child: FormSection(
                      title: AppStrings.country,
                      icon: Icons.public_rounded,
                      children: [
                        Wrap(
                          spacing: AppSizes.sm,
                          runSpacing: AppSizes.sm,
                          children: [
                            PillChip(
                              label: AppStrings.countryBangladesh,
                              emoji: '🇧🇩',
                              compact: true,
                              selected: _bangladesh,
                              onTap: () => setState(() => _bangladesh = true),
                            ),
                            PillChip(
                              label: AppStrings.countryOther,
                              icon: Icons.public_rounded,
                              compact: true,
                              selected: !_bangladesh,
                              onTap: () => setState(() {
                                _bangladesh = false;
                                if (_dialCode.text == PhoneUtils.bangladeshDialCode) _dialCode.clear();
                              }),
                            ),
                          ],
                        ),
                        if (!_bangladesh)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: PrimaryInputField(
                                  label: AppStrings.countryIsoCode,
                                  hint: AppStrings.countryIsoHint,
                                  controller: _countryCode,
                                  textCapitalization: TextCapitalization.characters,
                                  validator: (v) => RegExp(r'^[A-Za-z]{2}$').hasMatch((v ?? '').trim())
                                      ? null
                                      : AppStrings.errCountryCode,
                                ),
                              ),
                              const SizedBox(width: AppSizes.smd),
                              SizedBox(
                                width: 110,
                                child: PrimaryInputField(
                                  label: AppStrings.dialCode,
                                  hint: '+91',
                                  controller: _dialCode,
                                  keyboardType: TextInputType.phone,
                                  validator: (v) => RegExp(r'^\+?[1-9]\d{0,3}$').hasMatch((v ?? '').trim())
                                      ? null
                                      : AppStrings.errDialCode,
                                ),
                              ),
                            ],
                          ),
                        PrimaryInputField(
                          label: AppStrings.whatsAppNumber,
                          hint: AppStrings.phoneHint,
                          controller: _whatsApp,
                          keyboardType: TextInputType.phone,
                          prefixText: _bangladesh ? '${PhoneUtils.bangladeshDialCode} ' : null,
                          prefixIcon: const Icon(Icons.chat_outlined),
                          validator: (v) {
                            if (Validators.phone(v) != null) return AppStrings.errWhatsApp;
                            return PhoneUtils.isValidE164(PhoneUtils.toE164(_dial, v!)) ? null : AppStrings.errWhatsApp;
                          },
                        ),
                        PrimaryInputField(
                          label: AppStrings.address,
                          controller: _address,
                          validator: Validators.required,
                          maxLines: 2,
                          textCapitalization: TextCapitalization.sentences,
                          prefixIcon: const Icon(Icons.location_on_outlined),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSizes.smd),
                  FadeSlideIn(
                    index: 2,
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(horizontal: AppSizes.sm, vertical: AppSizes.xs),
                      onTap: () => setState(() => _agreed = !_agreed),
                      child: Row(
                        children: [
                          Checkbox(
                            value: _agreed,
                            activeColor: AppColors.primary,
                            onChanged: (v) => setState(() => _agreed = v ?? false),
                          ),
                          const Expanded(child: PolicyLinksText(prefix: AppStrings.agreePrefix)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSizes.lg),
                  FadeSlideIn(
                    index: 3,
                    child: PrimaryButton(
                      label: AppStrings.createAccount,
                      icon: Icons.check_rounded,
                      loading: _loading,
                      onPressed: _submit,
                    ),
                  ),
                  const SizedBox(height: AppSizes.sm),
                  FadeSlideIn(
                    index: 4,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(AppStrings.haveAccount, style: AppTextStyles.caption),
                        TextButton(onPressed: () => context.go(RouteNames.login), child: const Text(AppStrings.signIn)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
