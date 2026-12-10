import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'employees_mobile_view.dart';

class EmployeesTabView extends StatelessWidget {
  const EmployeesTabView({super.key});

  @override
  Widget build(BuildContext context) => const TabletFrame(child: EmployeesMobileView());
}
