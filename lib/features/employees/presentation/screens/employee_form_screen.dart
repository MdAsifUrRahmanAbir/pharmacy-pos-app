import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import '../../../common_models/employee_model.dart';
import 'employee_form_mobile_view.dart';
import 'employee_form_tab_view.dart';

class EmployeeFormScreen extends StatelessWidget {
  final EmployeeModel? employee;

  const EmployeeFormScreen({super.key, this.employee});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Responsive(
        mobile: EmployeeFormMobileView(employee: employee),
        tablet: EmployeeFormTabView(employee: employee),
      ),
    );
  }
}
