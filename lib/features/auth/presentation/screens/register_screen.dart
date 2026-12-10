import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'register_mobile_view.dart';
import 'register_tab_view.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: RegisterMobileView(),
        tablet: RegisterTabView(),
      ),
    );
  }
}
