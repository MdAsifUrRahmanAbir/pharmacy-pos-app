import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'more_mobile_view.dart';
import 'more_tab_view.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: MoreMobileView(),
        tablet: MoreTabView(),
      ),
    );
  }
}
