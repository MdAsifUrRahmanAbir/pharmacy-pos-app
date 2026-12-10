import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/session/access_guard.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/circle_icon_button.dart';
import '../../../../core/widgets/common/section_header.dart';
import '../../../../core/widgets/common/stat_strip_card.dart';
import '../../../../core/widgets/utility/confirm_dialog.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../../routes/route_names.dart';
import '../../../common_models/customer_model.dart';
import '../../../invoices/presentation/widgets/invoice_tile.dart';
import '../../data/repositories/customers_repository.dart';
import '../widgets/customer_form_sheet.dart';
import '../widgets/customer_profile_card.dart';

class CustomerDetailMobileView extends ConsumerWidget {
  final String customerId;

  const CustomerDetailMobileView({super.key, required this.customerId});

  void _edit(BuildContext context, WidgetRef ref, CustomerModel c) {
    // Cashiers / staff can add customers but not edit them.
    if (!AccessGuard.canManage(context, ref)) return;
    CustomBottomSheet.show<CustomerModel>(
      context,
      title: AppStrings.editCustomer,
      child: CustomerFormSheet(
        initial: c,
        onSubmit: (draft) async {
          await ref.read(customersRepositoryProvider).updateCustomer(draft);
          return draft;
        },
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, CustomerModel c) async {
    if (!AccessGuard.canManage(context, ref)) return;
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.deleteCustomerTitle,
      message: AppStrings.deleteCustomerMessage,
    );
    if (!ok) return;
    try {
      await ref.read(customersRepositoryProvider).deleteCustomer(c.id);
      if (!context.mounted) return;
      CustomSnackBar.success(context, AppStrings.customerDeleted);
      context.pop();
    } catch (e) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  Future<void> _call(BuildContext context, String phone) async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: phone));
    if (!ok && context.mounted) CustomSnackBar.error(context, AppStrings.errCannotCall);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customerAsync = ref.watch(customerProvider(customerId));
    final salesAsync = ref.watch(customerSalesProvider(customerId));
    final customer = customerAsync.value;

    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(
            title: AppStrings.customer,
            actions: [
              if (customer != null) ...[
                CircleIconButton(icon: Icons.edit_outlined, onTap: () => _edit(context, ref, customer)),
                CircleIconButton(
                  icon: Icons.delete_outline_rounded,
                  iconColor: AppColors.error,
                  onTap: () => _delete(context, ref, customer),
                ),
              ],
            ],
          ),
          Expanded(
            child: customerAsync.when(
              loading: () => const SkeletonList(count: 3, itemHeight: 110),
              error: (e, _) => ErrorState(error: e),
              data: (c) {
                if (c == null) {
                  return const EmptyState(icon: Icons.person_off_outlined, title: AppStrings.customerNotFound);
                }
                final sales = salesAsync.value ?? const [];
                return ListView(
                  padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.xs, AppSizes.mdl, AppSizes.xl),
                  children: [
                    FadeSlideIn(child: CustomerProfileCard(customer: c, onCall: () => _call(context, c.phone))),
                    const SizedBox(height: AppSizes.smd),
                    FadeSlideIn(
                      index: 1,
                      child: StatStripCard(
                        items: [
                          StatStripItem(
                            icon: Icons.shopping_bag_rounded,
                            iconColor: AppColors.accentLime,
                            label: AppStrings.spent,
                            value: CurrencyFormatter.compact(c.totalSpent),
                          ),
                          StatStripItem(
                            icon: Icons.schedule_rounded,
                            iconColor: AppColors.accentWarm,
                            label: AppStrings.due,
                            value: CurrencyFormatter.compact(c.totalDue),
                          ),
                          StatStripItem(
                            icon: Icons.storefront_rounded,
                            iconColor: AppColors.accentSky,
                            label: AppStrings.visits,
                            value: '${c.visits}',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.lg),
                    SectionHeader(title: AppStrings.purchaseHistory, count: sales.length),
                    const SizedBox(height: AppSizes.smd),
                    if (salesAsync.isLoading && sales.isEmpty)
                      const SkeletonBox(height: 72)
                    else if (sales.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSizes.lg),
                        child: EmptyState(icon: Icons.receipt_long_outlined, title: AppStrings.noPurchasesYet),
                      ),
                    for (var i = 0; i < sales.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSizes.sm),
                        child: FadeSlideIn(
                          index: i + 2,
                          child: InvoiceTile(
                            sale: sales[i],
                            showDate: true,
                            onTap: () => context.push(RouteNames.invoiceDetail, extra: sales[i].id),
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
