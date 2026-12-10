import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../widgets/scan_result_toast.dart';
import '../widgets/scanner_overlay.dart';

/// Camera barcode scanner.
///
/// * [scanOnce] — returns the first code (product form "scan barcode").
/// * [scanContinuous] — stays open at the counter; every new code is sent
///   to `onCode`, which returns `(message, success)` to flash (e.g.
///   `('Added Coke', true)`) or `null` when nothing matched.
class BarcodeScannerScreen extends StatefulWidget {
  final bool continuous;
  final (String, bool)? Function(String code)? onCode;

  const BarcodeScannerScreen({super.key, this.continuous = false, this.onCode});

  static Future<String?> scanOnce(BuildContext context) {
    return Navigator.of(context).push<String>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => const BarcodeScannerScreen()),
    );
  }

  static Future<void> scanContinuous(BuildContext context, {required (String, bool)? Function(String code) onCode}) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => BarcodeScannerScreen(continuous: true, onCode: onCode),
      ),
    );
  }

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
  );

  bool _torchOn = false;
  bool _done = false;
  String? _lastCode;
  DateTime _lastAt = DateTime.fromMillisecondsSinceEpoch(0);
  String? _toast;
  bool _toastOk = true;
  int _toastTick = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    String? code;
    for (final b in capture.barcodes) {
      final v = b.rawValue?.trim();
      if (v != null && v.isNotEmpty) {
        code = v;
        break;
      }
    }
    if (code == null) return;

    if (!widget.continuous) {
      _done = true;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(code);
      return;
    }

    // Continuous: ignore the same code for a moment so one swipe ≠ 5 adds.
    final now = DateTime.now();
    if (code == _lastCode && now.difference(_lastAt) < const Duration(milliseconds: 1500)) return;
    _lastCode = code;
    _lastAt = now;

    final result = widget.onCode?.call(code);
    HapticFeedback.mediumImpact();
    setState(() {
      _toastOk = result?.$2 ?? false;
      _toast = result?.$1 ?? '${AppStrings.noProductForCode} $code';
      _toastTick++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scannerBackdrop,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          const ScannerOverlay(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.md),
              child: Column(
                children: [
                  Row(
                    children: [
                      _RoundButton(icon: Icons.close_rounded, onTap: () => Navigator.of(context).pop()),
                      const Spacer(),
                      _RoundButton(
                        icon: _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                        onTap: () {
                          _controller.toggleTorch();
                          setState(() => _torchOn = !_torchOn);
                        },
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    widget.continuous ? AppStrings.scanContinuousHint : AppStrings.scanHint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textOnPrimary, fontSize: AppSizes.fontMd),
                  ),
                  const SizedBox(height: AppSizes.md),
                  AnimatedSwitcher(
                    duration: AppDurations.medium,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(anim), child: child),
                    ),
                    child: _toast == null
                        ? const SizedBox(height: AppSizes.buttonHeight)
                        : ScanResultToast(key: ValueKey(_toastTick), message: _toast!, success: _toastOk),
                  ),
                  if (widget.continuous) ...[
                    const SizedBox(height: AppSizes.md),
                    SizedBox(
                      width: double.infinity,
                      height: AppSizes.buttonHeight,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusFull)),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(AppStrings.done, style: TextStyle(fontSize: AppSizes.fontLg)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _RoundButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.scrim,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: AppSizes.circleButton,
          height: AppSizes.circleButton,
          child: Icon(icon, color: AppColors.textOnPrimary),
        ),
      ),
    );
  }
}
