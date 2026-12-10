import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_pos/core/constants/payment_method.dart';
import 'package:pharmacy_pos/features/common_models/expense_model.dart';
import 'package:pharmacy_pos/features/common_models/held_sale_model.dart';
import 'package:pharmacy_pos/features/common_models/payment_method_model.dart';
import 'package:pharmacy_pos/features/common_models/product_model.dart';
import 'package:pharmacy_pos/features/common_models/report_summary.dart';
import 'package:pharmacy_pos/features/common_models/sale_model.dart';
import 'package:pharmacy_pos/features/common_models/stock_batch.dart';
import 'package:pharmacy_pos/features/common_models/stock_loss_model.dart';
import 'package:pharmacy_pos/features/sell/presentation/controllers/cart_controller.dart';
import 'package:pharmacy_pos/features/sell/presentation/states/cart_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _t0 = DateTime(2026, 1, 1);
final _cash = PaymentMethodModel.defaults.first;
final _bkash = PaymentMethodModel(
  id: 'bk',
  name: 'bKash',
  type: PaymentMethod.mobileBanking,
  createdAt: _t0,
  updatedAt: _t0,
);

const _line = CartLine(
  key: 'p1',
  productId: 'p1',
  name: 'Rice',
  category: '',
  unit: 'kg',
  price: 100,
  cost: 80,
  qty: 5,
);

ProductModel _product({double stock = 10, List<StockBatch> batches = const []}) => ProductModel(
  id: 'p1',
  name: 'Rice',
  category: 'Grocery',
  barcode: '',
  unit: 'kg',
  price: 100,
  cost: 80,
  stock: stock,
  lowStockAlert: 1,
  trackStock: true,
  batches: batches,
  createdAt: _t0,
  updatedAt: _t0,
);

void main() {
  group('split payment (CartState)', () {
    test('one method, blank amount = exact total', () {
      final cart = CartState(
        lines: const [_line],
        tenders: [CartTender(key: 1, method: _cash)],
      );
      expect(cart.tendered, 500);
      expect(cart.due, 0);
      expect(cart.change, 0);
      final sale = cart.toSaleDraft(invoiceNo: 'X', at: _t0);
      expect(sale.paymentMethod, PaymentMethod.cash);
      expect(sale.tenders.single.amount, 500);
    });

    test('cash typed + bKash pays the rest', () {
      final cart = CartState(
        lines: const [_line],
        tenders: [
          CartTender(key: 1, method: _cash, amount: 300),
          CartTender(key: 2, method: _bkash),
        ],
      );
      expect(cart.tenderAmount(1), 200);
      expect(cart.paid, 500);
      expect(cart.due, 0);
      final sale = cart.toSaleDraft(invoiceNo: 'X', at: _t0);
      expect(sale.tenders.map((t) => t.amount), [300, 200]);
      expect(sale.paymentMethod, PaymentMethod.cash);
      expect(sale.paymentLabel, 'Cash + bKash');
    });

    test('change comes from cash only', () {
      final ok = CartState(
        lines: const [_line],
        tenders: [
          CartTender(key: 1, method: _bkash, amount: 200),
          CartTender(key: 2, method: _cash, amount: 400),
        ],
      );
      expect(ok.change, 100);
      expect(ok.overpaidByNonCash, isFalse);

      final bad = CartState(
        lines: const [_line],
        tenders: [
          CartTender(key: 1, method: _cash, amount: 50),
          CartTender(key: 2, method: _bkash, amount: 600),
        ],
      );
      expect(bad.overpaidByNonCash, isTrue);
    });

    test('pay later: blank advance = nothing paid, all due', () {
      final cart = CartState(
        lines: const [_line],
        tenders: [CartTender(key: 1, method: _cash)],
        payLater: true,
      );
      expect(cart.paid, 0);
      expect(cart.due, 500);
      final sale = cart.toSaleDraft(invoiceNo: 'X', at: _t0);
      expect(sale.paymentMethod, PaymentMethod.credit);
      expect(sale.tenders, isEmpty);

      final advance = cart.copyWith(tenders: [CartTender(key: 1, method: _bkash, amount: 100)]);
      expect(advance.due, 400);
      expect(advance.toSaleDraft(invoiceNo: 'X', at: _t0).tenders.single.name, 'bKash');
    });

    test('changing the cart resets typed amounts', () {
      final cart = CartState(
        lines: const [_line],
        tenders: [CartTender(key: 1, method: _cash, amount: 1000)],
      );
      expect(cart.copyWith(clearPaid: true).tenders.single.amount, isNull);
    });
  });

  group('sale payment shares (reports)', () {
    SaleModel sale({
      required double total,
      required double paid,
      double change = 0,
      List<SaleTender> tenders = const [],
      PaymentMethod method = PaymentMethod.cash,
    }) {
      return SaleModel(
        id: 's',
        invoiceNo: 'X',
        items: const [],
        subtotal: total,
        discount: 0,
        total: total,
        paid: paid,
        due: total - paid,
        change: change,
        paymentMethod: method,
        tenders: tenders,
        customerId: '',
        customerName: '',
        customerPhone: '',
        employeeId: '',
        employeeName: '',
        note: '',
        createdAt: _t0,
      );
    }

    test('split payment with change and due always adds up to the total', () {
      final s = sale(
        total: 500,
        paid: 500,
        change: 100,
        tenders: const [
          SaleTender(methodId: 'bk', name: 'bKash', type: PaymentMethod.mobileBanking, amount: 200),
          SaleTender(methodId: 'cash', name: 'Cash', type: PaymentMethod.cash, amount: 400),
        ],
      );
      final shares = {for (final x in s.paymentShares) x.name: x.amount};
      expect(shares, {'bKash': 200.0, 'Cash': 300.0});

      final due = sale(
        total: 500,
        paid: 100,
        method: PaymentMethod.credit,
        tenders: const [SaleTender(methodId: 'cash', name: 'Cash', type: PaymentMethod.cash, amount: 100)],
      );
      expect(due.paymentShares.fold<double>(0, (a, x) => a + x.amount), 500);
    });

    test('older sales without tenders still report like before', () {
      expect(sale(total: 300, paid: 0, method: PaymentMethod.credit).paymentShares.single.amount, 300);
      final legacy = sale(total: 300, paid: 300, method: PaymentMethod.card);
      expect(legacy.paymentLines.single.name, PaymentMethod.card.label);
      expect(SaleModel.fromMap(legacy.toMap()).tenders, isEmpty);
    });

    test('report groups by method name and subtracts stock loss from net profit', () {
      final s = sale(
        total: 500,
        paid: 500,
        tenders: const [
          SaleTender(methodId: 'cash', name: 'Cash', type: PaymentMethod.cash, amount: 300),
          SaleTender(methodId: 'bk', name: 'bKash', type: PaymentMethod.mobileBanking, amount: 200),
        ],
      );
      final loss = StockLossModel(
        id: 'l',
        productId: 'p1',
        productName: 'Rice',
        unit: 'kg',
        qty: 2,
        unitCost: 80,
        reason: StockLossReason.damaged,
        createdAt: _t0,
      );
      final r = ReportSummary.compute(
        sales: [s],
        expenseList: const <ExpenseModel>[],
        losses: [loss],
        start: _t0,
        end: _t0.add(const Duration(days: 1)),
      );
      expect(r.byPayment, {'Cash': 300.0, 'bKash': 200.0});
      expect(r.paymentTypes['bKash'], PaymentMethod.mobileBanking);
      expect(r.stockLoss, 160);
      expect(r.netProfit, r.grossProfit - 160);
    });
  });

  group('stock loss lots', () {
    test('expired write-off takes the expired lot first; undo puts it back', () {
      final p = _product(
        stock: 10,
        batches: [
          StockBatch(id: 'old', qty: 4, expiryDate: DateTime.now().subtract(const Duration(days: 5)), receivedAt: _t0),
          StockBatch(id: 'new', qty: 6, expiryDate: DateTime.now().add(const Duration(days: 90)), receivedAt: _t0),
        ],
      );
      final out = p.takeStock(4, expiredFirst: true);
      expect(out.taken.single.batchId, 'old');
      expect(out.remaining.single.id, 'new');

      final after = p.copyWith(stock: 6, batches: out.remaining);
      final restored = after.returnStock(out.taken, receivedAt: _t0);
      expect(restored.firstWhere((b) => b.id == 'old').qty, 4);
    });
  });

  group('hold and resume', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('held cart round-trips and is checked against current stock', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final cart = container.read(cartControllerProvider.notifier);
      expect(container.read(cartControllerProvider).tenders.single.method.isCash, isTrue);

      final held = HeldSaleModel.fromMap({
        ...const CartState(lines: [_line]).toHeld(label: 'Table 3', heldById: 'u', heldByName: 'A', at: _t0).toMap(),
        'id': 'h1',
      });
      expect(held.title, 'Table 3');
      expect(held.lines.single.qty, 5);

      final result = cart.restoreHeld(held, products: {'p1': _product(stock: 3)}, allowDiscount: true);
      final state = container.read(cartControllerProvider);
      expect(result, (dropped: 0, reduced: 1));
      expect(state.lines.single.qty, 3);

      expect(cart.restoreHeld(held, products: const {}, allowDiscount: true).dropped, 1);
      expect(container.read(cartControllerProvider).isEmpty, isTrue);
    });

    test('held payment (split, typed amounts, due) comes back on resume', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final cart = container.read(cartControllerProvider.notifier);

      cart.restoreHeld(
        HeldSaleModel(id: 'x', label: '', lines: [_line.toHeldLine()], total: 0, createdAt: _t0),
        products: {'p1': _product(stock: 10)},
        allowDiscount: true,
      );
      cart.addTender(); // cash + card
      final rows = container.read(cartControllerProvider).tenders;
      cart.setTenderAmount(rows.first.key, 100);

      final before = container.read(cartControllerProvider);
      final held = HeldSaleModel.fromMap({
        ...before.toHeld(label: '', heldById: 'u', heldByName: 'A', at: _t0).toMap(),
        'id': 'h2',
      });
      expect(held.tenders.map((t) => t.methodId), ['cash', 'card']);
      expect(held.tenders.first.amount, 100);
      expect(held.tenders.last.amount, isNull);

      cart.clear();
      cart.restoreHeld(held, products: {'p1': _product(stock: 10)}, allowDiscount: true);
      var state = container.read(cartControllerProvider);
      expect(state.tenders.map((t) => t.method.id), ['cash', 'card']);
      expect(state.tenderAmount(0), 100);
      expect(state.tendered, closeTo(before.total, 0.001));

      // Less stock now → the bill changed, so typed amounts reset.
      cart.restoreHeld(held, products: {'p1': _product(stock: 3)}, allowDiscount: true);
      state = container.read(cartControllerProvider);
      expect(state.tenders.length, 2);
      expect(state.tenders.first.amount, isNull);

      // "Due" survives too.
      final due = HeldSaleModel.fromMap({...held.toMap(), 'id': 'h3', 'payLater': true});
      cart.restoreHeld(due, products: {'p1': _product(stock: 10)}, allowDiscount: true);
      expect(container.read(cartControllerProvider).payLater, isTrue);
    });
  });
}
