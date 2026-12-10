import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/search_field.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../../routes/route_names.dart';
import '../../../common_models/sale_model.dart';
import '../../../main_shell/presentation/controllers/main_shell_controller.dart';
import '../../data/repositories/sales_repository.dart';
import '../controllers/invoices_filter_controller.dart';
import '../widgets/invoice_tile.dart';

/// Invoices tab: every sale, grouped by day, searchable and filterable.
class InvoicesMobileView extends ConsumerWidget {
  const InvoicesMobileView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final salesAsync = ref.watch(recentSalesProvider);
    final filter = ref.watch(invoicesFilterProvider);
    final ctrl = ref.read(invoicesFilterProvider.notifier);

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          AppHeaderBar(title: AppStrings.invoices, count: salesAsync.value?.length ?? 0, showBack: false),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.mdl, 0, AppSizes.mdl, AppSizes.md),
            child: SearchField(hint: AppStrings.searchInvoicesHint, onChanged: ctrl.setQuery),
          ),
          PillChipBar(options: InvoicesFilter.options, selected: filter.status, onSelected: ctrl.setStatus),
          const SizedBox(height: AppSizes.md),
          Expanded(
            child: salesAsync.when(
              loading: () => const SkeletonList(),
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(recentSalesProvider)),
              data: (sales) {
                if (sales.isEmpty) {
                  return EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: AppStrings.noInvoicesTitle,
                    message: AppStrings.noInvoicesMessage,
                    actionLabel: AppStrings.newSale,
                    onAction: () => ref.read(mainShellControllerProvider.notifier).select(ShellTab.sell),
                  );
                }
                final visible = filter.apply(sales);
                if (visible.isEmpty) {
                  return const EmptyState(icon: Icons.search_off_rounded, title: AppStrings.noMatches);
                }
                final entries = _group(visible);
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(AppSizes.mdl, 0, AppSizes.mdl, AppSizes.xl),
                  itemCount: entries.length,
                  itemBuilder: (context, i) {
                    final e = entries[i];
                    if (e is _DayHeader) {
                      return Padding(
                        padding: EdgeInsets.only(top: i == 0 ? 0 : AppSizes.md, bottom: AppSizes.sm),
                        child: Row(
                          children: [
                            Text(e.label, style: AppTextStyles.label),
                            const Spacer(),
                            Text(CurrencyFormatter.format(e.total), style: AppTextStyles.caption),
                          ],
                        ),
                      );
                    }
                    final sale = (e as _SaleEntry).sale;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSizes.sm),
                      child: FadeSlideIn(
                        key: ValueKey(sale.id),
                        index: i,
                        child: InvoiceTile(
                          sale: sale,
                          onTap: () => context.push(RouteNames.invoiceDetail, extra: sale.id),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Interleaves day headers (with day totals) between invoices.
  List<Object> _group(List<SaleModel> sales) {
    final out = <Object>[];
    DateTime? currentDay;
    _DayHeader? header;
    for (final s in sales) {
      final day = DateFormatter.startOfDay(s.createdAt);
      if (currentDay == null || day != currentDay) {
        currentDay = day;
        header = _DayHeader(DateFormatter.relativeDay(day));
        out.add(header);
      }
      header!.total += s.total;
      out.add(_SaleEntry(s));
    }
    return out;
  }
}

class _DayHeader {
  final String label;
  double total = 0;
  _DayHeader(this.label);
}

class _SaleEntry {
  final SaleModel sale;
  const _SaleEntry(this.sale);
}
