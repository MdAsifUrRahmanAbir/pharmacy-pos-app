import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'login_mobile_view.dart';
import 'login_tab_view.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: LoginMobileView(),
        tablet: LoginTabView(),
      ),
    );
  }
}
