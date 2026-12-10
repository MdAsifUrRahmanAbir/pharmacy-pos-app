import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/common/form_section.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../common_models/employee_model.dart';

/// Optional "served by" employee for the sale.
class ServedBySelector extends StatelessWidget {
  final List<EmployeeModel> employees;
  final EmployeeModel? selected;
  final ValueChanged<EmployeeModel?> onChanged;

  const ServedBySelector({super.key, required this.employees, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return FormSection(
      title: AppStrings.servedBy,
      icon: Icons.badge_outlined,
      children: [
        Wrap(
          spacing: AppSizes.sm,
          runSpacing: AppSizes.sm,
          children: [
            PillChip(
              label: AppStrings.none,
              compact: true,
              selected: selected == null,
              onTap: () => onChanged(null),
            ),
            for (final e in employees)
              PillChip(
                label: e.name,
                compact: true,
                selected: selected?.id == e.id,
                onTap: () => onChanged(e),
              ),
          ],
        ),
      ],
    );
  }
}
