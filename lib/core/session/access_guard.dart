import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../routes/route_names.dart';
import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';
import '../constants/app_strings.dart';
import '../theme/app_text_styles.dart';
import '../widgets/common/icon_bubble.dart';
import '../widgets/common/primary_button.dart';
import '../widgets/utility/custom_bottom_sheet.dart';
import '../widgets/utility/custom_snackbar.dart';
import 'auth_session_controller.dart';

/// Checks run before any action that saves data. Each returns true when
/// the action may go ahead; otherwise it explains why (and how to fix it)
/// and returns false. The security rules enforce the same limits.
class AccessGuard {
  AccessGuard._();

  /// The subscription is active. When expired, shows the "Renew" sheet —
  /// viewing, searching, printing and sharing keep working.
  static bool canWrite(BuildContext context, WidgetRef ref) {
    if (!ref.read(isReadOnlyProvider)) return true;
    showReadOnlySheet(context, ref);
    return false;
  }

  /// Owner / Manager only (products, expenses, voids…) and not read-only.
  static bool canManage(BuildContext context, WidgetRef ref) {
    if (!ref.read(canManageShopProvider)) {
      CustomSnackBar.error(context, AppStrings.noPermission);
      return false;
    }
    return canWrite(context, ref);
  }

  /// Owner only (employees, shop settings) and not read-only.
  static bool canOwn(BuildContext context, WidgetRef ref) {
    if (!ref.read(isOwnerProvider)) {
      CustomSnackBar.error(context, AppStrings.noPermission);
      return false;
    }
    return canWrite(context, ref);
  }

  static Future<void> showReadOnlySheet(BuildContext context, WidgetRef ref) {
    final isOwner = ref.read(isOwnerProvider);
    return _sheet(
      context,
      icon: Icons.lock_clock_rounded,
      color: AppColors.error,
      title: AppStrings.readOnlyTitle,
      message: isOwner ? AppStrings.readOnlyMessage : AppStrings.readOnlyStaffMessage,
      actionLabel: isOwner ? AppStrings.renewNow : null,
    );
  }

  /// "Your plan allows 2 employees. Upgrade to add more."
  static Future<void> showEmployeeLimitSheet(BuildContext context, int? max) {
    return _sheet(
      context,
      icon: Icons.group_add_outlined,
      color: AppColors.warning,
      title: AppStrings.employeeLimitTitle,
      message: max == null ? AppStrings.errEmployeeLimit : '${AppStrings.planAllows} $max ${AppStrings.upgradeToAddMore}',
      actionLabel: AppStrings.upgrade,
    );
  }

  static Future<void> _sheet(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String message,
    String? actionLabel,
  }) {
    return CustomBottomSheet.show<void>(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: IconBubble(icon: icon, color: color)),
          const SizedBox(height: AppSizes.md),
          Text(title, textAlign: TextAlign.center, style: AppTextStyles.pageTitle),
          const SizedBox(height: AppSizes.sm),
          Text(message, textAlign: TextAlign.center, style: AppTextStyles.bodySecondary),
          const SizedBox(height: AppSizes.lg),
          if (actionLabel != null)
            Builder(
              builder: (sheetContext) => PrimaryButton(
                label: actionLabel,
                icon: Icons.workspace_premium_rounded,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  context.push(RouteNames.subscription);
                },
              ),
            ),
        ],
      ),
    );
  }
}
