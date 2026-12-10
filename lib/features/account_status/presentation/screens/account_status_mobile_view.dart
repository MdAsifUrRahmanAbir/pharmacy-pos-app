import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import 'account_status_screen.dart';

class AccountStatusMobileView extends ConsumerWidget {
  final AccountStatusKind kind;

  const AccountStatusMobileView({super.key, required this.kind});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final email = ref.watch(authSessionControllerProvider.select((s) => s.email)) ?? '';
    final (icon, color, title, message) = switch (kind) {
      AccountStatusKind.disabled => (
          Icons.block_rounded,
          AppColors.error,
          AppStrings.accountDisabledTitle,
          AppStrings.accountDisabledMessage,
        ),
      AccountStatusKind.waitingForOwner => (
          Icons.hourglass_top_rounded,
          AppColors.warning,
          AppStrings.waitingOwnerTitle,
          AppStrings.waitingOwnerMessage,
        ),
    };

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.mdl),
          child: FadeSlideIn(
            child: AppCard(
              child: Column(
                children: [
                  IconBubble(icon: icon, color: color),
                  const SizedBox(height: AppSizes.md),
                  Text(title, textAlign: TextAlign.center, style: AppTextStyles.titleBold),
                  const SizedBox(height: AppSizes.sm),
                  Text(message, textAlign: TextAlign.center, style: AppTextStyles.bodySecondary),
                  if (email.isNotEmpty) ...[
                    const SizedBox(height: AppSizes.md),
                    Text('${AppStrings.signedInAs} $email', style: AppTextStyles.caption),
                  ],
                  const SizedBox(height: AppSizes.lg),
                  SecondaryButton(
                    label: AppStrings.signOut,
                    icon: Icons.logout_rounded,
                    foreground: AppColors.error,
                    onPressed: () => ref.read(authSessionControllerProvider.notifier).signOut(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
