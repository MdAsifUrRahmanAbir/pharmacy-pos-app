import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../../core/widgets/utility/tablet_frame.dart';
import '../../data/repositories/subscription_repository.dart';
import '../widgets/subscription_history_tile.dart';

class SubscriptionHistoryScreen extends StatelessWidget {
  const SubscriptionHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: SubscriptionHistoryMobileView(),
        tablet: TabletFrame(child: SubscriptionHistoryMobileView()),
      ),
    );
  }
}

/// Every trial, manual payment and Google Play purchase of this shop,
/// newest first (owner only).
class SubscriptionHistoryMobileView extends ConsumerWidget {
  const SubscriptionHistoryMobileView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(subscriptionHistoryProvider);
    return SafeArea(
      child: Column(
        children: [
          const AppHeaderBar(title: AppStrings.subscriptionHistory),
          Expanded(
            child: async.when(
              loading: () => const SkeletonList(),
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(subscriptionHistoryProvider)),
              data: (entries) => entries.isEmpty
                  ? const EmptyState(
                      icon: Icons.history_rounded,
                      title: AppStrings.noHistoryTitle,
                      message: AppStrings.noHistoryMessage,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(AppSizes.mdl, 0, AppSizes.mdl, AppSizes.xl),
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
                      itemBuilder: (_, i) => FadeSlideIn(
                        key: ValueKey(entries[i].id),
                        index: i,
                        child: SubscriptionHistoryTile(entry: entries[i]),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
