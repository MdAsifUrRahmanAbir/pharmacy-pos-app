import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_pos/features/common_models/product_model.dart';
import 'package:pharmacy_pos/features/common_models/stock_batch.dart';
import 'package:pharmacy_pos/features/sell/presentation/states/cart_state.dart';

void main() {
  final today = DateTime.now();
  final created = today.subtract(const Duration(days: 90));

  StockBatch lot(String id, double qty, {int? expiresInDays}) => StockBatch(
        id: id,
        qty: qty,
        expiryDate: expiresInDays == null ? null : today.add(Duration(days: expiresInDays)),
        receivedAt: created,
      );

  ProductModel product({required double stock, List<StockBatch> lots = const [], DateTime? legacyExpiry}) =>
      ProductModel(
        id: 'p1',
        name: 'Paracetamol',
        category: 'Medicine',
        barcode: '123',
        unit: 'pack',
        price: 12,
        cost: 9,
        stock: stock,
        lowStockAlert: 5,
        trackStock: true,
        batches: lots,
        legacyExpiry: legacyExpiry,
        createdAt: created,
        updatedAt: created,
      );

  group('stockBatches reconciles lots with stock', () {
    test('old product without lots becomes one loose lot with its old expiry', () {
      final expiry = today.add(const Duration(days: 100));
      final lots = product(stock: 20, legacyExpiry: expiry).stockBatches;
      expect(lots, hasLength(1));
      expect(lots.single.id, StockBatch.looseId);
      expect(lots.single.qty, 20);
      expect(lots.single.expiryDate, expiry);
    });

    test('stock added by an increment elsewhere shows up as an undated lot', () {
      final lots = product(stock: 15, lots: [lot('a', 10, expiresInDays: 30)]).stockBatches;
      expect(lots.map((b) => b.qty), [10, 5]);
      expect(lots.last.expiryDate, isNull);
    });

    test('surplus lot qty is trimmed soonest-expiry first', () {
      final lots = product(stock: 8, lots: [lot('late', 6, expiresInDays: 200), lot('soon', 5, expiresInDays: 10)])
          .stockBatches;
      // 11 in lots, 8 on hand → 3 taken from the soonest lot.
      expect({for (final b in lots) b.id: b.qty}, {'soon': 2, 'late': 6});
    });
  });

  group('takeStock (FEFO)', () {
    test('takes the soonest unexpired lot first and records allocations', () {
      final p = product(stock: 30, lots: [lot('late', 20, expiresInDays: 300), lot('soon', 10, expiresInDays: 20)]);
      final r = p.takeStock(12);
      expect(r.taken.map((a) => (a.batchId, a.qty)), [('soon', 10.0), ('late', 2.0)]);
      expect({for (final b in r.remaining) b.id: b.qty}, {'late': 18});
    });

    test('skips expired lots while unexpired stock remains', () {
      final p = product(stock: 15, lots: [lot('old', 5, expiresInDays: -3), lot('ok', 10, expiresInDays: 60)]);
      final r = p.takeStock(4);
      expect(r.taken.single.batchId, 'ok');
      expect(p.expiredQty, 5);
      expect(p.sellableStock, 10);
      expect(p.hasExpiredStock, isTrue);
    });

    test('only expired stock left → out of stock for selling', () {
      final p = product(stock: 5, lots: [lot('old', 5, expiresInDays: -1)]);
      expect(p.isOutOfStock, isTrue);
      expect(p.hasExpiredStock, isTrue);
    });
  });

  test('lotFields writes the soonest expiry on hand', () {
    final soon = lot('soon', 3, expiresInDays: 15);
    final fields = ProductModel.lotFields([lot('none', 4), lot('late', 2, expiresInDays: 90), soon]);
    expect((fields['batches'] as List).length, 3);
    expect(fields['expiryDate'], isNotNull);
    expect(product(stock: 9, lots: [lot('none', 4), lot('late', 2, expiresInDays: 90), soon]).nextExpiry,
        soon.expiryDate);
  });

  test('cart VAT is charged after discount and rounded to 2 decimals', () {
    const line = CartLine(
      key: 'p1',
      productId: 'p1',
      name: 'Rice',
      category: 'Grocery',
      unit: 'kg',
      price: 333.33,
      cost: 300,
      qty: 1,
    );
    const cart = CartState(lines: [line], discountValue: 10, vatRate: 7.5);
    expect(cart.taxable, closeTo(323.33, 0.0001));
    expect(cart.vat, 24.25); // 323.33 × 7.5% = 24.249…
    expect(cart.total, closeTo(347.58, 0.0001));
    final sale = cart.toSaleDraft(invoiceNo: 'INV-1', at: DateTime(2026));
    expect(sale.vat, 24.25);
    expect(sale.vatRate, 7.5);
  });
}
