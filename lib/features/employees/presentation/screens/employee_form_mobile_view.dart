import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/access_guard.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/utils/app_failure.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/circle_icon_button.dart';
import '../../../../core/widgets/utility/confirm_dialog.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../common_models/employee_model.dart';
import '../../data/repositories/employees_repository.dart';
import '../widgets/employee_form.dart';

class EmployeeFormMobileView extends ConsumerWidget {
  final EmployeeModel? employee;

  const EmployeeFormMobileView({super.key, this.employee});

  /// Soft remove: the employee can't sign in any more; their sales stay.
  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    if (!AccessGuard.canOwn(context, ref)) return;
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.removeEmployeeTitle,
      message: '${employee!.name} ${AppStrings.removeEmployeeMessage}',
      confirmLabel: AppStrings.remove,
    );
    if (!ok) return;
    try {
      await ref.read(employeesRepositoryProvider).removeEmployee(employee!);
      if (!context.mounted) return;
      CustomSnackBar.success(context, AppStrings.employeeRemoved);
      context.pop();
    } catch (e) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEdit = employee != null;
    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(
            title: isEdit ? AppStrings.editEmployee : AppStrings.addEmployee,
            actions: [
              if (isEdit && !employee!.isOwner && employee!.active)
                CircleIconButton(
                  icon: Icons.person_remove_outlined,
                  iconColor: AppColors.error,
                  onTap: () => _remove(context, ref),
                ),
            ],
          ),
          Expanded(
            child: EmployeeForm(
              initial: employee,
              onSubmit: (e, password) async {
                if (!AccessGuard.canOwn(context, ref)) return;
                final repo = ref.read(employeesRepositoryProvider);
                final session = ref.read(authSessionControllerProvider);
                try {
                  if (isEdit) {
                    await repo.updateEmployee(
                      e,
                      previous: employee!,
                      canAdd: session.canAddEmployee,
                      newPassword: password,
                    );
                  } else {
                    await repo.addEmployee(e, password: password ?? '', canAdd: session.canAddEmployee);
                  }
                  if (!context.mounted) return;
                  CustomSnackBar.success(context, isEdit ? AppStrings.employeeUpdated : AppStrings.employeeAdded);
                  context.pop();
                } on AppFailure catch (err) {
                  if (!context.mounted) return;
                  if (err.message == AppStrings.errEmployeeLimit) {
                    AccessGuard.showEmployeeLimitSheet(context, session.maxEmployees);
                  } else {
                    CustomSnackBar.error(context, err.message);
                  }
                } catch (err) {
                  if (context.mounted) CustomSnackBar.error(context, getErrorMessage(err));
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
