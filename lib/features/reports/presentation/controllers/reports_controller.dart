import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../common_models/expense_model.dart';
import '../../../common_models/report_summary.dart';
import '../../../common_models/sale_model.dart';
import '../../../common_models/stock_loss_model.dart';
import '../../../expenses/data/repositories/expenses_repository.dart';
import '../../../invoices/data/repositories/sales_repository.dart';
import '../../../stock_losses/data/repositories/stock_losses_repository.dart';
import '../states/report_range.dart';

class ReportsController extends Notifier<ReportRange> {
  @override
  ReportRange build() => ReportRange.forPreset(RangePreset.last7Days);

  void selectPreset(RangePreset preset) {
    if (preset == RangePreset.custom) return;
    state = ReportRange.forPreset(preset);
  }

  void setCustom(DateTime start, DateTime endInclusive) {
    state = ReportRange(
      preset: RangePreset.custom,
      start: DateFormatter.startOfDay(start),
      end: DateFormatter.nextDay(endInclusive),
    );
  }
}

final reportsControllerProvider =
    NotifierProvider.autoDispose<ReportsController, ReportRange>(ReportsController.new);

final _reportSalesProvider = StreamProvider.autoDispose<List<SaleModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  final r = ref.watch(reportsControllerProvider);
  return ref.watch(salesRepositoryProvider).watchSalesBetween(r.start, r.end);
});

final _reportExpensesProvider = StreamProvider.autoDispose<List<ExpenseModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  final r = ref.watch(reportsControllerProvider);
  return ref.watch(expensesRepositoryProvider).watchExpensesBetween(r.start, r.end);
});

final _reportLossesProvider = StreamProvider.autoDispose<List<StockLossModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  final r = ref.watch(reportsControllerProvider);
  return ref.watch(stockLossesRepositoryProvider).watchBetween(r.start, r.end);
});

/// Combined report for the selected range.
final reportSummaryProvider = Provider.autoDispose<AsyncValue<ReportSummary>>((ref) {
  final r = ref.watch(reportsControllerProvider);
  final sales = ref.watch(_reportSalesProvider);
  final expenses = ref.watch(_reportExpensesProvider);
  final losses = ref.watch(_reportLossesProvider);
  if (sales.hasError) return AsyncValue.error(sales.error!, sales.stackTrace ?? StackTrace.current);
  if (expenses.hasError) return AsyncValue.error(expenses.error!, expenses.stackTrace ?? StackTrace.current);
  final s = sales.value;
  final e = expenses.value;
  if (s == null || e == null) return const AsyncValue.loading();
  // Losses are an extra: a failed or slow stream never blocks the report.
  final l = losses.value ?? const <StockLossModel>[];
  return AsyncValue.data(ReportSummary.compute(sales: s, expenseList: e, losses: l, start: r.start, end: r.end));
});

extension RangePresetLabel on RangePreset {
  String get label => switch (this) {
        RangePreset.today => AppStrings.today,
        RangePreset.yesterday => AppStrings.yesterday,
        RangePreset.last7Days => AppStrings.last7Days,
        RangePreset.last30Days => AppStrings.last30Days,
        RangePreset.thisMonth => AppStrings.thisMonth,
        RangePreset.custom => AppStrings.custom,
      };
}
