import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'main_shell_mobile_view.dart';
import 'main_shell_tab_view.dart';

class MainShellScreen extends StatelessWidget {
  const MainShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Responsive(
      mobile: MainShellMobileView(),
      tablet: MainShellTabView(),
    );
  }
}
