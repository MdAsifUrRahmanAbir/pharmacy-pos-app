import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/access_guard.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../../core/widgets/common/pill_button.dart';
import '../../../../core/widgets/common/status_pill.dart';
import '../../../../core/widgets/utility/confirm_dialog.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../common_models/payment_method_model.dart';
import '../../data/repositories/payment_methods_repository.dart';
import '../widgets/payment_method_form_sheet.dart';

/// Owner: the payment methods offered at checkout (Cash, Card, bKash,
/// Nagad…). Tap to edit, switch to show / hide, swipe to delete.
class PaymentMethodsMobileView extends ConsumerWidget {
  const PaymentMethodsMobileView({super.key});

  Future<void> _openForm(BuildContext context, WidgetRef ref, [PaymentMethodModel? method]) async {
    if (!AccessGuard.canOwn(context, ref)) return;
    final all = ref.read(paymentMethodsProvider);
    final saved = await CustomBottomSheet.show<bool>(
      context,
      title: method == null ? AppStrings.newPaymentMethod : AppStrings.editPaymentMethod,
      child: PaymentMethodFormSheet(
        initial: method,
        all: all,
        onSubmit: (m) => ref.read(paymentMethodsRepositoryProvider).save(m, current: all),
      ),
    );
    if (saved == true && context.mounted) CustomSnackBar.success(context, AppStrings.paymentMethodSaved);
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref, PaymentMethodModel method, bool active) async {
    if (!AccessGuard.canOwn(context, ref)) return;
    final all = ref.read(paymentMethodsProvider);
    if (!active && !all.any((m) => m.id != method.id && m.active)) {
      CustomSnackBar.error(context, AppStrings.errLastPaymentMethod);
      return;
    }
    try {
      await ref.read(paymentMethodsRepositoryProvider).save(method.copyWith(active: active), current: all);
    } catch (e) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  Future<bool> _confirmDelete(BuildContext context, WidgetRef ref, PaymentMethodModel method) async {
    if (!AccessGuard.canOwn(context, ref)) return false;
    final all = ref.read(paymentMethodsProvider);
    if (!all.any((m) => m.id != method.id && m.active)) {
      CustomSnackBar.error(context, AppStrings.errLastPaymentMethod);
      return false;
    }
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.deletePaymentMethodTitle,
      message: '${method.name} · ${AppStrings.deletePaymentMethodMessage}',
    );
    if (!ok) return false;
    try {
      await ref.read(paymentMethodsRepositoryProvider).delete(method, current: all);
      if (context.mounted) CustomSnackBar.success(context, AppStrings.paymentMethodDeleted);
    } catch (e) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
    }
    // The live stream removes the row itself.
    return false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final methods = ref.watch(paymentMethodsProvider);
    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(
            title: AppStrings.paymentMethods,
            count: methods.length,
            actions: [PillButton(label: AppStrings.add, icon: Icons.add_rounded, onTap: () => _openForm(context, ref))],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.xs, AppSizes.mdl, AppSizes.xl),
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSizes.md),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, color: AppColors.primary, size: AppSizes.iconSm),
                      SizedBox(width: AppSizes.sm),
                      Expanded(child: Text(AppStrings.paymentMethodsInfo, style: AppTextStyles.caption)),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.md),
                for (var i = 0; i < methods.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSizes.sm),
                    child: FadeSlideIn(
                      key: ValueKey(methods[i].id),
                      index: i,
                      child: _MethodTile(
                        method: methods[i],
                        onTap: () => _openForm(context, ref, methods[i]),
                        onToggle: (v) => _toggle(context, ref, methods[i], v),
                        confirmDelete: () => _confirmDelete(context, ref, methods[i]),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  final PaymentMethodModel method;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final Future<bool> Function() confirmDelete;

  const _MethodTile({required this.method, required this.onTap, required this.onToggle, required this.confirmDelete});

  @override
  Widget build(BuildContext context) {
    final m = method;
    final sub = [m.type.label, if (m.details.isNotEmpty) m.details].join(' · ');
    return Dismissible(
      key: ValueKey('method-${m.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirmDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSizes.lg),
        decoration: BoxDecoration(color: AppColors.errorSoft, borderRadius: BorderRadius.circular(AppSizes.radiusCard)),
        child: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
      ),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(AppSizes.md, AppSizes.smd, AppSizes.sm, AppSizes.smd),
        child: Row(
          children: [
            IconBubble(
              icon: m.type.icon,
              size: AppSizes.iconBubbleSm + AppSizes.xs,
              color: m.active ? AppColors.primary : AppColors.textHint,
            ),
            const SizedBox(width: AppSizes.smd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(m.name, style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      if (!m.active) ...[
                        const SizedBox(width: AppSizes.sm),
                        const StatusPill(label: AppStrings.hidden, tone: StatusTone.neutral),
                      ],
                    ],
                  ),
                  Text(sub, style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            Switch(value: m.active, onChanged: onToggle),
          ],
        ),
      ),
    );
  }
}
