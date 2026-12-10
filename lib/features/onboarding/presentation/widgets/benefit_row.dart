import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/icon_bubble.dart';

/// Icon bubble + one line about what the app does.
class BenefitRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const BenefitRow({super.key, required this.icon, required this.text, this.color = AppColors.primary});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconBubble(icon: icon, size: AppSizes.iconBubbleSm, color: color),
        const SizedBox(width: AppSizes.smd),
        Expanded(child: Text(text, style: AppTextStyles.body)),
      ],
    );
  }
}
