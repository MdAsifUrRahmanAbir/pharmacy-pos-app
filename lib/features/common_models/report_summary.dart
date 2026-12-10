import '../../core/constants/payment_method.dart';
import '../../core/utils/date_formatter.dart';
import 'expense_model.dart';
import 'sale_model.dart';
import 'stock_loss_model.dart';

class TopProduct {
  final String name;
  final double qty;
  final double revenue;
  const TopProduct(this.name, this.qty, this.revenue);
}

class DailyTotal {
  final DateTime day;
  final double sales;
  const DailyTotal(this.day, this.sales);
}

/// Everything the dashboard and the sales report show, computed on the
/// device from the raw sales + expenses in a date range.
class ReportSummary {
  final DateTime start;
  final DateTime end; // exclusive
  final double totalSales;
  final int orders;
  final double grossProfit;
  final double discounts;
  final double vat;
  final double expenses;
  final double collected;
  final double dueOutstanding;
  final double itemsSold;

  /// Sales split by payment method name ("Cash", "bKash", "Due"…), split
  /// payments shared out, change taken off the cash. Adds up to
  /// [totalSales].
  final Map<String, double> byPayment;

  /// The kind of each [byPayment] name (for its icon).
  final Map<String, PaymentMethod> paymentTypes;

  /// Purchase value of damaged / expired / wasted / lost stock.
  final double stockLoss;
  final Map<String, double> expensesByCategory;
  final List<TopProduct> topProducts;
  final List<DailyTotal> daily;

  const ReportSummary({
    required this.start,
    required this.end,
    required this.totalSales,
    required this.orders,
    required this.grossProfit,
    required this.discounts,
    this.vat = 0,
    required this.expenses,
    required this.collected,
    required this.dueOutstanding,
    required this.itemsSold,
    required this.byPayment,
    this.paymentTypes = const {},
    this.stockLoss = 0,
    required this.expensesByCategory,
    required this.topProducts,
    required this.daily,
  });

  double get avgOrder => orders == 0 ? 0 : totalSales / orders;
  double get netProfit => grossProfit - expenses - stockLoss;

  factory ReportSummary.compute({
    required List<SaleModel> sales,
    required List<ExpenseModel> expenseList,
    List<StockLossModel> losses = const [],
    required DateTime start,
    required DateTime end,
  }) {
    var total = 0.0, profit = 0.0, discounts = 0.0, vat = 0.0, collected = 0.0, due = 0.0, items = 0.0;
    final byPayment = <String, double>{};
    final paymentTypes = <String, PaymentMethod>{};
    final productAgg = <String, TopProduct>{};
    final dailyMap = <DateTime, double>{};

    for (final s in sales) {
      total += s.total;
      profit += s.profit;
      discounts += s.discount;
      vat += s.vat;
      collected += s.paid; // already capped at the total
      due += s.due;
      items += s.itemCount;
      for (final share in s.paymentShares) {
        byPayment[share.name] = (byPayment[share.name] ?? 0) + share.amount;
        paymentTypes[share.name] ??= share.type;
      }
      final day = DateFormatter.startOfDay(s.createdAt);
      dailyMap[day] = (dailyMap[day] ?? 0) + s.total;
      for (final i in s.items) {
        final key = i.isCustom ? 'custom:${i.name.toLowerCase()}' : i.productId;
        final prev = productAgg[key];
        productAgg[key] = TopProduct(i.name, (prev?.qty ?? 0) + i.qty, (prev?.revenue ?? 0) + i.total);
      }
    }

    var expenseTotal = 0.0;
    final byCategory = <String, double>{};
    for (final e in expenseList) {
      expenseTotal += e.amount;
      byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amount;
    }

    final lossTotal = losses.fold<double>(0, (s, l) => s + l.value);

    final top = productAgg.values.toList()..sort((a, b) => b.revenue.compareTo(a.revenue));
    final days = DateFormatter.daysBetween(start, end);
    return ReportSummary(
      start: start,
      end: end,
      totalSales: total,
      orders: sales.length,
      grossProfit: profit,
      discounts: discounts,
      vat: vat,
      expenses: expenseTotal,
      collected: collected,
      dueOutstanding: due,
      itemsSold: items,
      byPayment: byPayment,
      paymentTypes: paymentTypes,
      stockLoss: lossTotal,
      expensesByCategory: byCategory,
      topProducts: top.take(5).toList(),
      daily: [for (final d in days) DailyTotal(d, dailyMap[d] ?? 0)],
    );
  }
}
