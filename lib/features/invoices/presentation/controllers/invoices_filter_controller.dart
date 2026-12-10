import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../common_models/sale_model.dart';

/// Search + status filter for the Invoices tab. UI-only state.
class InvoicesFilter {
  final String query;
  final String status; // All | Today | Paid | Due

  const InvoicesFilter({this.query = '', this.status = AppStrings.all});

  static const List<String> options = [AppStrings.all, AppStrings.today, AppStrings.paid, AppStrings.due];

  InvoicesFilter copyWith({String? query, String? status}) =>
      InvoicesFilter(query: query ?? this.query, status: status ?? this.status);

  List<SaleModel> apply(List<SaleModel> sales) {
    final q = query.trim().toLowerCase();
    final now = DateTime.now();
    return sales.where((s) {
      final statusOk = switch (status) {
        AppStrings.today => DateFormatter.isSameDay(s.createdAt, now),
        AppStrings.paid => !s.hasDue,
        AppStrings.due => s.hasDue,
        _ => true,
      };
      if (!statusOk) return false;
      if (q.isEmpty) return true;
      return s.invoiceNo.toLowerCase().contains(q) ||
          s.customerName.toLowerCase().contains(q) ||
          s.customerPhone.contains(q);
    }).toList();
  }
}

class InvoicesFilterController extends Notifier<InvoicesFilter> {
  @override
  InvoicesFilter build() => const InvoicesFilter();

  void setQuery(String q) => state = state.copyWith(query: q);
  void setStatus(String s) => state = state.copyWith(status: s);
}

final invoicesFilterProvider =
    NotifierProvider<InvoicesFilterController, InvoicesFilter>(InvoicesFilterController.new);
