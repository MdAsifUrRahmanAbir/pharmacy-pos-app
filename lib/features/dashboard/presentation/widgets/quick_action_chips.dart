import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/common/pill_chip.dart';

class QuickAction {
  final String emoji;
  final String label;
  final VoidCallback onTap;

  const QuickAction({required this.emoji, required this.label, required this.onTap});
}

/// Horizontal emoji chips — the "Living room / Bedroom / Kitchen" row in
/// the design, repurposed as shortcuts. The first one is highlighted.
class QuickActionChips extends StatelessWidget {
  final List<QuickAction> actions;

  const QuickActionChips({super.key, required this.actions});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.chipHeight + AppSizes.xs,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.mdl),
        scrollDirection: Axis.horizontal,
        itemCount: actions.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSizes.smd),
        itemBuilder: (context, i) => Center(
          child: PillChip(
            label: actions[i].label,
            emoji: actions[i].emoji,
            selected: i == 0,
            onTap: actions[i].onTap,
          ),
        ),
      ),
    );
  }
}
