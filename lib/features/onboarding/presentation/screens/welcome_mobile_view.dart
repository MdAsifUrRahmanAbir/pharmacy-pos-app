import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_info.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../routes/route_names.dart';
import '../../../auth/data/repositories/account_repository.dart';
import '../widgets/benefit_row.dart';

/// First screen when signed out: what the app does, then Create account /
/// Sign in, or WhatsApp for setup help (never for payment).
class WelcomeMobileView extends ConsumerWidget {
  const WelcomeMobileView({super.key});

  Future<void> _whatsApp(BuildContext context, WidgetRef ref) async {
    final config = ref.read(appConfigProvider).value;
    final number = (config?.whatsappNumber ?? '').isNotEmpty ? config!.whatsappNumber : AppInfo.salesWhatsApp;
    final text = (config?.whatsappMessage ?? '').isNotEmpty ? config!.whatsappMessage : AppStrings.setupHelpMessage;
    final ok = await ExternalLauncher.whatsApp(phone: number, text: text);
    if (!ok && context.mounted) CustomSnackBar.error(context, AppStrings.errNoWhatsApp);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.mdl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FadeSlideIn(
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppSizes.radiusXl),
                    child: Image.asset(
                      AppInfo.launcherLogoAsset,
                      width: AppSizes.avatarLg + AppSizes.md,
                      height: AppSizes.avatarLg + AppSizes.md,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.storefront_rounded,
                        color: AppColors.primary,
                        size: AppSizes.iconHero,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.md),
              const FadeSlideIn(
                index: 1,
                child: Text(AppInfo.appName, textAlign: TextAlign.center, style: AppTextStyles.pageTitle),
              ),
              const SizedBox(height: AppSizes.lg),
              const FadeSlideIn(
                index: 2,
                child: Text(AppStrings.welcomeHeadline, textAlign: TextAlign.center, style: AppTextStyles.headline),
              ),
              const SizedBox(height: AppSizes.sm),
              const FadeSlideIn(
                index: 3,
                child: Text(
                  AppStrings.welcomeSubtitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySecondary,
                ),
              ),
              const SizedBox(height: AppSizes.lg),
              const FadeSlideIn(
                index: 4,
                child: AppCard(
                  child: Column(
                    children: [
                      BenefitRow(icon: Icons.point_of_sale_rounded, text: AppStrings.benefitSell),
                      SizedBox(height: AppSizes.md),
                      BenefitRow(
                        icon: Icons.inventory_2_rounded,
                        text: AppStrings.benefitStock,
                        color: AppColors.warning,
                      ),
                      SizedBox(height: AppSizes.md),
                      BenefitRow(
                        icon: Icons.bar_chart_rounded,
                        text: AppStrings.benefitReports,
                        color: AppColors.success,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.xl),
              FadeSlideIn(
                index: 5,
                child: PrimaryButton(
                  label: AppStrings.createAccount,
                  icon: Icons.person_add_alt_1_rounded,
                  onPressed: () => context.go(RouteNames.register),
                ),
              ),
              const SizedBox(height: AppSizes.smd),
              FadeSlideIn(
                index: 6,
                child: SecondaryButton(
                  label: AppStrings.signIn,
                  icon: Icons.login_rounded,
                  onPressed: () => context.go(RouteNames.login),
                ),
              ),
              const SizedBox(height: AppSizes.smd),
              FadeSlideIn(
                index: 7,
                child: SecondaryButton(
                  label: AppStrings.chatOnWhatsApp,
                  icon: Icons.chat_rounded,
                  foreground: AppColors.success,
                  onPressed: () => _whatsApp(context, ref),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
