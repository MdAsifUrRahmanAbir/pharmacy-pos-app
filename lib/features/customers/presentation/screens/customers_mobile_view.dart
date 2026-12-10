import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/session/access_guard.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/pill_button.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/search_field.dart';
import '../../../../core/widgets/common/stat_strip_card.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../../routes/route_names.dart';
import '../../../common_models/customer_model.dart';
import '../../data/repositories/customers_repository.dart';
import '../widgets/customer_form_sheet.dart';
import '../widgets/customer_tile.dart';

class CustomersMobileView extends ConsumerStatefulWidget {
  const CustomersMobileView({super.key});

  @override
  ConsumerState<CustomersMobileView> createState() => _CustomersMobileViewState();
}

class _CustomersMobileViewState extends ConsumerState<CustomersMobileView> {
  String _query = '';
  String _filter = AppStrings.all;

  static const _filters = [AppStrings.all, AppStrings.withDue];

  Future<void> _add() async {
    if (!AccessGuard.canWrite(context, ref)) return;
    final created = await CustomBottomSheet.show<CustomerModel>(
      context,
      title: AppStrings.newCustomer,
      child: CustomerFormSheet(onSubmit: (d) => ref.read(customersRepositoryProvider).addCustomer(d)),
    );
    if (created != null && mounted) CustomSnackBar.success(context, AppStrings.customerAdded);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(customersStreamProvider);

    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(
            title: AppStrings.customers,
            count: async.value?.length ?? 0,
            actions: [PillButton(label: AppStrings.add, icon: Icons.add_rounded, onTap: _add)],
          ),
          Expanded(
            child: async.when(
              loading: () => const SkeletonList(),
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(customersStreamProvider)),
              data: (customers) {
                if (customers.isEmpty) {
                  return EmptyState(
                    icon: Icons.people_outline_rounded,
                    title: AppStrings.noCustomersTitle,
                    message: AppStrings.noCustomersMessage,
                    actionLabel: AppStrings.addCustomer,
                    onAction: _add,
                  );
                }
                final totalDue = customers.fold<double>(0, (s, c) => s + c.totalDue);
                final totalSpent = customers.fold<double>(0, (s, c) => s + c.totalSpent);
                final q = _query.toLowerCase();
                final visible = customers.where((c) {
                  if (_filter == AppStrings.withDue && !c.hasDue) return false;
                  return q.isEmpty || c.name.toLowerCase().contains(q) || c.phone.contains(q);
                }).toList();

                return ListView(
                  padding: const EdgeInsets.fromLTRB(AppSizes.mdl, 0, AppSizes.mdl, AppSizes.xl),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    FadeSlideIn(
                      child: StatStripCard(
                        items: [
                          StatStripItem(
                            icon: Icons.people_alt_rounded,
                            iconColor: AppColors.accentSky,
                            label: AppStrings.customers,
                            value: '${customers.length}',
                          ),
                          StatStripItem(
                            icon: Icons.shopping_bag_rounded,
                            iconColor: AppColors.accentLime,
                            label: AppStrings.spent,
                            value: CurrencyFormatter.compact(totalSpent),
                          ),
                          StatStripItem(
                            icon: Icons.schedule_rounded,
                            iconColor: AppColors.accentWarm,
                            label: AppStrings.due,
                            value: CurrencyFormatter.compact(totalDue),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.md),
                    SearchField(hint: AppStrings.searchCustomersHint, onChanged: (v) => setState(() => _query = v.trim())),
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
                          child: CustomerTile(
                            customer: visible[i],
                            onTap: () => context.push(RouteNames.customerDetail, extra: visible[i].id),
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
