import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'register_mobile_view.dart';

class RegisterTabView extends StatelessWidget {
  const RegisterTabView({super.key});

  @override
  Widget build(BuildContext context) => const TabletFrame(child: RegisterMobileView());
}
