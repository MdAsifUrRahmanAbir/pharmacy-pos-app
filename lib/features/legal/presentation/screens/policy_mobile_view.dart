import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import 'policy_screen.dart';

/// Privacy Policy / Terms inside the app (WebView), in a white rounded card
/// under the usual header — opened from Sign in and Register.
class PolicyMobileView extends StatefulWidget {
  final PolicyArgs args;

  const PolicyMobileView({super.key, required this.args});

  @override
  State<PolicyMobileView> createState() => _PolicyMobileViewState();
}

class _PolicyMobileViewState extends State<PolicyMobileView> {
  late final WebViewController _controller = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setBackgroundColor(AppColors.surface)
    ..setNavigationDelegate(
      NavigationDelegate(
        onProgress: (p) {
          if (mounted) setState(() => _progress = p / 100);
        },
        onPageStarted: (_) {
          if (mounted) setState(() => _failed = false);
        },
        onWebResourceError: (e) {
          // Only a failure of the page itself — not of an image or script.
          if (e.isForMainFrame ?? true) {
            if (mounted) setState(() => _failed = true);
          }
        },
      ),
    )
    ..loadRequest(Uri.parse(widget.args.url));

  double _progress = 0;
  bool _failed = false;

  void _reload() {
    setState(() {
      _failed = false;
      _progress = 0;
    });
    _controller.loadRequest(Uri.parse(widget.args.url));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(title: widget.args.title),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.xs, AppSizes.mdl, AppSizes.mdl),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.radiusCard),
                child: ColoredBox(
                  color: AppColors.surface,
                  child: _failed
                      ? EmptyState(
                          icon: Icons.wifi_off_rounded,
                          title: AppStrings.errPageLoad,
                          actionLabel: AppStrings.retry,
                          onAction: _reload,
                        )
                      : Stack(
                          children: [
                            WebViewWidget(controller: _controller),
                            if (_progress < 1)
                              LinearProgressIndicator(
                                value: _progress == 0 ? null : _progress,
                                minHeight: 3,
                                color: AppColors.primary,
                                backgroundColor: AppColors.primarySoft,
                              ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
