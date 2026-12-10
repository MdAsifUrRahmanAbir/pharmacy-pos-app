import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/access_guard.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/pill_button.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../../routes/route_names.dart';
import '../../data/repositories/employees_repository.dart';
import '../widgets/employee_card.dart';

class EmployeesMobileView extends ConsumerWidget {
  const EmployeesMobileView({super.key});

  /// Plan limit first ("Your plan allows 2 employees"), then the form.
  void _add(BuildContext context, WidgetRef ref) {
    if (!AccessGuard.canOwn(context, ref)) return;
    final session = ref.read(authSessionControllerProvider);
    if (!session.canAddEmployee) {
      AccessGuard.showEmployeeLimitSheet(context, session.maxEmployees);
      return;
    }
    context.push(RouteNames.employeeForm);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(employeesStreamProvider);
    final count = ref.watch(authSessionControllerProvider.select((s) => s.employeeCount));
    final max = ref.watch(authSessionControllerProvider.select((s) => s.maxEmployees));

    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(
            title: AppStrings.employees,
            count: async.value?.length ?? 0,
            actions: [
              PillButton(label: AppStrings.add, icon: Icons.add_rounded, onTap: () => _add(context, ref)),
            ],
          ),
          // "2 of 2 employees" while the plan has a limit.
          if (max != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSizes.mdl, 0, AppSizes.mdl, AppSizes.sm),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '$count ${AppStrings.ofWord} $max ${AppStrings.employeesLower}',
                  style: AppTextStyles.caption,
                ),
              ),
            ),
          Expanded(
            child: async.when(
              loading: () => const SkeletonList(),
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(employeesStreamProvider)),
              data: (list) {
                if (list.isEmpty) {
                  return EmptyState(
                    icon: Icons.badge_outlined,
                    title: AppStrings.noEmployeesTitle,
                    message: AppStrings.noEmployeesMessage,
                    actionLabel: AppStrings.addEmployee,
                    onAction: () => _add(context, ref),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.xs, AppSizes.mdl, AppSizes.xl),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
                  itemBuilder: (context, i) => FadeSlideIn(
                    key: ValueKey(list[i].id),
                    index: i,
                    child: EmployeeCard(
                      employee: list[i],
                      onTap: () {
                        if (AccessGuard.canOwn(context, ref)) context.push(RouteNames.employeeForm, extra: list[i]);
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
