import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_strings.dart';
import '../../network/sync_status_controller.dart';

/// Small pill at the top of every screen (added in `MaterialApp.builder`):
///  * red, pulsing dot — offline, changes are saved on the phone;
///  * amber spinner — back online, syncing;
///  * green check — everything synced (then it slides away).
/// Hidden when online with nothing to report. Never blocks taps.
class ConnectionPill extends ConsumerWidget {
  const ConnectionPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncStatusProvider);
    final visible = status != SyncStatus.online;

    return IgnorePointer(
      child: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: AnimatedSlide(
            offset: visible ? Offset.zero : const Offset(0, -1.5),
            duration: AppDurations.medium,
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: visible ? 1 : 0,
              duration: AppDurations.medium,
              child: AnimatedSwitcher(
                duration: AppDurations.fast,
                child: _Pill(key: ValueKey(status), status: status),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final SyncStatus status;

  const _Pill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (Color color, Widget leading, String label) = switch (status) {
      SyncStatus.offline => (AppColors.error, const _PulsingDot(color: AppColors.error), AppStrings.offline),
      SyncStatus.syncing => (
          AppColors.warning,
          const SizedBox(
            width: 10,
            height: 10,
            child: CircularProgressIndicator(strokeWidth: 1.6, color: AppColors.warning),
          ),
          AppStrings.syncing,
        ),
      SyncStatus.synced || SyncStatus.online => (
          AppColors.success,
          const Icon(Icons.check_circle_rounded, size: AppSizes.iconXs, color: AppColors.success),
          AppStrings.synced,
        ),
    };

    return Container(
      margin: const EdgeInsets.only(top: AppSizes.xs),
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.smd, vertical: AppSizes.xs + 1),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusFull),
        border: Border.all(color: color.withValues(alpha: 0.35)),
        boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 10, offset: Offset(0, 3))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(width: AppSizes.sm),
          Text(
            label,
            style: TextStyle(color: color, fontSize: AppSizes.fontSm, fontWeight: FontWeight.w600),
          ),
          if (status == SyncStatus.offline) ...[
            const SizedBox(width: AppSizes.xs),
            const Flexible(
              child: Text(
                '· ${AppStrings.offlineSaved}',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.textSecondary, fontSize: AppSizes.fontXs),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The red "live" dot: gently pulses so it reads as a status, not a badge.
class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.35, end: 1).animate(_c),
      child: Container(
        width: AppSizes.dot,
        height: AppSizes.dot,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
  }
}
