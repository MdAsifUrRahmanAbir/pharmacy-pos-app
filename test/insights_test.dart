import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_pos/core/constants/payment_method.dart';
import 'package:pharmacy_pos/features/common_models/customer_model.dart';
import 'package:pharmacy_pos/features/common_models/expense_model.dart';
import 'package:pharmacy_pos/features/common_models/product_model.dart';
import 'package:pharmacy_pos/features/common_models/sale_model.dart';
import 'package:pharmacy_pos/features/common_models/stock_batch.dart';
import 'package:pharmacy_pos/features/common_models/stock_loss_model.dart';
import 'package:pharmacy_pos/features/insights/domain/insights_engine.dart';

// Lots use the real clock for "expired", so the tests do too.
final _now = DateTime.now();
DateTime _daysAgo(int d, [int hour = 12]) => DateTime(_now.year, _now.month, _now.day - d, hour);
DateTime _inDays(int d) => DateTime(_now.year, _now.month, _now.day + d);
final _old = _daysAgo(200);

ProductModel _p(
  String id, {
  double price = 100,
  double cost = 80,
  double stock = 10,
  double lowStockAlert = 0,
  List<StockBatch> batches = const [],
  DateTime? createdAt,
}) =>
    ProductModel(
      id: id,
      name: id.toUpperCase(),
      category: '',
      barcode: '',
      unit: 'pcs',
      price: price,
      cost: cost,
      stock: stock,
      lowStockAlert: lowStockAlert,
      trackStock: true,
      batches: batches,
      createdAt: createdAt ?? _old,
      updatedAt: _old,
    );

SaleModel _sale(
  DateTime at,
  List<(String id, double qty)> lines, {
  double price = 100,
  double cost = 80,
  double discount = 0,
  double due = 0,
  String customerId = '',
  String employee = '',
}) {
  final items = [
    for (final (id, q) in lines)
      SaleItem(productId: id, name: id.toUpperCase(), price: price, cost: cost, qty: q, unit: 'pcs'),
  ];
  final subtotal = items.fold<double>(0, (s, i) => s + i.total);
  final total = subtotal - discount;
  return SaleModel(
    id: 's${at.millisecondsSinceEpoch}${lines.first.$1}',
    invoiceNo: '',
    items: items,
    subtotal: subtotal,
    discount: discount,
    total: total,
    paid: total - due,
    due: due,
    change: 0,
    paymentMethod: due > 0 ? PaymentMethod.credit : PaymentMethod.cash,
    customerId: customerId,
    customerName: '',
    customerPhone: '',
    employeeId: employee,
    employeeName: employee,
    note: '',
    createdAt: at,
  );
}

CustomerModel _c(String id, {double due = 0, int visits = 0, DateTime? last, DateTime? created, double spent = 0}) =>
    CustomerModel(
      id: id,
      name: id,
      phone: '01700000000',
      totalDue: due,
      visits: visits,
      lastPurchaseAt: last,
      totalSpent: spent,
      createdAt: created ?? _old,
    );

void main() {
  group('reorder (#1)', () {
    test('2 a day with 5 left → reorder enough for 14 days', () {
      final sales = [for (var d = 1; d <= 28; d++) _sale(_daysAgo(d), [('a', 2)])];
      final rates = InsightsEngine.productRates(sales: sales, products: [_p('a', stock: 5)], now: _now);
      expect(rates['a']!.rate, closeTo(2, 0.001));
      final r = InsightsEngine.reorder(products: [_p('a', stock: 5), _p('b', stock: 500)], rates: rates);
      expect(r.single.product.id, 'a');
      expect(r.single.daysLeft, closeTo(2.5, 0.01));
      expect(r.single.suggestQty, 23); // 2 × 14 − 5
    });

    test('products that are not selling are not reordered', () {
      final r = InsightsEngine.reorder(
        products: [_p('a', stock: 0)],
        rates: InsightsEngine.productRates(sales: const [], products: [_p('a', stock: 0)], now: _now),
      );
      expect(r, isEmpty);
    });
  });

  group('expiry (#2)', () {
    test('a lot that cannot sell out before expiry gets a discount; expired stock is flagged', () {
      final p = _p('milk', stock: 25, batches: [
        StockBatch(id: 'x', qty: 5, expiryDate: _daysAgo(2), receivedAt: _old),
        StockBatch(id: 'soon', qty: 20, expiryDate: _inDays(4), receivedAt: _old),
      ]);
      final sales = [for (var d = 1; d <= 28; d++) _sale(_daysAgo(d), [('milk', 1)])];
      final rates = InsightsEngine.productRates(sales: sales, products: [p], now: _now);
      final risks = InsightsEngine.expiryRisks(products: [p], rates: rates, now: _now);
      expect(risks.first.isExpired, isTrue);
      expect(risks.first.discountPct, isNull);
      final soon = risks.last;
      expect(soon.daysToExpiry, 4);
      expect(soon.unsoldQty, closeTo(15, 0.01)); // sells 1/day for 5 days
      expect(soon.discountPct, 20);
      expect(soon.valueAtRisk, closeTo(15 * 80, 0.01));
    });

    test('a lot that will sell out in time is not flagged', () {
      final p = _p('bread', stock: 3, batches: [StockBatch(id: 'b', qty: 3, expiryDate: _inDays(5), receivedAt: _old)]);
      final sales = [for (var d = 1; d <= 28; d++) _sale(_daysAgo(d), [('bread', 2)])];
      final rates = InsightsEngine.productRates(sales: sales, products: [p], now: _now);
      expect(InsightsEngine.expiryRisks(products: [p], rates: rates, now: _now), isEmpty);
    });
  });

  group('forecast (#3) and busy hours (#5)', () {
    test('weekday pattern drives tomorrow; busiest hour found', () {
      final sales = <SaleModel>[
        for (var d = 1; d <= 28; d++)
          _sale(
            _daysAgo(d, 19),
            [('a', 1)],
            price: _daysAgo(d).weekday == DateTime.friday ? 1000 : 100,
          ),
        _sale(_daysAgo(3, 9), [('a', 1)], price: 10),
      ];
      final f = InsightsEngine.forecast(sales: sales, now: _now);
      expect(f.hasEnoughData, isTrue);
      expect(f.tomorrowAmount, f.tomorrow.weekday == DateTime.friday ? closeTo(1000, 0.01) : lessThan(200));
      expect(f.next7Days, greaterThan(1500));

      final p = InsightsEngine.peakTimes(sales: sales, now: _now);
      expect(p.topHours.first, 19);
      expect(p.bestWeekday, DateTime.friday);
    });

    test('a brand-new shop does not get a forecast', () {
      final f = InsightsEngine.forecast(sales: [_sale(_daysAgo(1), [('a', 1)])], now: _now);
      expect(f.hasEnoughData, isFalse);
    });
  });

  group('slow stock (#4)', () {
    test('no sale in 30 days = dead; new products are left alone', () {
      final sales = [_sale(_daysAgo(40), [('dusty', 1)]), for (var d = 1; d <= 20; d++) _sale(_daysAgo(d), [('fast', 1)])];
      final products = [
        _p('dusty', stock: 10, cost: 50),
        _p('fast', stock: 10),
        _p('brandnew', stock: 10, createdAt: _daysAgo(5)),
      ];
      final rates = InsightsEngine.productRates(sales: sales, products: products, now: _now);
      final slow = InsightsEngine.slowStock(products: products, rates: rates, now: _now);
      expect(slow.single.product.id, 'dusty');
      expect(slow.single.isDead, isTrue);
      expect(slow.single.tiedValue, 500);
    });
  });

  group('bought together (#6)', () {
    test('pairs and checkout suggestions', () {
      final sales = [
        for (var i = 0; i < 4; i++) _sale(_daysAgo(i + 1), [('tea', 1), ('biscuit', 1)]),
        _sale(_daysAgo(6), [('tea', 1)]),
        _sale(_daysAgo(7), [('soap', 1), ('tea', 1)]), // once = chance
      ];
      final stats = BasketStats.fromSales(sales);
      final pairs = stats.topPairs();
      expect(pairs.single.together, 4);
      expect({pairs.single.aId, pairs.single.bId}, {'tea', 'biscuit'});
      expect(stats.suggestFor({'tea'}), ['biscuit']);
      expect(stats.suggestFor({'tea', 'biscuit'}), isEmpty);
      expect(stats.suggestFor({'soap'}), isEmpty);
    });
  });

  group('customers (#7, #8)', () {
    test('old dues are high risk, recent ones low', () {
      final sales = [
        _sale(_daysAgo(40), [('a', 1)], due: 100, customerId: 'old'),
        _sale(_daysAgo(2), [('a', 1)], due: 100, customerId: 'new'),
      ];
      final risks = InsightsEngine.dueRisks(
        customers: [_c('new', due: 100), _c('old', due: 100), _c('ancient', due: 300), _c('clear')],
        sales: sales,
        now: _now,
      );
      expect(risks.map((r) => r.customer.id), ['ancient', 'old', 'new']);
      expect(risks.first.oldestDueDays, isNull); // older than the window
      expect(risks.last.level, RiskLevel.low);
    });

    test('a weekly regular gone for 6 weeks is lapsed; a monthly one at 5 weeks is not', () {
      final lapsed = InsightsEngine.lapsedCustomers(
        customers: [
          _c('weekly', visits: 10, created: _daysAgo(105), last: _daysAgo(42)),
          _c('monthly', visits: 4, created: _daysAgo(125), last: _daysAgo(35)),
          _c('once', visits: 1, last: _daysAgo(90)),
        ],
        now: _now,
      );
      expect(lapsed.single.customer.id, 'weekly');
      expect(lapsed.single.usualGapDays, 7);
    });
  });

  group('unusual activity (#9), margins (#10), leaks (#11)', () {
    test('discount outlier, below-cost sales and a damage spike are flagged', () {
      final sales = [
        for (var i = 0; i < 6; i++) _sale(_daysAgo(i + 1), [('a', 10)], discount: 200, employee: 'Karim'),
        for (var i = 0; i < 6; i++) _sale(_daysAgo(i + 1), [('a', 10)], employee: 'Rahim'),
        _sale(_daysAgo(1), [('a', 2)], price: 70, cost: 80, employee: 'Rahim'),
      ];
      final losses = [
        for (var i = 0; i < 3; i++)
          StockLossModel(
            id: 'l$i',
            productId: 'a',
            productName: 'A',
            unit: 'pcs',
            qty: 5,
            unitCost: 80,
            reason: StockLossReason.damaged,
            employeeName: 'Rahim',
            createdAt: _daysAgo(i + 1),
          ),
      ];
      final a = InsightsEngine.anomalies(sales: sales, losses: losses, now: _now);
      final kinds = {for (final x in a) x.kind: x};
      expect(kinds[AnomalyKind.highDiscount]!.who, 'Karim');
      expect(kinds[AnomalyKind.belowCostSale]!.amount, 20);
      expect(kinds[AnomalyKind.lossSpike]!.amount, 1200);
    });

    test('price check and profit leaks', () {
      final products = [_p('loss', price: 90, cost: 100), _p('thin', price: 100, cost: 97), _p('ok')];
      final alerts = InsightsEngine.marginAlerts(products);
      expect(alerts.map((m) => m.product.id), ['loss', 'thin']);
      expect(alerts.first.belowCost, isTrue);

      final leaks = InsightsEngine.profitLeaks(
        sales: [_sale(_daysAgo(1), [('ok', 10)], discount: 50), _sale(_daysAgo(45), [('ok', 10)])],
        products: products,
        expenses: [
          ExpenseModel(
            id: 'e',
            title: 'Rent',
            category: 'Rent',
            amount: 30,
            note: '',
            paymentMethod: PaymentMethod.cash,
            date: _daysAgo(3),
            createdAt: _daysAgo(3),
          ),
        ],
        losses: const [],
        deadStockValue: 0,
        now: _now,
      );
      expect(leaks.itemProfit, 200); // only the sale inside 30 days
      expect(leaks.discounts, 50);
      expect(leaks.netProfit, 120);
      expect(leaks.shareOf(leaks.discounts), 25);
    });
  });

  test('the whole report computes from empty data without errors', () {
    final r = InsightsEngine.compute(
      sales: const [],
      products: const [],
      customers: const [],
      expenses: const [],
      losses: const [],
      now: _now,
    );
    expect(r.reorder, isEmpty);
    expect(r.forecast.hasEnoughData, isFalse);
    expect(r.peaks.hasData, isFalse);
    expect(r.leaks.netProfit, 0);
  });
}
