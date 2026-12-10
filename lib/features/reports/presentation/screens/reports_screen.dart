import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'reports_mobile_view.dart';
import 'reports_tab_view.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: ReportsMobileView(),
        tablet: ReportsTabView(),
      ),
    );
  }
}
