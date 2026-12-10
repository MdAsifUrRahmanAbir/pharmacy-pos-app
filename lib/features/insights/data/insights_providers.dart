import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/auth_session_controller.dart';
import '../../../core/utils/server_clock.dart';
import '../../common_models/customer_model.dart';
import '../../common_models/expense_model.dart';
import '../../common_models/product_model.dart';
import '../../common_models/sale_model.dart';
import '../../common_models/stock_loss_model.dart';
import '../../customers/data/repositories/customers_repository.dart';
import '../../expenses/data/repositories/expenses_repository.dart';
import '../../invoices/data/repositories/sales_repository.dart';
import '../../products/data/repositories/products_repository.dart';
import '../../stock_losses/data/repositories/stock_losses_repository.dart';
import '../domain/insights_engine.dart';

// Read-only: these only use the existing repositories' queries — no new
// collection, field or index, and nothing is ever written.

DateTime _windowStart(int days) {
  final n = ServerClock.now();
  return DateTime(n.year, n.month, n.day - days);
}

DateTime _tomorrow() {
  final n = ServerClock.now();
  return DateTime(n.year, n.month, n.day + 1);
}

final _insightSalesProvider = StreamProvider.autoDispose<List<SaleModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref
      .watch(salesRepositoryProvider)
      .watchSalesBetween(_windowStart(InsightsConfig.salesWindowDays), _tomorrow());
});

final _insightExpensesProvider = StreamProvider.autoDispose<List<ExpenseModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref
      .watch(expensesRepositoryProvider)
      .watchExpensesBetween(_windowStart(InsightsConfig.leakDays), _tomorrow());
});

final _insightLossesProvider = StreamProvider.autoDispose<List<StockLossModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref
      .watch(stockLossesRepositoryProvider)
      .watchBetween(_windowStart(InsightsConfig.salesWindowDays), _tomorrow());
});

/// The Smart insights report, recomputed live as data changes.
final insightsReportProvider = Provider.autoDispose<AsyncValue<InsightsReport>>((ref) {
  final sales = ref.watch(_insightSalesProvider);
  final products = ref.watch(productsStreamProvider);
  final customers = ref.watch(customersStreamProvider);
  // Expenses and damage & waste only feed the profit-leak figures, so a slow
  // or failed stream never blocks the rest.
  final expenses = ref.watch(_insightExpensesProvider).value ?? const <ExpenseModel>[];
  final losses = ref.watch(_insightLossesProvider).value ?? const <StockLossModel>[];

  for (final a in [sales, products, customers]) {
    if (a.hasError) return AsyncValue.error(a.error!, a.stackTrace ?? StackTrace.current);
  }
  if (!sales.hasValue || !products.hasValue || !customers.hasValue) return const AsyncValue.loading();
  return AsyncValue.data(InsightsEngine.compute(
    sales: sales.requireValue,
    products: products.requireValue,
    customers: customers.value ?? const <CustomerModel>[],
    expenses: expenses,
    losses: losses,
    now: ServerClock.now(),
  ));
});

/// "Often bought together" for checkout, from the latest invoices the app
/// already keeps loaded for the Invoices tab — no extra reads.
final basketStatsProvider = Provider<BasketStats>((ref) {
  final sales = ref.watch(recentSalesProvider).value;
  if (sales == null || sales.isEmpty) return BasketStats.empty;
  return BasketStats.fromSales(sales);
});

/// Family key for [cartSuggestionsProvider]: the cart's product ids,
/// sorted and joined (a Set isn't compared by value).
String cartKey(Iterable<String> productIds) =>
    (productIds.where((id) => id.isNotEmpty).toSet().toList()..sort()).join(',');

/// Up to 3 in-stock products often bought with what is in the cart.
/// [key] = [cartKey] of the cart's product ids.
final cartSuggestionsProvider = Provider.family<List<ProductModel>, String>((ref, key) {
  if (key.isEmpty) return const [];
  final cartIds = key.split(',').toSet();
  final stats = ref.watch(basketStatsProvider);
  final ids = stats.suggestFor(cartIds, limit: 6);
  if (ids.isEmpty) return const [];
  final byId = {for (final p in ref.watch(productsStreamProvider).value ?? const <ProductModel>[]) p.id: p};
  return [
    for (final id in ids)
      if (byId[id] case final p? when !p.isOutOfStock) p,
  ].take(3).toList();
});
