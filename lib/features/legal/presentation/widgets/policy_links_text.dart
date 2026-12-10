import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../routes/route_names.dart';
import '../../../auth/data/repositories/account_repository.dart';
import '../../../common_models/app_config_model.dart';
import '../screens/policy_screen.dart';

/// "[prefix] Terms and Privacy Policy" with both links opening in the
/// in-app WebView. URLs come from `app_config/public` (privacy falls back
/// to `AppInfo.privacyPolicyUrl`).
class PolicyLinksText extends ConsumerWidget {
  final String prefix;
  final bool showTerms;
  final TextAlign textAlign;

  const PolicyLinksText({
    super.key,
    required this.prefix,
    this.showTerms = true,
    this.textAlign = TextAlign.start,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider).value ?? const AppConfigModel();
    // Without a separate Terms page there's only one link to show.
    final terms = showTerms && config.termsUrl != config.privacyUrl;

    WidgetSpan link(String label, String url) => WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: GestureDetector(
            onTap: () => context.push(RouteNames.policy, extra: PolicyArgs(title: label, url: url)),
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.primary,
              ),
            ),
          ),
        );

    return Text.rich(
      TextSpan(
        style: AppTextStyles.caption,
        children: [
          TextSpan(text: prefix),
          if (terms) ...[
            link(AppStrings.terms, config.termsUrl),
            const TextSpan(text: AppStrings.andWord),
          ],
          link(AppStrings.privacyPolicy, config.privacyUrl),
        ],
      ),
      textAlign: textAlign,
    );
  }
}
