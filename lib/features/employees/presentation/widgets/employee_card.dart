import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/avatar_circle.dart';
import '../../../../core/widgets/common/status_pill.dart';
import '../../../common_models/employee_model.dart';

/// Employee row: avatar, name, role, contact, active state and a
/// document badge when an NID/doc photo is on file.
class EmployeeCard extends StatelessWidget {
  final EmployeeModel employee;
  final VoidCallback onTap;

  const EmployeeCard({super.key, required this.employee, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final e = employee;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      opacity: e.active ? 1 : 0.6,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSizes.smd),
        child: Row(
          children: [
            AvatarCircle(name: e.name),
            const SizedBox(width: AppSizes.smd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(e.name, style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      if (e.hasDocument || e.nidNumber.isNotEmpty) ...[
                        const SizedBox(width: AppSizes.xs),
                        const Icon(Icons.verified_rounded, size: AppSizes.iconSm, color: AppColors.primary),
                      ],
                    ],
                  ),
                  Text(e.phone, style: AppTextStyles.caption),
                  Text(e.email, style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                StatusPill(label: e.role, tone: StatusTone.info),
                const SizedBox(height: AppSizes.xs),
                e.active
                    ? const StatusPill(label: AppStrings.active, tone: StatusTone.success)
                    : const StatusPill(label: AppStrings.inactive, tone: StatusTone.neutral),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
