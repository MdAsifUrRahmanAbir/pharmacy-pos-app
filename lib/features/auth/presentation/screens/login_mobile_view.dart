import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../routes/route_names.dart';
import '../../../legal/presentation/widgets/policy_links_text.dart';
import '../../../splash/presentation/widgets/splash_brand.dart';
import '../../../../core/session/auth_session_controller.dart';

/// Sign-in for owners and employees: email + password checked against the
/// hash stored in Firestore (no Firebase Auth). The session then loads the
/// shop and role and the router moves on by itself.
class LoginMobileView extends ConsumerStatefulWidget {
  const LoginMobileView({super.key});

  @override
  ConsumerState<LoginMobileView> createState() => _LoginMobileViewState();
}

class _LoginMobileViewState extends ConsumerState<LoginMobileView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await ref.read(authSessionControllerProvider.notifier).signIn(_email.text, _password.text);
    } catch (e) {
      if (mounted) CustomSnackBar.error(context, getErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// No reset email without Firebase Auth: employees ask the owner (who
  /// sets a new password in Employees); owners ask Pharmacy POS support.
  Future<void> _forgotPassword() async {
    final text = Validators.email(_email.text) == null
        ? '${AppStrings.forgotPasswordMessage} ${_email.text.trim()}'
        : AppStrings.forgotPasswordMessage;
    final ok = await ExternalLauncher.salesWhatsApp(text);
    if (!ok && mounted) CustomSnackBar.error(context, AppStrings.errNoWhatsApp);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.mdl),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SplashBrand(),
                const SizedBox(height: AppSizes.xl),
                FadeSlideIn(
                  index: 4,
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(AppStrings.welcomeBack, style: AppTextStyles.titleBold),
                        const SizedBox(height: AppSizes.xs),
                        const Text(AppStrings.signInSubtitle, style: AppTextStyles.bodySecondary),
                        const SizedBox(height: AppSizes.lg),
                        PrimaryInputField(
                          label: AppStrings.email,
                          hint: AppStrings.emailHint,
                          controller: _email,
                          validator: Validators.email,
                          keyboardType: TextInputType.emailAddress,
                          prefixIcon: const Icon(Icons.mail_outline_rounded),
                        ),
                        const SizedBox(height: AppSizes.md),
                        PrimaryInputField(
                          label: AppStrings.password,
                          hint: AppStrings.passwordInputHint,
                          controller: _password,
                          validator: Validators.required,
                          obscureText: _obscure,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _obscure = !_obscure),
                            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _forgotPassword,
                            child: const Text(AppStrings.forgotPassword),
                          ),
                        ),
                        PrimaryButton(
                          label: AppStrings.signIn,
                          icon: Icons.login_rounded,
                          loading: _loading,
                          onPressed: _submit,
                        ),
                        const SizedBox(height: AppSizes.md),
                        const PolicyLinksText(prefix: AppStrings.signInAgreePrefix, textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.md),
                FadeSlideIn(
                  index: 6,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        AppStrings.noAccount,
                        style: TextStyle(color: AppColors.textSecondary, fontSize: AppSizes.fontSm),
                      ),
                      TextButton(
                        onPressed: () => context.go(RouteNames.register),
                        child: const Text(AppStrings.createAccount),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
