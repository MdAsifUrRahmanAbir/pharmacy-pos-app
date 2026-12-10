import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_info.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Logo pops in, then the name and tagline fade up.
class SplashBrand extends StatefulWidget {
  const SplashBrand({super.key});

  @override
  State<SplashBrand> createState() => _SplashBrandState();
}

class _SplashBrandState extends State<SplashBrand> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logo = CurvedAnimation(parent: _c, curve: const Interval(0, 0.6, curve: Curves.elasticOut));
    final text = CurvedAnimation(parent: _c, curve: const Interval(0.35, 1, curve: Curves.easeOut));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ScaleTransition(
          scale: logo,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSizes.radiusXl),
            child: Image.asset(
              AppInfo.launcherLogoAsset,
              width: AppSizes.successBadge,
              height: AppSizes.successBadge,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Container(
                width: AppSizes.successBadge,
                height: AppSizes.successBadge,
                color: AppColors.primary,
                child: const Icon(Icons.storefront_rounded, color: AppColors.textOnPrimary, size: AppSizes.iconXl),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSizes.lg),
        FadeTransition(
          opacity: text,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.3), end: Offset.zero).animate(text),
            child: const Column(
              children: [
                Text(AppInfo.appName, style: AppTextStyles.pageTitle),
                SizedBox(height: AppSizes.xs),
                Text(AppStrings.tagline, style: AppTextStyles.bodySecondary),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
