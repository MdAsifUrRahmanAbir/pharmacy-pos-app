import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../widgets/splash_brand.dart';

/// Short branded intro while Firebase restores the sign-in and the session
/// loads the shop. The router moves on by itself (see `app_router.dart`).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(child: SplashBrand()),
    );
  }
}
