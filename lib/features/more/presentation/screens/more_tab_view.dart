import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'more_mobile_view.dart';

class MoreTabView extends StatelessWidget {
  const MoreTabView({super.key});

  @override
  Widget build(BuildContext context) => const TabletFrame(child: MoreMobileView());
}
