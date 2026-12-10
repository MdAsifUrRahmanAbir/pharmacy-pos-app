import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/access_guard.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/avatar_circle.dart';
import '../../../../core/widgets/common/circle_icon_button.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../../core/widgets/common/section_header.dart';
import '../../../../core/widgets/common/stat_strip_card.dart';
import '../../../../core/widgets/utility/confirm_dialog.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../common_models/supplier_model.dart';
import '../../../common_models/supplier_transaction_model.dart';
import '../../../payment_methods/data/repositories/payment_methods_repository.dart';
import '../../data/repositories/suppliers_repository.dart';
import '../widgets/supplier_entry_sheet.dart';
import '../widgets/supplier_form_sheet.dart';
import '../widgets/supplier_tile.dart';
import '../widgets/supplier_transaction_tile.dart';

/// One supplier: balance (due / advance), quick actions to record a
/// purchase, a payment or an advance, and the full ledger.
class SupplierDetailMobileView extends ConsumerWidget {
  final String supplierId;

  const SupplierDetailMobileView({super.key, required this.supplierId});

  void _edit(BuildContext context, WidgetRef ref, SupplierModel s) {
    if (!AccessGuard.canManage(context, ref)) return;
    CustomBottomSheet.show<SupplierModel>(
      context,
      title: AppStrings.editSupplier,
      child: SupplierFormSheet(
        initial: s,
        onSubmit: (draft, _) async {
          await ref.read(suppliersRepositoryProvider).updateSupplier(draft);
          return draft;
        },
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, SupplierModel s) async {
    if (!AccessGuard.canManage(context, ref)) return;
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.deleteSupplierTitle,
      message: AppStrings.deleteSupplierMessage,
    );
    if (!ok) return;
    try {
      await ref.read(suppliersRepositoryProvider).deleteSupplier(s.id);
      if (!context.mounted) return;
      CustomSnackBar.success(context, AppStrings.supplierDeleted);
      context.pop();
    } catch (e) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  Future<void> _call(BuildContext context, String phone) async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: phone));
    if (!ok && context.mounted) CustomSnackBar.error(context, AppStrings.errCannotCall);
  }

  void _record(BuildContext context, WidgetRef ref, SupplierModel s, SupplierTxnType type) {
    if (!AccessGuard.canManage(context, ref)) return;
    final repo = ref.read(suppliersRepositoryProvider);
    CustomBottomSheet.show<bool>(
      context,
      title: switch (type) {
        SupplierTxnType.purchase => AppStrings.addPurchase,
        SupplierTxnType.payment => AppStrings.paySupplier,
        SupplierTxnType.advance => AppStrings.giveAdvance,
      },
      child: SupplierEntrySheet(
        supplier: s,
        type: type,
        methods: ref.read(activePaymentMethodsProvider),
        onSubmit: (amount, paid, method, note) {
          if (type == SupplierTxnType.purchase) {
            return repo.recordPurchase(
              SupplierPurchase(supplier: s, amount: amount, paid: paid, method: method, note: note),
            );
          }
          return repo.recordPayment(supplier: s, type: type, amount: amount, method: method, note: note);
        },
      ),
    ).then((done) {
      if (done == true && context.mounted) CustomSnackBar.success(context, AppStrings.entrySaved);
    });
  }

  Future<void> _deleteEntry(BuildContext context, WidgetRef ref, SupplierTransactionModel t) async {
    if (!AccessGuard.canManage(context, ref)) return;
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.deleteEntryTitle,
      message: AppStrings.deleteEntryMessage,
    );
    if (!ok) return;
    try {
      await ref.read(suppliersRepositoryProvider).deleteTransaction(t);
      if (context.mounted) CustomSnackBar.success(context, AppStrings.entryDeleted);
    } catch (e) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final supplierAsync = ref.watch(supplierProvider(supplierId));
    final entriesAsync = ref.watch(supplierTransactionsProvider(supplierId));
    final supplier = supplierAsync.value;

    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(
            title: AppStrings.supplier,
            actions: [
              if (supplier != null) ...[
                CircleIconButton(icon: Icons.edit_outlined, onTap: () => _edit(context, ref, supplier)),
                CircleIconButton(
                  icon: Icons.delete_outline_rounded,
                  iconColor: AppColors.error,
                  onTap: () => _delete(context, ref, supplier),
                ),
              ],
            ],
          ),
          Expanded(
            child: supplierAsync.when(
              loading: () => const SkeletonList(count: 3, itemHeight: 110),
              error: (e, _) => ErrorState(error: e),
              data: (s) {
                if (s == null) {
                  return const EmptyState(icon: Icons.local_shipping_outlined, title: AppStrings.supplierNotFound);
                }
                final entries = entriesAsync.value ?? const [];
                return ListView(
                  padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.xs, AppSizes.mdl, AppSizes.xl),
                  children: [
                    FadeSlideIn(
                      child: _SupplierProfileCard(
                        supplier: s,
                        onCall: s.phone.isEmpty ? null : () => _call(context, s.phone),
                      ),
                    ),
                    const SizedBox(height: AppSizes.smd),
                    FadeSlideIn(
                      index: 1,
                      child: StatStripCard(
                        items: [
                          StatStripItem(
                            icon: Icons.inventory_2_rounded,
                            iconColor: AppColors.accentSky,
                            label: AppStrings.purchased,
                            value: CurrencyFormatter.compact(s.totalPurchased),
                          ),
                          StatStripItem(
                            icon: Icons.payments_rounded,
                            iconColor: AppColors.accentLime,
                            label: AppStrings.paid,
                            value: CurrencyFormatter.compact(s.totalPaid),
                          ),
                          if (s.hasAdvance)
                            StatStripItem(
                              icon: Icons.savings_rounded,
                              iconColor: AppColors.accentLime,
                              label: AppStrings.advance,
                              value: CurrencyFormatter.compact(s.advance),
                            )
                          else
                            StatStripItem(
                              icon: Icons.schedule_rounded,
                              iconColor: AppColors.accentWarm,
                              label: AppStrings.due,
                              value: CurrencyFormatter.compact(s.due),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.smd),
                    FadeSlideIn(
                      index: 2,
                      child: Row(
                        children: [
                          _ActionCard(
                            icon: SupplierTxnType.purchase.icon,
                            color: AppColors.warning,
                            label: AppStrings.supplierPurchase,
                            onTap: () => _record(context, ref, s, SupplierTxnType.purchase),
                          ),
                          const SizedBox(width: AppSizes.sm),
                          _ActionCard(
                            icon: SupplierTxnType.payment.icon,
                            color: AppColors.success,
                            label: AppStrings.pay,
                            onTap: () => _record(context, ref, s, SupplierTxnType.payment),
                          ),
                          const SizedBox(width: AppSizes.sm),
                          _ActionCard(
                            icon: SupplierTxnType.advance.icon,
                            color: AppColors.primary,
                            label: AppStrings.advance,
                            onTap: () => _record(context, ref, s, SupplierTxnType.advance),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.lg),
                    SectionHeader(title: AppStrings.transactions, count: entries.length),
                    const SizedBox(height: AppSizes.smd),
                    if (entriesAsync.isLoading && entries.isEmpty)
                      const SkeletonBox(height: 72)
                    else if (entries.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSizes.lg),
                        child: EmptyState(icon: Icons.receipt_long_outlined, title: AppStrings.noTransactionsYet),
                      ),
                    for (var i = 0; i < entries.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSizes.sm),
                        child: FadeSlideIn(
                          key: ValueKey(entries[i].id),
                          index: i + 3,
                          child: SupplierTransactionTile(
                            entry: entries[i],
                            onTap: () => _deleteEntry(context, ref, entries[i]),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SupplierProfileCard extends StatelessWidget {
  final SupplierModel supplier;
  final VoidCallback? onCall;

  const _SupplierProfileCard({required this.supplier, this.onCall});

  @override
  Widget build(BuildContext context) {
    final s = supplier;
    return AppCard(
      child: Row(
        children: [
          AvatarCircle(name: s.name, size: AppSizes.avatarLg),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name, style: AppTextStyles.titleBold.copyWith(fontSize: AppSizes.fontXl)),
                if (s.company.isNotEmpty) Text(s.company, style: AppTextStyles.bodySecondary),
                if (s.phone.isNotEmpty) Text(s.phone, style: AppTextStyles.caption),
                if (s.address.isNotEmpty) Text(s.address, style: AppTextStyles.caption),
                if (s.note.isNotEmpty) Text(s.note, style: AppTextStyles.caption),
                const SizedBox(height: AppSizes.xs),
                SupplierBalancePill(supplier: s),
              ],
            ),
          ),
          if (onCall != null)
            CircleIconButton(
              icon: Icons.call_rounded,
              background: AppColors.successSoft,
              iconColor: AppColors.success,
              onTap: onCall,
              tooltip: AppStrings.call,
            ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _ActionCard({required this.icon, required this.color, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: AppSizes.smd, horizontal: AppSizes.xs),
        child: Column(
          children: [
            IconBubble(icon: icon, color: color),
            const SizedBox(height: AppSizes.xs),
            Text(label, style: AppTextStyles.label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
