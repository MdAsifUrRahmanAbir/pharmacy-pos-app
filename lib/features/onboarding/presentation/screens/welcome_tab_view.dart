import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'welcome_mobile_view.dart';

class WelcomeTabView extends StatelessWidget {
  const WelcomeTabView({super.key});

  @override
  Widget build(BuildContext context) => const TabletFrame(child: WelcomeMobileView());
}
