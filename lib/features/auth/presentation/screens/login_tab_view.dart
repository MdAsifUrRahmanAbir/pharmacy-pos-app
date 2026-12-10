import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'login_mobile_view.dart';

class LoginTabView extends StatelessWidget {
  const LoginTabView({super.key});

  @override
  Widget build(BuildContext context) => const TabletFrame(child: LoginMobileView());
}
