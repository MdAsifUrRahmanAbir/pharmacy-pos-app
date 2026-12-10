import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/access_guard.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/catalog.dart';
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
import '../../../common_models/expense_model.dart';
import '../../data/repositories/expenses_repository.dart';
import '../controllers/expenses_controller.dart';
import '../widgets/expense_form_sheet.dart';
import '../widgets/expense_tile.dart';

class ExpensesMobileView extends ConsumerWidget {
  const ExpensesMobileView({super.key});

  void _openForm(BuildContext context, WidgetRef ref, [ExpenseModel? expense]) {
    if (!AccessGuard.canManage(context, ref)) return;
    final repo = ref.read(expensesRepositoryProvider);
    CustomBottomSheet.show<bool>(
      context,
      title: expense == null ? AppStrings.newExpense : AppStrings.editExpense,
      child: ExpenseFormSheet(
        initial: expense,
        onSubmit: (e) => expense == null ? repo.addExpense(e) : repo.updateExpense(e),
      ),
    ).then((saved) {
      if (saved == true && context.mounted) {
        CustomSnackBar.success(context, expense == null ? AppStrings.expenseAdded : AppStrings.expenseUpdated);
      }
    });
  }

  Future<bool> _confirmDelete(BuildContext context, WidgetRef ref, ExpenseModel e) async {
    if (!AccessGuard.canManage(context, ref)) return false;
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.deleteExpenseTitle,
      message: '${e.title} · ${CurrencyFormatter.format(e.amount)}',
    );
    if (!ok) return false;
    try {
      await ref.read(expensesRepositoryProvider).deleteExpense(e.id);
      if (context.mounted) CustomSnackBar.success(context, AppStrings.expenseDeleted);
      // Return false: the live stream removes the row itself, so the
      // Dismissible never lingers in the tree after being dismissed.
      return false;
    } catch (err) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(err));
      return false;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(expensesFilterProvider);
    final ctrl = ref.read(expensesFilterProvider.notifier);
    final async = ref.watch(expensesInPeriodProvider);

    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(
            title: AppStrings.expenses,
            actions: [PillButton(label: AppStrings.add, icon: Icons.add_rounded, onTap: () => _openForm(context, ref))],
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
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(expensesInPeriodProvider)),
              data: (all) {
                final total = all.fold<double>(0, (s, e) => s + e.amount);
                final byCategory = <String, double>{};
                for (final e in all) {
                  byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amount;
                }
                final top = byCategory.entries.isEmpty
                    ? '-'
                    : (byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
                final categories = [AppStrings.all, ...byCategory.keys];
                final selectedCat = categories.contains(filter.category) ? filter.category : AppStrings.all;
                final visible =
                    selectedCat == AppStrings.all ? all : all.where((e) => e.category == selectedCat).toList();

                return ListView(
                  padding: const EdgeInsets.fromLTRB(AppSizes.mdl, 0, AppSizes.mdl, AppSizes.xl),
                  children: [
                    FadeSlideIn(
                      child: StatStripCard(
                        items: [
                          StatStripItem(
                            icon: Icons.account_balance_wallet_rounded,
                            iconColor: AppColors.accentWarm,
                            label: AppStrings.total,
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
                            label: AppStrings.topCategory,
                            value: top,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.md),
                    if (all.isNotEmpty)
                      PillChipBar(
                        options: categories,
                        selected: selectedCat,
                        onSelected: ctrl.setCategory,
                        padding: EdgeInsets.zero,
                        iconFor: (c) => c == AppStrings.all ? null : Catalog.iconForExpense(c),
                      ),
                    const SizedBox(height: AppSizes.md),
                    if (visible.isEmpty)
                      EmptyState(
                        icon: Icons.account_balance_wallet_outlined,
                        title: AppStrings.noExpensesTitle,
                        message: AppStrings.noExpensesMessage,
                        actionLabel: AppStrings.addExpense,
                        onAction: () => _openForm(context, ref),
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

  List<Widget> _buildGrouped(BuildContext context, WidgetRef ref, List<ExpenseModel> expenses) {
    final out = <Widget>[];
    DateTime? day;
    var index = 0;
    for (final e in expenses) {
      final d = DateFormatter.startOfDay(e.date);
      if (day == null || d != day) {
        day = d;
        final dayTotal = expenses
            .where((x) => DateFormatter.isSameDay(x.date, d))
            .fold<double>(0, (s, x) => s + x.amount);
        out.add(Padding(
          padding: EdgeInsets.only(top: out.isEmpty ? 0 : AppSizes.md, bottom: AppSizes.sm),
          child: Row(
            children: [
              Text(DateFormatter.relativeDay(d), style: AppTextStyles.label),
              const Spacer(),
              Text(CurrencyFormatter.format(dayTotal), style: AppTextStyles.caption),
            ],
          ),
        ));
      }
      out.add(Padding(
        padding: const EdgeInsets.only(bottom: AppSizes.sm),
        child: FadeSlideIn(
          key: ValueKey(e.id),
          index: index++,
          child: ExpenseTile(
            expense: e,
            onTap: () => _openForm(context, ref, e),
            confirmDelete: () => _confirmDelete(context, ref, e),
          ),
        ),
      ));
    }
    return out;
  }
}
