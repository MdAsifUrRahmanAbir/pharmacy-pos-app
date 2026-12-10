import 'dart:math' as math;

import '../../common_models/customer_model.dart';
import '../../common_models/expense_model.dart';
import '../../common_models/product_model.dart';
import '../../common_models/sale_model.dart';
import '../../common_models/stock_loss_model.dart';

/// Smart insights — plain arithmetic on data the shop already has (sales,
/// products and their lots, customers, expenses, damage & waste). Runs on
/// the phone, works offline, writes nothing and costs nothing.
///
/// Everything here is pure Dart (no Firebase, no Flutter) so it can be
/// tested with fixed data and a fixed [now].
class InsightsConfig {
  InsightsConfig._();

  /// How far back sales are read (8 full weeks — enough for weekday
  /// patterns without reading the whole history).
  static const int salesWindowDays = 56;

  /// Selling speed is measured over this many days.
  static const int velocityDays = 28;

  /// Warn when stock covers fewer days than this.
  static const int reorderWithinDays = 7;

  /// A reorder should cover this many days of sales.
  static const int reorderCoverDays = 14;

  /// Lots expiring within this many days are checked.
  static const int expiryHorizonDays = 14;

  /// No sale for this long = dead stock.
  static const int deadStockDays = 30;

  /// Stock that lasts longer than this at the current speed = slow mover.
  static const int slowMoverCoverDays = 90;

  /// Profit-leak and margin figures cover this many days.
  static const int leakDays = 30;
}

// ---------------------------------------------------------------------------
// Results
// ---------------------------------------------------------------------------

/// #1 — product about to run out, with how much to order.
class ReorderItem {
  final ProductModel product;
  final double dailyRate;
  final double available;
  final double daysLeft;
  final double suggestQty;
  const ReorderItem({
    required this.product,
    required this.dailyRate,
    required this.available,
    required this.daysLeft,
    required this.suggestQty,
  });
}

/// #2 — a lot that will expire before it sells (or already has).
class ExpiryRisk {
  final ProductModel product;
  final DateTime expiryDate;
  final int daysToExpiry; // negative = expired
  final double lotQty;
  final double unsoldQty; // expected to be left at expiry
  final int? discountPct; // null when already expired (remove it)
  const ExpiryRisk({
    required this.product,
    required this.expiryDate,
    required this.daysToExpiry,
    required this.lotQty,
    required this.unsoldQty,
    required this.discountPct,
  });

  bool get isExpired => daysToExpiry < 0;
  double get valueAtRisk => unsoldQty * product.cost;
}

/// #3 — expected sales from the shop's own weekday pattern.
class SalesForecast {
  final DateTime tomorrow;
  final double tomorrowAmount;
  final double next7Days;
  final double last7Days;
  final double previous7Days;
  final int weeksOfData;
  const SalesForecast({
    required this.tomorrow,
    required this.tomorrowAmount,
    required this.next7Days,
    required this.last7Days,
    required this.previous7Days,
    required this.weeksOfData,
  });

  /// Needs two weeks of history to say anything useful.
  bool get hasEnoughData => weeksOfData >= 2;

  /// Last 7 days against the 7 before, in percent (null without a base).
  double? get changePct => previous7Days <= 0 ? null : (last7Days - previous7Days) / previous7Days * 100;
}

/// #4 — money sitting on the shelf.
class SlowStockItem {
  final ProductModel product;
  final double available;
  final double tiedValue; // at purchase price
  final int? lastSoldDaysAgo; // null = not sold in the whole window
  final double? daysOfCover; // null = not selling at all
  const SlowStockItem({
    required this.product,
    required this.available,
    required this.tiedValue,
    required this.lastSoldDaysAgo,
    required this.daysOfCover,
  });

  bool get isDead => daysOfCover == null || (lastSoldDaysAgo ?? 9999) >= InsightsConfig.deadStockDays;
}

/// #5 — when the shop is busy.
class PeakTimes {
  /// Sales amount per hour of the day (0–23), whole window.
  final List<double> byHour;

  /// Average sales per weekday (index 0 = Monday … 6 = Sunday).
  final List<double> avgByWeekday;
  final List<int> topHours; // busiest first, at most 3
  final int? bestWeekday; // DateTime.monday … DateTime.sunday
  final int? quietWeekday;
  const PeakTimes({
    required this.byHour,
    required this.avgByWeekday,
    required this.topHours,
    required this.bestWeekday,
    required this.quietWeekday,
  });

  bool get hasData => topHours.isNotEmpty;
}

/// #6 — two products that often sell on the same invoice.
class ProductPair {
  final String aId;
  final String aName;
  final String bId;
  final String bName;
  final int together; // invoices with both
  final double confidence; // of invoices with A, the share that also had B
  const ProductPair({
    required this.aId,
    required this.aName,
    required this.bId,
    required this.bName,
    required this.together,
    required this.confidence,
  });
}

/// #6 — basket statistics; also used at checkout.
class BasketStats {
  final Map<String, int> invoicesWith;
  final Map<String, Map<String, int>> pairs;
  final Map<String, String> names;

  /// Pairs seen fewer times than this are ignored (chance).
  static const int minTogether = 2;

  /// "Of the invoices with A, at least this share also had B."
  static const double minConfidence = 0.2;

  const BasketStats({required this.invoicesWith, required this.pairs, required this.names});

  static const empty = BasketStats(invoicesWith: {}, pairs: {}, names: {});

  factory BasketStats.fromSales(Iterable<SaleModel> sales) {
    final withCount = <String, int>{};
    final pairs = <String, Map<String, int>>{};
    final names = <String, String>{};
    for (final s in sales) {
      final ids = <String>{};
      for (final i in s.items) {
        if (i.isCustom) continue;
        ids.add(i.productId);
        names[i.productId] = i.name;
      }
      for (final a in ids) {
        withCount[a] = (withCount[a] ?? 0) + 1;
        for (final b in ids) {
          if (a == b) continue;
          final m = pairs.putIfAbsent(a, () => <String, int>{});
          m[b] = (m[b] ?? 0) + 1;
        }
      }
    }
    return BasketStats(invoicesWith: withCount, pairs: pairs, names: names);
  }

  double confidence(String a, String b) {
    final n = invoicesWith[a] ?? 0;
    if (n == 0) return 0;
    return (pairs[a]?[b] ?? 0) / n;
  }

  /// Strongest pairs, each pair once (A→B kept, B→A skipped).
  List<ProductPair> topPairs({int limit = 10}) {
    final out = <ProductPair>[];
    final seen = <String>{};
    pairs.forEach((a, m) {
      m.forEach((b, n) {
        final key = a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';
        if (n < minTogether || seen.contains(key)) return;
        // Report the direction with the higher confidence.
        final ab = confidence(a, b);
        final ba = confidence(b, a);
        final (x, y, c) = ab >= ba ? (a, b, ab) : (b, a, ba);
        if (c < minConfidence) return;
        seen.add(key);
        out.add(ProductPair(aId: x, aName: names[x] ?? '', bId: y, bName: names[y] ?? '', together: n, confidence: c));
      });
    });
    out.sort((p, q) {
      final c = q.together.compareTo(p.together);
      return c != 0 ? c : q.confidence.compareTo(p.confidence);
    });
    return out.take(limit).toList();
  }

  /// Products often bought with what is in the cart, best first.
  List<String> suggestFor(Set<String> cartIds, {int limit = 3}) {
    final score = <String, double>{};
    for (final a in cartIds) {
      final m = pairs[a];
      if (m == null) continue;
      m.forEach((b, n) {
        if (cartIds.contains(b) || n < minTogether) return;
        final c = confidence(a, b);
        if (c < minConfidence) return;
        if (c > (score[b] ?? 0)) score[b] = c;
      });
    }
    final ids = score.keys.toList()..sort((x, y) => score[y]!.compareTo(score[x]!));
    return ids.take(limit).toList();
  }
}

enum RiskLevel { high, medium, low }

/// #7 — a customer's unpaid balance and how risky it is.
class DueRisk {
  final CustomerModel customer;
  final double due;
  final int? oldestDueDays; // null = older than the sales window
  final int unpaidInvoices; // within the window
  final RiskLevel level;
  const DueRisk({
    required this.customer,
    required this.due,
    required this.oldestDueDays,
    required this.unpaidInvoices,
    required this.level,
  });
}

/// #8 — a regular customer who stopped coming.
class LapsedCustomer {
  final CustomerModel customer;
  final int daysSince;
  final int usualGapDays;
  const LapsedCustomer({required this.customer, required this.daysSince, required this.usualGapDays});
}

enum AnomalyKind { highDiscount, belowCostSale, lossSpike }

/// #9 — something unusual worth a look (owner only).
class Anomaly {
  final AnomalyKind kind;
  final String who; // employee name, or '' for the shop as a whole
  final double amount; // money involved
  final double ratio; // discount rate / spike factor; 0 when not used
  final int count; // sales / items / records involved
  const Anomaly({required this.kind, required this.who, required this.amount, required this.ratio, required this.count});
}

/// #10 — a product priced too low (or with no purchase price).
class MarginAlert {
  final ProductModel product;
  final double marginPct;
  const MarginAlert({required this.product, required this.marginPct});

  bool get belowCost => product.price <= product.cost;
}

/// #11 — where profit went in the last [InsightsConfig.leakDays] days.
class ProfitLeaks {
  final double itemProfit; // before discounts
  final double discounts;
  final double belowCostLoss;
  final double stockLoss;
  final double expenses;
  final double expiredOnHand; // purchase value of expired stock still on the shelf
  final double deadStockValue;
  const ProfitLeaks({
    required this.itemProfit,
    required this.discounts,
    required this.belowCostLoss,
    required this.stockLoss,
    required this.expenses,
    required this.expiredOnHand,
    required this.deadStockValue,
  });

  double get netProfit => itemProfit - discounts - stockLoss - expenses;

  /// Share of [itemProfit] that [amount] ate, in percent.
  double shareOf(double amount) => itemProfit <= 0 ? 0 : amount / itemProfit * 100;
}

/// Everything the Smart insights screen shows.
class InsightsReport {
  final List<ReorderItem> reorder;
  final List<ExpiryRisk> expiry;
  final SalesForecast forecast;
  final List<SlowStockItem> slowStock;
  final PeakTimes peaks;
  final List<ProductPair> pairs;
  final List<DueRisk> dueRisks;
  final List<LapsedCustomer> lapsed;
  final List<Anomaly> anomalies;
  final List<MarginAlert> marginAlerts;
  final int missingCost; // tracked products with no purchase price
  final ProfitLeaks leaks;

  const InsightsReport({
    required this.reorder,
    required this.expiry,
    required this.forecast,
    required this.slowStock,
    required this.peaks,
    required this.pairs,
    required this.dueRisks,
    required this.lapsed,
    required this.anomalies,
    required this.marginAlerts,
    required this.missingCost,
    required this.leaks,
  });
}

// ---------------------------------------------------------------------------
// Engine
// ---------------------------------------------------------------------------

class InsightsEngine {
  InsightsEngine._();

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
  static int _daysBetween(DateTime from, DateTime to) => _day(to).difference(_day(from)).inDays;

  /// [sales] = the last [InsightsConfig.salesWindowDays] days (any order);
  /// [expenses] and [losses] = at least the last [InsightsConfig.leakDays].
  static InsightsReport compute({
    required List<SaleModel> sales,
    required List<ProductModel> products,
    required List<CustomerModel> customers,
    required List<ExpenseModel> expenses,
    required List<StockLossModel> losses,
    required DateTime now,
  }) {
    final rates = productRates(sales: sales, products: products, now: now);
    final slow = slowStock(products: products, rates: rates, now: now);
    return InsightsReport(
      reorder: reorder(products: products, rates: rates),
      expiry: expiryRisks(products: products, rates: rates, now: now),
      forecast: forecast(sales: sales, now: now),
      slowStock: slow,
      peaks: peakTimes(sales: sales, now: now),
      pairs: BasketStats.fromSales(sales).topPairs(),
      dueRisks: dueRisks(customers: customers, sales: sales, now: now),
      lapsed: lapsedCustomers(customers: customers, now: now),
      anomalies: anomalies(sales: sales, losses: losses, now: now),
      marginAlerts: marginAlerts(products),
      missingCost: products.where((p) => p.price > 0 && p.cost <= 0).length,
      leaks: profitLeaks(
        sales: sales,
        products: products,
        expenses: expenses,
        losses: losses,
        deadStockValue: slow.where((s) => s.isDead).fold<double>(0, (t, s) => t + s.tiedValue),
        now: now,
      ),
    );
  }

  // ---- selling speed ----

  /// Units sold per day for each product, over the last
  /// [InsightsConfig.velocityDays] days (or less for new shops / products).
  static Map<String, ({double rate, int? lastSoldDaysAgo})> productRates({
    required List<SaleModel> sales,
    required List<ProductModel> products,
    required DateTime now,
  }) {
    final from = _day(now).subtract(const Duration(days: InsightsConfig.velocityDays));
    final sold = <String, double>{};
    final last = <String, DateTime>{};
    DateTime? firstSale;
    for (final s in sales) {
      if (firstSale == null || s.createdAt.isBefore(firstSale)) firstSale = s.createdAt;
      for (final i in s.items) {
        if (i.isCustom) continue;
        final prev = last[i.productId];
        if (prev == null || s.createdAt.isAfter(prev)) last[i.productId] = s.createdAt;
        if (s.createdAt.isBefore(from)) continue;
        sold[i.productId] = (sold[i.productId] ?? 0) + i.qty;
      }
    }
    final shopDays = firstSale == null ? InsightsConfig.velocityDays : _daysBetween(firstSale, now) + 1;
    final out = <String, ({double rate, int? lastSoldDaysAgo})>{};
    for (final p in products) {
      final age = _daysBetween(p.createdAt, now) + 1;
      // At least 3 days, so one sale on day one doesn't look like a trend.
      final days = math.max(3, math.min(InsightsConfig.velocityDays, math.min(age, shopDays)));
      final l = last[p.id];
      out[p.id] = (rate: (sold[p.id] ?? 0) / days, lastSoldDaysAgo: l == null ? null : _daysBetween(l, now));
    }
    return out;
  }

  static double _available(ProductModel p) => math.max(0.0, p.sellableStock);

  // ---- #1 reorder ----

  static List<ReorderItem> reorder({
    required List<ProductModel> products,
    required Map<String, ({double rate, int? lastSoldDaysAgo})> rates,
  }) {
    final out = <ReorderItem>[];
    for (final p in products) {
      if (!p.trackStock) continue;
      final rate = rates[p.id]?.rate ?? 0;
      if (rate <= 0) continue; // not selling: see slow stock instead
      final available = _available(p);
      final daysLeft = available / rate;
      if (daysLeft > InsightsConfig.reorderWithinDays && !p.isLowStock) continue;
      final need = rate * InsightsConfig.reorderCoverDays - available;
      if (need <= 0) continue;
      out.add(ReorderItem(
        product: p,
        dailyRate: rate,
        available: available,
        daysLeft: daysLeft,
        suggestQty: math.max(1, need.ceilToDouble()),
      ));
    }
    out.sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
    return out;
  }

  // ---- #2 expiry ----

  /// Lots are sold soonest-expiry first, so a lot only gets the days left
  /// after the lots ahead of it are gone.
  static List<ExpiryRisk> expiryRisks({
    required List<ProductModel> products,
    required Map<String, ({double rate, int? lastSoldDaysAgo})> rates,
    required DateTime now,
  }) {
    final out = <ExpiryRisk>[];
    for (final p in products) {
      if (!p.trackStock) continue;
      final rate = rates[p.id]?.rate ?? 0;
      var ahead = 0.0; // sellable units in earlier lots
      for (final b in p.stockBatches) {
        final exp = b.expiryDate;
        if (b.qty <= 0.0001) continue;
        if (exp == null) {
          ahead += b.qty;
          continue;
        }
        final days = _daysBetween(now, exp);
        if (days < 0) {
          out.add(ExpiryRisk(
            product: p,
            expiryDate: exp,
            daysToExpiry: days,
            lotQty: b.qty,
            unsoldQty: b.qty,
            discountPct: null,
          ));
          continue;
        }
        // Sells through the expiry day itself.
        final canSell = math.max(0.0, rate * (days + 1) - ahead);
        final unsold = math.max(0.0, b.qty - canSell);
        ahead += b.qty;
        if (days > InsightsConfig.expiryHorizonDays || unsold < 0.5) continue;
        out.add(ExpiryRisk(
          product: p,
          expiryDate: exp,
          daysToExpiry: days,
          lotQty: b.qty,
          unsoldQty: unsold,
          discountPct: days <= 3 ? 30 : (days <= 7 ? 20 : 10),
        ));
      }
    }
    out.sort((a, b) => a.daysToExpiry.compareTo(b.daysToExpiry));
    return out;
  }

  // ---- #3 forecast ----

  static Map<DateTime, double> _dailyTotals(List<SaleModel> sales) {
    final m = <DateTime, double>{};
    for (final s in sales) {
      final d = _day(s.createdAt);
      m[d] = (m[d] ?? 0) + s.total;
    }
    return m;
  }

  static SalesForecast forecast({required List<SaleModel> sales, required DateTime now}) {
    final today = _day(now);
    final totals = _dailyTotals(sales);
    final windowStart = today.subtract(const Duration(days: InsightsConfig.salesWindowDays));
    DateTime? first;
    for (final d in totals.keys) {
      if (first == null || d.isBefore(first)) first = d;
    }
    final start = first == null || first.isBefore(windowStart) ? windowStart : first;

    // Complete days only (today is still going).
    final perWeekday = <int, List<double>>{};
    for (var d = start; d.isBefore(today); d = DateTime(d.year, d.month, d.day + 1)) {
      perWeekday.putIfAbsent(d.weekday, () => []).add(totals[d] ?? 0);
    }
    final allDays = [for (final l in perWeekday.values) ...l];
    final overallAvg = allDays.isEmpty ? 0.0 : allDays.reduce((a, b) => a + b) / allDays.length;
    double avgFor(int weekday) {
      final l = perWeekday[weekday];
      if (l == null || l.isEmpty) return overallAvg;
      return l.reduce((a, b) => a + b) / l.length;
    }

    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    var next7 = 0.0;
    for (var i = 0; i < 7; i++) {
      next7 += avgFor(DateTime(tomorrow.year, tomorrow.month, tomorrow.day + i).weekday);
    }
    double sumRange(int fromDaysAgo, int toDaysAgo) {
      var t = 0.0;
      for (var i = fromDaysAgo; i <= toDaysAgo; i++) {
        t += totals[DateTime(today.year, today.month, today.day - i)] ?? 0;
      }
      return t;
    }

    return SalesForecast(
      tomorrow: tomorrow,
      tomorrowAmount: avgFor(tomorrow.weekday),
      next7Days: next7,
      last7Days: sumRange(1, 7),
      previous7Days: sumRange(8, 14),
      // No sales at all = no history, however long the window.
      weeksOfData: first == null ? 0 : allDays.length ~/ 7,
    );
  }

  // ---- #4 dead stock / slow movers ----

  static List<SlowStockItem> slowStock({
    required List<ProductModel> products,
    required Map<String, ({double rate, int? lastSoldDaysAgo})> rates,
    required DateTime now,
  }) {
    final out = <SlowStockItem>[];
    for (final p in products) {
      if (!p.trackStock) continue;
      final available = _available(p);
      if (available <= 0.0001) continue;
      // New products haven't had the chance to sell yet.
      if (_daysBetween(p.createdAt, now) < InsightsConfig.deadStockDays) continue;
      final r = rates[p.id];
      final rate = r?.rate ?? 0;
      final last = r?.lastSoldDaysAgo;
      final cover = rate <= 0 ? null : available / rate;
      final dead = last == null || last >= InsightsConfig.deadStockDays;
      final slow = cover != null && cover > InsightsConfig.slowMoverCoverDays;
      if (!dead && !slow) continue;
      out.add(SlowStockItem(
        product: p,
        available: available,
        tiedValue: available * p.cost,
        lastSoldDaysAgo: last,
        daysOfCover: cover,
      ));
    }
    out.sort((a, b) => b.tiedValue.compareTo(a.tiedValue));
    return out;
  }

  // ---- #5 peak hours ----

  static PeakTimes peakTimes({required List<SaleModel> sales, required DateTime now}) {
    final byHour = List<double>.filled(24, 0);
    for (final s in sales) {
      byHour[s.createdAt.hour] += s.total;
    }
    final hours = [for (var h = 0; h < 24; h++) if (byHour[h] > 0) h]
      ..sort((a, b) => byHour[b].compareTo(byHour[a]));

    final f = forecast(sales: sales, now: now); // reuse weekday averages via totals
    final totals = _dailyTotals(sales);
    final today = _day(now);
    final windowStart = today.subtract(const Duration(days: InsightsConfig.salesWindowDays));
    DateTime? first;
    for (final d in totals.keys) {
      if (first == null || d.isBefore(first)) first = d;
    }
    final avg = List<double>.filled(7, 0);
    final count = List<int>.filled(7, 0);
    if (first != null) {
      final start = first.isBefore(windowStart) ? windowStart : first;
      for (var d = start; d.isBefore(today); d = DateTime(d.year, d.month, d.day + 1)) {
        avg[d.weekday - 1] += totals[d] ?? 0;
        count[d.weekday - 1]++;
      }
    }
    int? best, quiet;
    for (var i = 0; i < 7; i++) {
      if (count[i] == 0) continue;
      avg[i] /= count[i];
      if (best == null || avg[i] > avg[best - 1]) best = i + 1;
      if (quiet == null || avg[i] < avg[quiet - 1]) quiet = i + 1;
    }
    // Weekday picks need at least one full week to mean anything.
    final enough = f.weeksOfData >= 1;
    return PeakTimes(
      byHour: byHour,
      avgByWeekday: avg,
      topHours: hours.take(3).toList(),
      bestWeekday: enough ? best : null,
      quietWeekday: enough && quiet != best ? quiet : null,
    );
  }

  // ---- #7 due risk ----

  static List<DueRisk> dueRisks({
    required List<CustomerModel> customers,
    required List<SaleModel> sales,
    required DateTime now,
  }) {
    final oldest = <String, DateTime>{};
    final unpaid = <String, int>{};
    for (final s in sales) {
      if (!s.hasDue || !s.hasCustomer) continue;
      unpaid[s.customerId] = (unpaid[s.customerId] ?? 0) + 1;
      final o = oldest[s.customerId];
      if (o == null || s.createdAt.isBefore(o)) oldest[s.customerId] = s.createdAt;
    }
    final out = <DueRisk>[];
    for (final c in customers) {
      if (!c.hasDue) continue;
      final o = oldest[c.id];
      // Due but no unpaid invoice in the window → it is older than the window.
      final days = o == null ? null : _daysBetween(o, now);
      final level = days == null || days > 30
          ? RiskLevel.high
          : days > 14
              ? RiskLevel.medium
              : RiskLevel.low;
      out.add(DueRisk(customer: c, due: c.totalDue, oldestDueDays: days, unpaidInvoices: unpaid[c.id] ?? 0, level: level));
    }
    out.sort((a, b) {
      final c = a.level.index.compareTo(b.level.index);
      return c != 0 ? c : b.due.compareTo(a.due);
    });
    return out;
  }

  // ---- #8 lapsed customers ----

  static List<LapsedCustomer> lapsedCustomers({required List<CustomerModel> customers, required DateTime now}) {
    final out = <LapsedCustomer>[];
    for (final c in customers) {
      final last = c.lastPurchaseAt;
      if (last == null || c.visits < 3) continue;
      final span = _daysBetween(c.createdAt, last);
      final gap = math.max(1, (span / (c.visits - 1)).round());
      final since = _daysBetween(last, now);
      final threshold = math.max(30, (gap * 2.5).round());
      if (since < threshold) continue;
      out.add(LapsedCustomer(customer: c, daysSince: since, usualGapDays: gap));
    }
    out.sort((a, b) => b.customer.totalSpent.compareTo(a.customer.totalSpent));
    return out;
  }

  // ---- #9 anomalies ----

  static List<Anomaly> anomalies({
    required List<SaleModel> sales,
    required List<StockLossModel> losses,
    required DateTime now,
  }) {
    final out = <Anomaly>[];

    // Discounts per employee against the shop's own rate.
    final disc = <String, double>{}, sub = <String, double>{};
    final n = <String, int>{};
    var shopDisc = 0.0, shopSub = 0.0;
    final belowLoss = <String, double>{};
    final belowCount = <String, int>{};
    for (final s in sales) {
      final who = s.employeeName.trim();
      shopDisc += s.discount;
      shopSub += s.subtotal;
      for (final i in s.items) {
        if (i.isCustom || i.cost <= 0 || i.price >= i.cost - 0.005) continue;
        belowLoss[who] = (belowLoss[who] ?? 0) + (i.cost - i.price) * i.qty;
        belowCount[who] = (belowCount[who] ?? 0) + 1;
      }
      if (who.isEmpty) continue;
      disc[who] = (disc[who] ?? 0) + s.discount;
      sub[who] = (sub[who] ?? 0) + s.subtotal;
      n[who] = (n[who] ?? 0) + 1;
    }
    final shopRate = shopSub <= 0 ? 0.0 : shopDisc / shopSub;
    if (disc.length > 1) {
      disc.forEach((who, d) {
        final s = sub[who] ?? 0;
        if (s <= 0 || (n[who] ?? 0) < 5) return;
        final rate = d / s;
        if (rate >= 0.05 && rate >= shopRate * 2) {
          out.add(Anomaly(kind: AnomalyKind.highDiscount, who: who, amount: d, ratio: rate * 100, count: n[who]!));
        }
      });
    }
    belowLoss.forEach((who, loss) {
      out.add(Anomaly(kind: AnomalyKind.belowCostSale, who: who, amount: loss, ratio: 0, count: belowCount[who]!));
    });

    // Damage & waste: last 7 days against the weekly average before it.
    final today = _day(now);
    final weekAgo = today.subtract(const Duration(days: 7));
    final windowStart = today.subtract(const Duration(days: InsightsConfig.salesWindowDays));
    var recent = 0.0, before = 0.0;
    final recentBy = <String, double>{};
    var recentCount = 0;
    for (final l in losses) {
      if (l.createdAt.isBefore(windowStart)) continue;
      if (!l.createdAt.isBefore(weekAgo)) {
        recent += l.value;
        recentCount++;
        final who = l.employeeName.trim();
        recentBy[who] = (recentBy[who] ?? 0) + l.value;
      } else {
        before += l.value;
      }
    }
    final weeksBefore = (InsightsConfig.salesWindowDays - 7) / 7;
    final weeklyAvg = before / weeksBefore;
    if (recent > 0 && recentCount >= 2 && (weeklyAvg <= 0 || recent >= weeklyAvg * 2)) {
      final top = recentBy.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      out.add(Anomaly(
        kind: AnomalyKind.lossSpike,
        who: top.first.key,
        amount: recent,
        ratio: weeklyAvg <= 0 ? 0 : recent / weeklyAvg,
        count: recentCount,
      ));
    }
    out.sort((a, b) => b.amount.compareTo(a.amount));
    return out;
  }

  // ---- #10 margins ----

  /// Products sold at or below their purchase price, or under 5% margin.
  static List<MarginAlert> marginAlerts(List<ProductModel> products) {
    final out = <MarginAlert>[];
    for (final p in products) {
      if (p.price <= 0 || p.cost <= 0) continue;
      final pct = (p.price - p.cost) / p.price * 100;
      if (pct < 5) out.add(MarginAlert(product: p, marginPct: pct));
    }
    out.sort((a, b) => a.marginPct.compareTo(b.marginPct));
    return out;
  }

  // ---- #11 profit leaks ----

  static ProfitLeaks profitLeaks({
    required List<SaleModel> sales,
    required List<ProductModel> products,
    required List<ExpenseModel> expenses,
    required List<StockLossModel> losses,
    required double deadStockValue,
    required DateTime now,
  }) {
    final from = _day(now).subtract(const Duration(days: InsightsConfig.leakDays - 1));
    var itemProfit = 0.0, discounts = 0.0, below = 0.0;
    for (final s in sales) {
      if (s.createdAt.isBefore(from)) continue;
      discounts += s.discount;
      for (final i in s.items) {
        itemProfit += i.profit;
        if (!i.isCustom && i.cost > 0 && i.price < i.cost) below += (i.cost - i.price) * i.qty;
      }
    }
    final lossValue = losses.where((l) => !l.createdAt.isBefore(from)).fold<double>(0, (t, l) => t + l.value);
    final spent = expenses.where((e) => !e.date.isBefore(from)).fold<double>(0, (t, e) => t + e.amount);
    final expired = products.where((p) => p.trackStock).fold<double>(0, (t, p) => t + p.expiredQty * p.cost);
    return ProfitLeaks(
      itemProfit: itemProfit,
      discounts: discounts,
      belowCostLoss: below,
      stockLoss: lossValue,
      expenses: spent,
      expiredOnHand: expired,
      deadStockValue: deadStockValue,
    );
  }

  /// A polite due reminder, ready to send on WhatsApp.
  static String dueReminder({required String shopName, required String customerName, required String amount}) {
    final name = customerName.trim().isEmpty ? '' : ' ${customerName.trim()}';
    final shop = shopName.trim().isEmpty ? 'our pharmacy' : shopName.trim();
    return 'Hello$name, this is a friendly reminder from $shop. '
        'Your due balance is $amount. Please pay at your convenience. Thank you!';
  }
}
