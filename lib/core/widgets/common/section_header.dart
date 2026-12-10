import 'package:flutter/material.dart';

import '../../constants/app_sizes.dart';
import '../../theme/app_text_styles.dart';
import 'count_badge.dart';

/// Section title with optional count badge and trailing action — mirrors
/// "Connected devices [6]   + Add device" in the design.
class SectionHeader extends StatelessWidget {
  final String title;
  final int? count;
  final Widget? trailing;

  const SectionHeader({super.key, required this.title, this.count, this.trailing});

  @override
  Widget build(BuildContext context) {
    // Title + badge take all the room the trailing action leaves (a
    // Flexible next to a Spacer would cap the title at half of it).
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  style: AppTextStyles.title.copyWith(fontSize: AppSizes.fontLg + 1),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: AppSizes.smd),
                CountBadge(count: count!),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSizes.sm),
          trailing!,
        ],
      ],
    );
  }
}
