import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/circle_icon_button.dart';

/// "New sale" title with the held-sales, custom-item and scan buttons.
/// [hasHeld] puts a dot on the held-sales button.
class SellHeader extends StatelessWidget {
  final VoidCallback onScan;
  final VoidCallback onCustomItem;
  final VoidCallback onHeldSales;
  final bool hasHeld;

  const SellHeader({
    super.key,
    required this.onScan,
    required this.onCustomItem,
    required this.onHeldSales,
    this.hasHeld = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.md, AppSizes.mdl, AppSizes.sm),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.newSale, style: AppTextStyles.pageTitle),
                Text(AppStrings.newSaleSubtitle, style: AppTextStyles.caption),
              ],
            ),
          ),
          CircleIconButton(
            icon: Icons.pause_circle_outline_rounded,
            onTap: onHeldSales,
            showDot: hasHeld,
            tooltip: AppStrings.heldSales,
          ),
          const SizedBox(width: AppSizes.sm),
          CircleIconButton(icon: Icons.edit_note_rounded, onTap: onCustomItem, tooltip: AppStrings.customItem),
          const SizedBox(width: AppSizes.sm),
          CircleIconButton(icon: Icons.qr_code_scanner_rounded, onTap: onScan, tooltip: AppStrings.scan),
        ],
      ),
    );
  }
}
