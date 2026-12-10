import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'dashboard_mobile_view.dart';
import 'dashboard_tab_view.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: DashboardMobileView(),
        tablet: DashboardTabView(),
      ),
    );
  }
}
