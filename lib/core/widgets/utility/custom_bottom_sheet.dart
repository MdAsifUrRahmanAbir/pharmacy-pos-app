import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';
import '../../theme/app_text_styles.dart';

/// Rounded modal sheet with a drag handle, optional title and keyboard
/// padding, so forms inside never hide behind the keyboard.
class CustomBottomSheet {
  CustomBottomSheet._();

  static Future<T?> show<T>(
    BuildContext context, {
    required Widget child,
    String? title,
    bool scrollable = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusXl)),
      ),
      builder: (sheetContext) {
        final content = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: AppSizes.sheetHandleWidth,
                height: AppSizes.sheetHandleHeight,
                margin: const EdgeInsets.only(bottom: AppSizes.md),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                ),
              ),
            ),
            if (title != null) ...[
              Text(title, style: AppTextStyles.pageTitle),
              const SizedBox(height: AppSizes.md),
            ],
            child,
          ],
        );
        return Padding(
          padding: EdgeInsets.only(
            left: AppSizes.mdl,
            right: AppSizes.mdl,
            top: AppSizes.smd,
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom + AppSizes.mdl,
          ),
          child: scrollable ? SingleChildScrollView(child: content) : content,
        );
      },
    );
  }
}
