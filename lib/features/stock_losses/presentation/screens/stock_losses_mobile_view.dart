import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/access_guard.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/pill_button.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/stat_strip_card.dart';
import '../../../../core/widgets/utility/confirm_dialog.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../common_models/product_model.dart';
import '../../../common_models/stock_loss_model.dart';
import '../../../expenses/presentation/controllers/expenses_controller.dart';
import '../../../products/data/repositories/products_repository.dart';
import '../../data/repositories/stock_losses_repository.dart';
import '../controllers/stock_losses_controller.dart';
import '../widgets/stock_loss_form_sheet.dart';
import '../widgets/stock_loss_tile.dart';

/// Damage & waste: what left the shelf without being sold, and what it
/// cost (at purchase price).
class StockLossesMobileView extends ConsumerWidget {
  const StockLossesMobileView({super.key});

  /// Opens the record form; also used by the Products tab.
  static Future<void> openForm(BuildContext context, WidgetRef ref, {ProductModel? product}) async {
    if (!AccessGuard.canManage(context, ref)) return;
    final saved = await CustomBottomSheet.show<bool>(
      context,
      title: AppStrings.newStockLoss,
      child: StockLossFormSheet(
        product: product,
        onSubmit: (p, qty, reason, note) => recordStockLoss(ref, product: p, qty: qty, reason: reason, note: note),
      ),
    );
    if (saved == true && context.mounted) CustomSnackBar.success(context, AppStrings.lossRecorded);
  }

  Future<bool> _confirmUndo(BuildContext context, WidgetRef ref, StockLossModel loss) async {
    if (!AccessGuard.canManage(context, ref)) return false;
    final products = ref.read(productsStreamProvider).value ?? const <ProductModel>[];
    final product = products.where((p) => p.id == loss.productId).firstOrNull;
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.undoLossTitle,
      message: product == null ? AppStrings.undoLossProductGone : AppStrings.undoLossMessage,
      confirmLabel: AppStrings.undo,
      destructive: false,
    );
    if (!ok) return false;
    try {
      await ref.read(stockLossesRepositoryProvider).undo(loss, product: product);
      if (context.mounted) CustomSnackBar.success(context, AppStrings.lossUndone);
    } catch (e) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
    }
    // The live stream removes the row itself.
    return false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(stockLossFilterProvider);
    final ctrl = ref.read(stockLossFilterProvider.notifier);
    final async = ref.watch(stockLossesInPeriodProvider);

    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(
            title: AppStrings.damageWaste,
            actions: [PillButton(label: AppStrings.add, icon: Icons.add_rounded, onTap: () => openForm(context, ref))],
          ),
          PillChipBar(
            options: [for (final p in ExpensePeriod.values) p.label],
            selected: filter.period.label,
            onSelected: (label) => ctrl.setPeriod(ExpensePeriod.values.firstWhere((p) => p.label == label)),
          ),
          const SizedBox(height: AppSizes.md),
          Expanded(
            child: async.when(
              loading: () => const SkeletonList(),
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(stockLossesInPeriodProvider)),
              data: (all) {
                final total = all.fold<double>(0, (s, l) => s + l.value);
                final byReason = <StockLossReason, double>{};
                for (final l in all) {
                  byReason[l.reason] = (byReason[l.reason] ?? 0) + l.value;
                }
                final top = byReason.entries.isEmpty
                    ? '-'
                    : (byReason.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key.label;
                final reasons = [
                  for (final r in StockLossReason.values)
                    if (byReason.containsKey(r)) r,
                ];
                final selected = reasons.contains(filter.reason) ? filter.reason : null;
                final visible = selected == null ? all : all.where((l) => l.reason == selected).toList();

                return ListView(
                  padding: const EdgeInsets.fromLTRB(AppSizes.mdl, 0, AppSizes.mdl, AppSizes.xl),
                  children: [
                    FadeSlideIn(
                      child: StatStripCard(
                        items: [
                          StatStripItem(
                            icon: Icons.broken_image_rounded,
                            iconColor: AppColors.accentWarm,
                            label: AppStrings.lossValue,
                            value: CurrencyFormatter.compact(total),
                          ),
                          StatStripItem(
                            icon: Icons.receipt_rounded,
                            iconColor: AppColors.accentSky,
                            label: AppStrings.entries,
                            value: '${all.length}',
                          ),
                          StatStripItem(
                            icon: Icons.trending_up_rounded,
                            iconColor: AppColors.accentLime,
                            label: AppStrings.topReason,
                            value: top,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.md),
                    if (reasons.length > 1)
                      PillChipBar(
                        options: [AppStrings.all, for (final r in reasons) r.label],
                        selected: selected?.label ?? AppStrings.all,
                        onSelected: (label) => ctrl.setReason(reasons.where((r) => r.label == label).firstOrNull),
                        padding: EdgeInsets.zero,
                      ),
                    const SizedBox(height: AppSizes.md),
                    if (visible.isEmpty)
                      EmptyState(
                        icon: Icons.broken_image_outlined,
                        title: AppStrings.noLossesTitle,
                        message: AppStrings.noLossesMessage,
                        actionLabel: AppStrings.recordLoss,
                        onAction: () => openForm(context, ref),
                      ),
                    ..._buildGrouped(context, ref, visible),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildGrouped(BuildContext context, WidgetRef ref, List<StockLossModel> losses) {
    final out = <Widget>[];
    DateTime? day;
    var index = 0;
    for (final l in losses) {
      final d = DateFormatter.startOfDay(l.createdAt);
      if (day == null || d != day) {
        day = d;
        final dayTotal = losses
            .where((x) => DateFormatter.isSameDay(x.createdAt, d))
            .fold<double>(0, (s, x) => s + x.value);
        out.add(
          Padding(
            padding: EdgeInsets.only(top: out.isEmpty ? 0 : AppSizes.md, bottom: AppSizes.sm),
            child: Row(
              children: [
                Text(DateFormatter.relativeDay(d), style: AppTextStyles.label),
                const Spacer(),
                Text(CurrencyFormatter.format(dayTotal), style: AppTextStyles.caption),
              ],
            ),
          ),
        );
      }
      out.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.sm),
          child: FadeSlideIn(
            key: ValueKey(l.id),
            index: index++,
            child: StockLossTile(loss: l, confirmUndo: () => _confirmUndo(context, ref, l)),
          ),
        ),
      );
    }
    return out;
  }
}
