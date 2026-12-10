import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import '../../../common_models/employee_model.dart';
import 'employee_form_mobile_view.dart';

class EmployeeFormTabView extends StatelessWidget {
  final EmployeeModel? employee;

  const EmployeeFormTabView({super.key, this.employee});

  @override
  Widget build(BuildContext context) => TabletFrame(child: EmployeeFormMobileView(employee: employee));
}
