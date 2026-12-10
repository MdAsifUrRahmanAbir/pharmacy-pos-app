import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/auth_session_controller.dart';
import '../../../common_models/customer_model.dart';
import '../../../common_models/employee_model.dart';
import '../../../common_models/held_sale_model.dart';
import '../../../common_models/payment_method_model.dart';
import '../../../common_models/product_model.dart';
import '../../../common_models/shop_settings_model.dart';
import '../../../payment_methods/data/repositories/payment_methods_repository.dart';
import '../../../shop_settings/data/repositories/shop_settings_repository.dart';
import '../states/cart_state.dart';

/// Outcome of trying to add something to the cart.
/// [expired] = stock exists but every lot on hand is past its expiry.
enum AddResult { added, outOfStock, expired, limitReached }

/// What changed when a held sale was put back in the cart: lines whose
/// product is gone or sold out were [dropped], lines with less stock left
/// than held were [reduced].
typedef RestoreResult = ({int dropped, int reduced});

/// The running sale. Kept alive (not auto-disposed) so the cart survives
/// switching tabs or opening another screen mid-sale.
final cartControllerProvider = NotifierProvider<CartController, CartState>(CartController.new);

class CartController extends Notifier<CartState> {
  int _customCounter = 0;
  int _tenderCounter = 0;

  @override
  CartState build() {
    // VAT and discount rules follow Shop settings live.
    ref.listen(shopSettingsProvider, (_, next) {
      final shop = next.value;
      if (shop != null) _applyShopRules(shop);
    });
    // A new sign-in (or sign-out) starts an empty cart, served by whoever
    // is now signed in. The session never touches the cart itself — the
    // cart already depends on the session through Shop settings.
    ref.listen(authSessionControllerProvider.select((s) => s.isReady ? s.uid : null), (prev, next) {
      if (prev == next) return;
      clear();
      setEmployee(next == null ? null : ref.read(authSessionControllerProvider).asEmployee);
    });
    // The owner may rename, add or switch off payment methods mid-sale.
    ref.listen(activePaymentMethodsProvider, (_, next) => _syncMethods(next));
    final shop = ref.read(shopSettingsProvider).value;
    final session = ref.read(authSessionControllerProvider);
    return CartState(
      vatRate: shop?.activeVatRate ?? 0,
      discountAllowed: shop?.allowDiscount ?? true,
      employee: session.isReady ? session.asEmployee : null,
      tenders: [_newTender()],
    );
  }

  /// Cash when the shop takes it, else its first method.
  PaymentMethodModel _defaultMethod() {
    final methods = ref.read(activePaymentMethodsProvider);
    return methods.firstWhere((m) => m.isCash, orElse: () => methods.first);
  }

  CartTender _newTender([PaymentMethodModel? method]) =>
      CartTender(key: ++_tenderCounter, method: method ?? _defaultMethod());

  /// Keeps each row's method current (renamed) and swaps out methods that
  /// were switched off or deleted.
  void _syncMethods(List<PaymentMethodModel> methods) {
    final byId = {for (final m in methods) m.id: m};
    final fallback = methods.firstWhere((m) => m.isCash, orElse: () => methods.first);
    state = state.copyWith(tenders: [
      for (final t in state.tenders) t.copyWith(method: byId[t.method.id] ?? fallback),
    ]);
  }

  void _applyShopRules(ShopSettingsModel shop) {
    if (state.vatRate == shop.activeVatRate && state.discountAllowed == shop.allowDiscount) return;
    state = state.copyWith(
      vatRate: shop.activeVatRate,
      discountAllowed: shop.allowDiscount,
      discountValue: shop.allowDiscount ? null : 0,
      clearPaid: true,
    );
  }

  /// Adds [qty] of [product]. With [bump] false the cart icon bounce is
  /// left to the caller (the fly-to-cart animation bumps on arrival).
  AddResult addProduct(ProductModel product, {double qty = 1, bool bump = true}) {
    if (product.isOutOfStock) return product.hasExpiredStock ? AddResult.expired : AddResult.outOfStock;
    final lines = [...state.lines];
    final i = lines.indexWhere((l) => l.productId == product.id);
    final current = i >= 0 ? lines[i].qty : 0.0;
    if (product.trackStock && current + qty > product.sellableStock + 0.0001) {
      return AddResult.limitReached;
    }
    if (i >= 0) {
      lines[i] = lines[i].copyWith(qty: current + qty);
    } else {
      lines.add(CartLine(
        key: product.id,
        productId: product.id,
        name: product.displayName,
        category: product.category,
        unit: product.unit,
        price: product.price,
        cost: product.cost,
        qty: qty,
        maxQty: product.trackStock ? product.sellableStock : null,
      ));
    }
    state = state.copyWith(lines: lines, addTick: bump ? state.addTick + 1 : null, clearPaid: true);
    return AddResult.added;
  }

  /// Bounces the cart icon.
  void bump() => state = state.copyWith(addTick: state.addTick + 1);

  /// A one-off item not in the catalog (e.g. "Tea", "Haircut") typed at
  /// the counter.
  void addCustomItem({required String name, required double price, double qty = 1}) {
    _customCounter++;
    state = state.copyWith(
      lines: [
        ...state.lines,
        CartLine(
          key: 'custom-$_customCounter',
          productId: '',
          name: name,
          category: '',
          unit: 'pcs',
          price: price,
          cost: 0,
          qty: qty,
        ),
      ],
      addTick: state.addTick + 1,
      clearPaid: true,
    );
  }

  AddResult increment(String key) {
    final line = _line(key);
    if (line == null) return AddResult.added;
    if (line.maxQty != null && line.qty + 1 > line.maxQty! + 0.0001) return AddResult.limitReached;
    _replace(key, line.copyWith(qty: line.qty + 1));
    return AddResult.added;
  }

  void decrement(String key) {
    final line = _line(key);
    if (line == null) return;
    if (line.qty <= 1) {
      remove(key);
    } else {
      _replace(key, line.copyWith(qty: line.qty - 1));
    }
  }

  AddResult setQty(String key, double qty) {
    final line = _line(key);
    if (line == null) return AddResult.added;
    if (qty <= 0) {
      remove(key);
      return AddResult.added;
    }
    if (line.maxQty != null && qty > line.maxQty! + 0.0001) return AddResult.limitReached;
    _replace(key, line.copyWith(qty: qty));
    return AddResult.added;
  }

  void setPrice(String key, double price) {
    final line = _line(key);
    if (line == null || price < 0) return;
    _replace(key, line.copyWith(price: price));
  }

  void remove(String key) {
    state = state.copyWith(lines: state.lines.where((l) => l.key != key).toList(), clearPaid: true);
  }

  void setDiscount(double value, DiscountType type) {
    final v = type == DiscountType.percent ? value.clamp(0, 100).toDouble() : (value < 0 ? 0.0 : value);
    state = state.copyWith(discountValue: v, discountType: type, clearPaid: true);
  }

  // ---- Payment ----

  /// One method pays the whole bill (the usual case).
  void selectMethod(PaymentMethodModel method) {
    state = state.copyWith(tenders: [_newTender(method)], payLater: false);
  }

  /// "Due": nothing paid now unless an advance is typed in.
  void setPayLater() {
    final method = state.tenders.isEmpty ? null : state.tenders.first.method;
    state = state.copyWith(tenders: [_newTender(method)], payLater: true);
  }

  /// `null` = automatic (the last row pays the rest).
  void setTenderAmount(int key, double? amount) {
    state = state.copyWith(tenders: [
      for (final t in state.tenders)
        if (t.key == key) t.copyWith(amount: amount, clearAmount: amount == null) else t,
    ]);
  }

  void setTenderMethod(int key, PaymentMethodModel method) {
    state = state.copyWith(tenders: [
      for (final t in state.tenders) t.key == key ? t.copyWith(method: method) : t,
    ]);
  }

  /// Splits the payment: adds a row with the next unused method; it pays
  /// what is left of the bill.
  void addTender() {
    final used = {for (final t in state.tenders) t.method.id};
    final methods = ref.read(activePaymentMethodsProvider);
    final next = methods.firstWhere((m) => !used.contains(m.id), orElse: () => methods.first);
    state = state.copyWith(tenders: [...state.tenders, _newTender(next)], payLater: false);
  }

  void removeTender(int key) {
    final rest = state.tenders.where((t) => t.key != key).toList();
    state = state.copyWith(tenders: rest.isEmpty ? [_newTender()] : rest);
  }

  void setCustomer(CustomerModel? customer) {
    state = customer == null ? state.copyWith(clearCustomer: true) : state.copyWith(customer: customer);
  }

  /// Only the owner picks who served a sale; for everyone else it is always
  /// the signed-in employee.
  void setEmployee(EmployeeModel? employee) {
    final e = _servedBy(employee);
    state = e == null ? state.copyWith(clearEmployee: true) : state.copyWith(employee: e);
  }

  /// Re-applies [setEmployee]'s rule right before a sale is saved, in case
  /// the role changed since the cart was filled.
  void enforceServedBy() => setEmployee(state.employee);

  EmployeeModel? _servedBy(EmployeeModel? chosen) {
    final session = ref.read(authSessionControllerProvider);
    if (!session.isReady || session.isOwner) return chosen;
    return session.asEmployee;
  }

  void setNote(String note) => state = state.copyWith(note: note);

  /// Clears items but remembers who is serving (and the shop's VAT /
  /// discount rules), for the next sale.
  void clear() {
    state = CartState(
      employee: state.employee,
      addTick: state.addTick,
      vatRate: state.vatRate,
      discountAllowed: state.discountAllowed,
      tenders: [_newTender()],
    );
  }

  // ---- Hold / resume ----

  /// Replaces the cart with a held sale, checked against current stock:
  /// products that were deleted or sold out are dropped, quantities above
  /// what is left are lowered. Held prices are kept (they may have been
  /// edited at the counter). [products] = the current catalog, by id.
  RestoreResult restoreHeld(
    HeldSaleModel held, {
    required Map<String, ProductModel> products,
    CustomerModel? customer,
    EmployeeModel? employee,
    required bool allowDiscount,
  }) {
    var dropped = 0, reduced = 0;
    final lines = <CartLine>[];
    for (final l in held.lines) {
      if (l.isCustom) {
        _customCounter++;
        lines.add(CartLine(
          key: 'custom-$_customCounter',
          productId: '',
          name: l.name,
          category: l.category,
          unit: l.unit,
          price: l.price,
          cost: l.cost,
          qty: l.qty,
        ));
        continue;
      }
      final p = products[l.productId];
      final available = p == null ? 0.0 : p.sellableStock;
      if (p == null || available <= 0.0001 || lines.any((x) => x.productId == p.id)) {
        dropped++;
        continue;
      }
      var qty = l.qty;
      if (qty > available + 0.0001) {
        qty = available;
        reduced++;
      }
      lines.add(CartLine(
        key: p.id,
        productId: p.id,
        name: p.displayName,
        category: p.category,
        unit: p.unit,
        price: l.price,
        cost: p.cost,
        qty: qty,
        maxQty: p.trackStock ? available : null,
      ));
    }
    final restored = CartState(
      lines: lines,
      discountValue: allowDiscount ? held.discountValue : 0,
      discountType: held.discountPercent ? DiscountType.percent : DiscountType.flat,
      tenders: [_newTender()],
      payLater: held.payLater,
      customer: customer,
      employee: _servedBy(employee ?? state.employee),
      note: held.note,
      addTick: state.addTick + 1,
      vatRate: state.vatRate,
      discountAllowed: state.discountAllowed,
    );
    state = restored.copyWith(tenders: _restoreTenders(held, billUnchanged: (restored.total - held.total).abs() < 0.005));
    return (dropped: dropped, reduced: reduced);
  }

  /// The held payment rows, with methods switched off or deleted since
  /// then left out. Typed amounts are kept only when the bill is the same
  /// as when held (stock, VAT or discount may have changed it); otherwise
  /// the last row goes back to paying the rest.
  List<CartTender> _restoreTenders(HeldSaleModel held, {required bool billUnchanged}) {
    final byId = {for (final m in ref.read(activePaymentMethodsProvider)) m.id: m};
    final rows = <CartTender>[];
    for (final t in held.tenders) {
      final method = byId[t.methodId];
      if (method == null) continue;
      rows.add(CartTender(key: ++_tenderCounter, method: method, amount: billUnchanged ? t.amount : null));
    }
    return rows.isEmpty ? [_newTender()] : rows;
  }

  CartLine? _line(String key) {
    for (final l in state.lines) {
      if (l.key == key) return l;
    }
    return null;
  }

  void _replace(String key, CartLine line) {
    state = state.copyWith(
      lines: [for (final l in state.lines) l.key == key ? line : l],
      clearPaid: true,
    );
  }
}
