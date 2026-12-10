import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'employees_mobile_view.dart';
import 'employees_tab_view.dart';

class EmployeesScreen extends StatelessWidget {
  const EmployeesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: EmployeesMobileView(),
        tablet: EmployeesTabView(),
      ),
    );
  }
}
