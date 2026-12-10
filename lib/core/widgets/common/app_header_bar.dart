import 'package:flutter/material.dart';

import '../../constants/app_sizes.dart';
import '../../theme/app_text_styles.dart';
import 'circle_icon_button.dart';
import 'count_badge.dart';

/// Header for pushed screens: round back button, title (+ optional count
/// badge) and trailing actions — same visual language as the home header.
class AppHeaderBar extends StatelessWidget {
  final String title;
  final int? count;
  final List<Widget> actions;
  final VoidCallback? onBack;
  final bool showBack;

  const AppHeaderBar({
    super.key,
    required this.title,
    this.count,
    this.actions = const [],
    this.onBack,
    this.showBack = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.smd, AppSizes.mdl, AppSizes.smd),
      child: Row(
        children: [
          if (showBack) ...[
            CircleIconButton(
              icon: Icons.arrow_back_rounded,
              onTap: onBack ?? () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: AppSizes.smd),
          ],
          Flexible(
            child: Text(title, style: AppTextStyles.pageTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          if (count != null) ...[
            const SizedBox(width: AppSizes.smd),
            CountBadge(count: count!),
          ],
          const Spacer(),
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSizes.sm),
            actions[i],
          ],
        ],
      ),
    );
  }
}
