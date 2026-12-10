import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../common_models/expense_model.dart';
import '../../../common_models/report_summary.dart';
import '../../../common_models/sale_model.dart';
import '../../../customers/data/repositories/customers_repository.dart';
import '../../../expenses/data/repositories/expenses_repository.dart';
import '../../../invoices/data/repositories/sales_repository.dart';
import '../../../products/data/repositories/products_repository.dart';
import '../states/dashboard_data.dart';

/// Emits today's date now and again whenever the day changes, so "today"
/// figures roll over at midnight while the app stays open.
final currentDayProvider = StreamProvider<DateTime>((ref) async* {
  var day = DateFormatter.startOfDay(DateTime.now());
  yield day;
  await for (final _ in Stream<void>.periodic(const Duration(minutes: 1))) {
    final now = DateFormatter.startOfDay(DateTime.now());
    if (now != day) {
      day = now;
      yield day;
    }
  }
});

/// Last 7 days of sales (today included).
final _weekSalesProvider = StreamProvider<List<SaleModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  final today = ref.watch(currentDayProvider).value ?? DateFormatter.startOfDay(DateTime.now());
  final start = DateTime(today.year, today.month, today.day - 6);
  return ref.watch(salesRepositoryProvider).watchSalesBetween(start, DateFormatter.nextDay(today));
});

final _todayExpensesProvider = StreamProvider<List<ExpenseModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  final today = ref.watch(currentDayProvider).value ?? DateFormatter.startOfDay(DateTime.now());
  return ref.watch(expensesRepositoryProvider).watchExpensesBetween(today, DateFormatter.nextDay(today));
});

/// Everything the home screen shows, combined from live streams.
final dashboardProvider = Provider<AsyncValue<DashboardData>>((ref) {
  final today = ref.watch(currentDayProvider).value ?? DateFormatter.startOfDay(DateTime.now());
  final week = ref.watch(_weekSalesProvider);
  final expenses = ref.watch(_todayExpensesProvider);
  final products = ref.watch(productsStreamProvider);
  final customers = ref.watch(customersStreamProvider);
  final recent = ref.watch(recentSalesProvider);

  for (final a in [week, expenses, products, customers, recent]) {
    if (a.hasError) return AsyncValue.error(a.error!, a.stackTrace ?? StackTrace.current);
  }
  final weekSales = week.value;
  final todayExpenses = expenses.value;
  final productList = products.value;
  final customerList = customers.value;
  if (weekSales == null || todayExpenses == null || productList == null || customerList == null) {
    return const AsyncValue.loading();
  }

  final tomorrow = DateFormatter.nextDay(today);
  final todaySales = weekSales.where((s) => !s.createdAt.isBefore(today)).toList();
  final weekStart = DateTime(today.year, today.month, today.day - 6);

  return AsyncValue.data(DashboardData(
    today: ReportSummary.compute(sales: todaySales, expenseList: todayExpenses, start: today, end: tomorrow),
    week: ReportSummary.compute(sales: weekSales, expenseList: const [], start: weekStart, end: tomorrow).daily,
    recentSales: (recent.value ?? const <SaleModel>[]).take(5).toList(),
    productCount: productList.length,
    lowStock: productList.where((p) => p.isLowStock).toList()..sort((a, b) => a.sellableStock.compareTo(b.sellableStock)),
    customerCount: customerList.length,
    customersDue: customerList.fold<double>(0, (s, c) => s + c.totalDue),
  ));
});
