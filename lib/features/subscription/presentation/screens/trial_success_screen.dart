import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/tablet_frame.dart';
import '../../../../routes/route_names.dart';
import '../../../main_shell/presentation/controllers/main_shell_controller.dart';
import '../../../sell/presentation/widgets/success_check.dart';

/// Short celebration after the free trial starts, then the dashboard.
class TrialSuccessScreen extends StatelessWidget {
  const TrialSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: _TrialSuccessView(),
        tablet: TabletFrame(child: _TrialSuccessView()),
      ),
    );
  }
}

class _TrialSuccessView extends ConsumerStatefulWidget {
  const _TrialSuccessView();

  @override
  ConsumerState<_TrialSuccessView> createState() => _TrialSuccessViewState();
}

class _TrialSuccessViewState extends ConsumerState<_TrialSuccessView> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2400), _continue);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _continue() {
    _timer?.cancel();
    if (!mounted) return;
    ref.read(mainShellControllerProvider.notifier).select(ShellTab.home);
    context.go(RouteNames.shell);
  }

  @override
  Widget build(BuildContext context) {
    final expires = ref.watch(authSessionControllerProvider.select((s) => s.subscription.expiresAt));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.mdl),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SuccessCheck(),
                    const FadeSlideIn(
                      index: 3,
                      child: Text(AppStrings.trialStarted, textAlign: TextAlign.center, style: AppTextStyles.pageTitle),
                    ),
                    if (expires != null) ...[
                      const SizedBox(height: AppSizes.xs),
                      FadeSlideIn(
                        index: 4,
                        child: Text(
                          '${AppStrings.validTill} ${DateFormatter.shortDate(expires)}',
                          style: AppTextStyles.caption,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            FadeSlideIn(
              index: 5,
              child: PrimaryButton(label: AppStrings.continueLabel, icon: Icons.arrow_forward_rounded, onPressed: _continue),
            ),
          ],
        ),
      ),
    );
  }
}
