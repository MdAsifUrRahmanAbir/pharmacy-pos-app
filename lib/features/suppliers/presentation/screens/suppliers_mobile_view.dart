import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/access_guard.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/pill_button.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/search_field.dart';
import '../../../../core/widgets/common/stat_strip_card.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../../routes/route_names.dart';
import '../../../common_models/supplier_model.dart';
import '../../data/repositories/suppliers_repository.dart';
import '../widgets/supplier_form_sheet.dart';
import '../widgets/supplier_picker_sheet.dart';
import '../widgets/supplier_tile.dart';

/// Suppliers list: what the shop owes in total, what it paid ahead, and
/// every supplier with their balance.
class SuppliersMobileView extends ConsumerStatefulWidget {
  const SuppliersMobileView({super.key});

  @override
  ConsumerState<SuppliersMobileView> createState() => _SuppliersMobileViewState();
}

class _SuppliersMobileViewState extends ConsumerState<SuppliersMobileView> {
  String _query = '';
  String _filter = AppStrings.all;

  static const _filters = [AppStrings.all, AppStrings.withDue, AppStrings.withAdvance];

  Future<void> _add() async {
    if (!AccessGuard.canManage(context, ref)) return;
    final created = await CustomBottomSheet.show<SupplierModel>(
      context,
      title: AppStrings.newSupplier,
      child: SupplierFormSheet(
        onSubmit: (draft, openingDue) =>
            ref.read(suppliersRepositoryProvider).addSupplier(draft, openingDue: openingDue),
      ),
    );
    if (created != null && mounted) CustomSnackBar.success(context, AppStrings.supplierAdded);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(suppliersStreamProvider);

    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(
            title: AppStrings.suppliers,
            count: async.value?.length ?? 0,
            actions: [PillButton(label: AppStrings.add, icon: Icons.add_rounded, onTap: _add)],
          ),
          Expanded(
            child: async.when(
              loading: () => const SkeletonList(),
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(suppliersStreamProvider)),
              data: (suppliers) {
                if (suppliers.isEmpty) {
                  return EmptyState(
                    icon: Icons.local_shipping_outlined,
                    title: AppStrings.noSuppliersTitle,
                    message: AppStrings.noSuppliersMessage,
                    actionLabel: AppStrings.addSupplier,
                    onAction: _add,
                  );
                }
                final totalDue = suppliers.fold<double>(0, (s, x) => s + x.due);
                final totalAdvance = suppliers.fold<double>(0, (s, x) => s + x.advance);
                final q = _query.toLowerCase();
                final visible = suppliers.where((s) {
                  if (_filter == AppStrings.withDue && !s.hasDue) return false;
                  if (_filter == AppStrings.withAdvance && !s.hasAdvance) return false;
                  return matchesSupplier(s, q);
                }).toList();

                return ListView(
                  padding: const EdgeInsets.fromLTRB(AppSizes.mdl, 0, AppSizes.mdl, AppSizes.xl),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    FadeSlideIn(
                      child: StatStripCard(
                        items: [
                          StatStripItem(
                            icon: Icons.local_shipping_rounded,
                            iconColor: AppColors.accentSky,
                            label: AppStrings.suppliers,
                            value: '${suppliers.length}',
                          ),
                          StatStripItem(
                            icon: Icons.schedule_rounded,
                            iconColor: AppColors.accentWarm,
                            label: AppStrings.due,
                            value: CurrencyFormatter.compact(totalDue),
                          ),
                          StatStripItem(
                            icon: Icons.savings_rounded,
                            iconColor: AppColors.accentLime,
                            label: AppStrings.advance,
                            value: CurrencyFormatter.compact(totalAdvance),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.md),
                    SearchField(
                      hint: AppStrings.searchSuppliersHint,
                      onChanged: (v) => setState(() => _query = v.trim()),
                    ),
                    const SizedBox(height: AppSizes.md),
                    PillChipBar(
                      options: _filters,
                      selected: _filter,
                      onSelected: (f) => setState(() => _filter = f),
                      padding: EdgeInsets.zero,
                    ),
                    const SizedBox(height: AppSizes.md),
                    if (visible.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: AppSizes.xl),
                        child: EmptyState(icon: Icons.search_off_rounded, title: AppStrings.noMatches),
                      ),
                    for (var i = 0; i < visible.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSizes.sm),
                        child: FadeSlideIn(
                          key: ValueKey(visible[i].id),
                          index: i,
                          child: SupplierTile(
                            supplier: visible[i],
                            onTap: () => context.push(RouteNames.supplierDetail, extra: visible[i].id),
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
