import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../data/repositories/shop_settings_repository.dart';
import '../widgets/shop_settings_form.dart';

class ShopSettingsMobileView extends ConsumerWidget {
  const ShopSettingsMobileView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(shopSettingsProvider);
    final isOwner = ref.watch(isOwnerProvider);

    return SafeArea(
      child: Column(
        children: [
          const AppHeaderBar(title: AppStrings.shopSettings),
          Expanded(
            child: !isOwner
                ? const EmptyState(
                    icon: Icons.lock_outline_rounded,
                    title: AppStrings.ownerOnlyTitle,
                    message: AppStrings.ownerOnlyMessage,
                  )
                : async.when(
              loading: () => const SkeletonList(count: 3, itemHeight: 140, padding: EdgeInsets.all(AppSizes.mdl)),
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(shopSettingsProvider)),
              data: (settings) => ShopSettingsForm(
                initial: settings,
                onSubmit: (s) async {
                  try {
                    await ref.read(shopSettingsRepositoryProvider).save(s);
                    if (!context.mounted) return;
                    CustomSnackBar.success(context, AppStrings.settingsSaved);
                    context.pop();
                  } catch (e) {
                    if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
