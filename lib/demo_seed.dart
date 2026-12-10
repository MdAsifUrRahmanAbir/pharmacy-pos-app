import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'core/constants/app_info.dart';
import 'core/constants/catalog.dart';
import 'core/constants/firestore_collections.dart';
import 'core/constants/payment_method.dart';
import 'core/utils/map_parsers.dart';
import 'core/utils/password_hasher.dart';
import 'features/common_models/app_config_model.dart';
import 'features/common_models/app_user_model.dart';
import 'features/common_models/customer_model.dart';
import 'features/common_models/employee_model.dart';
import 'features/common_models/expense_model.dart';
import 'features/common_models/product_model.dart';
import 'features/common_models/sale_model.dart';
import 'features/common_models/shop_settings_model.dart';
import 'features/common_models/stock_batch.dart';
import 'features/common_models/subscription_models.dart';
import 'features/sell/data/repositories/sell_repository.dart';

/// Fills an empty Firebase project on app start. Set to false for a real
/// release.
const bool seedDemoData = false;

/// Demo data for an empty project, written the same way the app writes real
/// data — so it also passes the security rules:
///
/// 1. **Platform** — `subscription_plans/*` (USD) and `app_config/public`.
///    Missing docs are created; plans from an older seed are replaced once.
///    Anything edited in the console / admin site is left alone.
///
/// 2. **Two demo shops**, only when the project has no accounts at all.
///    Every shop's data lives under its own `tenants/{tenantId}`:
///
///    | Shop                | Sign in (password `123456`)           |
///    |---------------------|---------------------------------------|
///    | Mini Mart & Cafe    | admin@minipos.com (Owner)             |
///    |                     | test@minipos.com (Cashier)            |
///    | Shifa Pharmacy      | pharmacy@minipos.com (Owner)          |
///
///    Each shop gets: shop settings, the owner's staff profile, a 30-day
///    free trial, its own products (with barcodes; medicines with expiry
///    lots), customers, the last 7 days of sales and this month's expenses.
///
/// To seed again: delete all Firestore data and restart the app.
class DemoSeed {
  DemoSeed._();

  static const String demoPassword = '123456';
  static const _server = GetOptions(source: Source.server);

  /// Safe to call on every start: a couple of reads when there's nothing
  /// to do. Never throws.
  static Future<void> bootstrap() async {
    final db = FirebaseFirestore.instance;
    try {
      await _seedPlatform(db);
      final anyAccount = await db.collection(FirestoreCollections.users).limit(1).get(_server);
      if (anyAccount.docs.isNotEmpty) return;
      for (final shop in _shops) {
        await _seedShop(db, shop);
        debugPrint('DemoSeed: "${shop.name}" created.');
      }
    } catch (e) {
      // Offline or Firebase not configured — try again next start.
      debugPrint('DemoSeed: skipped ($e)');
    }
  }

  // ---------------------------------------------------------------------
  // Platform: plans + app config
  // ---------------------------------------------------------------------

  /// Pharmacy POS plans — prices in USD only, for every country.
  ///
  /// | planId      | Name        | Days | USD   | Max employees | Badge                   |
  /// |-------------|-------------|------|-------|---------------|-------------------------|
  /// | free_trial  | Free Trial  | 30   | 0     | 2             | —                       |
  /// | monthly     | Monthly     | 30   | 1.99  | unlimited     | —                       |
  /// | half_yearly | Half Yearly | 182  | 9.99  | unlimited     | Save 16%                |
  /// | yearly      | Yearly      | 365  | 17.99 | unlimited     | Save 25% · Most popular |
  /// | three_years | 3 Years     | 1095 | 44.99 | unlimited     | Save 37% · Best value   |
  static const List<SubscriptionPlanModel> plans = [
    SubscriptionPlanModel(
      id: SubscriptionPlanModel.freeTrialId,
      name: 'Free Trial',
      durationDays: 30,
      price: 0,
      maxEmployees: 2,
      isTrial: true,
      features: ['All POS features', 'Barcode scanning & printed receipts', 'Sales, stock & profit reports'],
      sortOrder: 0,
    ),
    SubscriptionPlanModel(
      id: 'monthly',
      name: 'Monthly',
      durationDays: 30,
      price: 1.99,
      features: ['Unlimited products & invoices', 'Thermal + A4 invoices', 'WhatsApp / email invoices'],
      sortOrder: 1,
      playProductId: 'mini_pos_pro',
      playBasePlanId: 'monthly',
    ),
    SubscriptionPlanModel(
      id: 'half_yearly',
      name: 'Half Yearly',
      durationDays: 182,
      price: 9.99,
      badge: 'Save 16%',
      features: ['Everything in Monthly', 'Expiry & stock-lot tracking', 'Priority support'],
      sortOrder: 2,
      playProductId: 'mini_pos_pro',
      playBasePlanId: 'half-yearly',
    ),
    SubscriptionPlanModel(
      id: 'yearly',
      name: 'Yearly',
      durationDays: 365,
      price: 17.99,
      badge: 'Save 25% · Most popular',
      highlight: true,
      features: ['Everything in Half Yearly', 'Free setup & staff training', 'Priority support'],
      sortOrder: 3,
      playProductId: 'mini_pos_pro',
      playBasePlanId: 'yearly',
    ),
    SubscriptionPlanModel(
      id: 'three_years',
      name: '3 Years',
      durationDays: 1095,
      price: 44.99,
      badge: 'Save 37% · Best value',
      features: ['Everything in Yearly', 'Pay once for 3 years', 'Priority support'],
      sortOrder: 4,
      // Longer than any Play billing period → one-time in-app product.
      playProductId: 'mini_pos_3_years',
    ),
  ];

  /// `app_config/public`. Payments are manual (bKash / Nagad) for now;
  /// Google Play Billing is hidden until `AppInfo.playBillingEnabled`.
  static const AppConfigModel appConfig = AppConfigModel(
    paymentMode: PaymentMode.manual,
    whatsappNumber: '8801920780034',
    whatsappMessage: 'Hi Pharmacy POS team, I need help setting up my shop.',
    privacyUrl: AppInfo.privacyPolicyUrl,
    termsUrl: AppInfo.privacyPolicyUrl,
    supportEmail: '',
    manualInstructions: 'Use "Send Money", then enter your number and the TrxID below. '
        'We activate your plan after checking the payment.',
    manualMethods: [
      ManualPaymentMethod(id: 'bkash', label: 'bKash', number: '01920780034'),
      ManualPaymentMethod(id: 'nagad', label: 'Nagad', number: '01920780034'),
    ],
  );

  static Future<void> _seedPlatform(FirebaseFirestore db) async {
    final batch = db.batch();
    var writes = 0;
    for (final plan in plans) {
      final ref = db.doc(FirestoreCollections.planDoc(plan.id));
      final snap = await ref.get(_server);
      if (!snap.exists || parseInt(snap.data()?['seedVersion']) < SubscriptionPlanModel.currentSeedVersion) {
        batch.set(ref, plan.toMap());
        writes++;
      }
    }
    final configRef = db.doc(FirestoreCollections.appConfigPublicDoc);
    if (!(await configRef.get(_server)).exists) {
      batch.set(configRef, appConfig.toMap());
      writes++;
    }
    if (writes > 0) {
      await batch.commit();
      debugPrint('DemoSeed: $writes plan / config docs created.');
    }
  }

  // ---------------------------------------------------------------------
  // Demo shops
  // ---------------------------------------------------------------------

  static const List<_DemoShop> _shops = [
    _DemoShop(
      name: 'Mini Mart & Cafe',
      businessType: 'Grocery / mini shop',
      phone: '+8801711000001',
      address: 'House 12, Road 5, Dhanmondi, Dhaka',
      footer: 'Thank you for shopping with us!',
      owner: _DemoAccount('Asif Rahman', 'admin@minipos.com', '+8801711000001', AppRole.owner),
      staff: [_DemoAccount('Rahim Uddin', 'test@minipos.com', '+8801811223344', AppRole.cashier)],
      seed: 42,
      // name, category, unit, price, cost, stock, low alert, track stock
      products: [
        ('Miniket Rice', 'Grocery', 'kg', 75, 66, 120, 20, true),
        ('Soybean Oil 1L', 'Grocery', 'pcs', 190, 175, 40, 8, true),
        ('Red Lentils (Masur Dal)', 'Grocery', 'kg', 135, 120, 60, 10, true),
        ('Sugar', 'Grocery', 'kg', 140, 128, 50, 10, true),
        ('Farm Eggs', 'Grocery', 'dozen', 150, 135, 30, 5, true),
        ('Tomato', 'Vegetables', 'kg', 80, 60, 9, 5, true),
        ('Potato', 'Vegetables', 'kg', 45, 36, 80, 15, true),
        ('Hilsa Fish', 'Meat & Fish', 'kg', 1200, 1000, 8, 3, true),
        ('Milk Pack 1L', 'Beverage', 'pcs', 95, 85, 25, 6, true),
        ('Coca-Cola 250ml', 'Beverage', 'pcs', 30, 24, 96, 12, true),
        ('Mineral Water 500ml', 'Beverage', 'pcs', 20, 14, 120, 24, true),
        ('Potato Chips', 'Snacks', 'pcs', 20, 15, 60, 10, true),
        ('Butter Biscuit', 'Bakery', 'pcs', 15, 11, 80, 12, true),
        ('Milk Tea', 'Tea & Coffee', 'cup', 15, 6, 0, 0, false),
        ('Black Coffee', 'Tea & Coffee', 'cup', 30, 12, 0, 0, false),
        ('Chicken Burger', 'Food', 'pcs', 120, 70, 0, 0, false),
        ('Mango Juice', 'Juice', 'glass', 60, 30, 0, 0, false),
      ],
      customers: [
        ('Karim Ahmed', '01712-345678', 'Mirpur 10, Dhaka'),
        ('Nusrat Jahan', '01913-456789', 'Dhanmondi 27, Dhaka'),
        ('Tanvir Hasan', '01611-987654', 'Uttara Sector 7, Dhaka'),
        ('Fatema Begum', '01515-112233', 'Mohammadpur, Dhaka'),
        ('Sajid Rahman', '01819-445566', 'Banani, Dhaka'),
      ],
      expenses: [
        ('Shop rent', 'Rent', 8000, PaymentMethod.cash, 1),
        ('Electricity bill', 'Utilities', 1500, PaymentMethod.mobileBanking, 5),
        ('Rahim — advance salary', 'Salary', 3000, PaymentMethod.cash, 10),
        ('Wholesale restock', 'Stock purchase', 4200, PaymentMethod.cash, 15),
        ('Delivery van', 'Transport', 350, PaymentMethod.cash, 20),
      ],
    ),
    _DemoShop(
      name: 'Shifa Pharmacy',
      businessType: 'Small pharmacy',
      phone: '+8801722000002',
      address: 'Shop 4, Lalbagh Road, Old Dhaka',
      footer: 'Get well soon! Medicines once sold are not returnable.',
      owner: _DemoAccount('Nasrin Akter', 'pharmacy@minipos.com', '+8801722000002', AppRole.owner),
      staff: [],
      seed: 7,
      products: [
        ('Paracetamol 500mg', 'Medicine', 'pack', 12, 9, 100, 20, true),
        ('Napa Extra', 'Medicine', 'pack', 25, 20, 80, 15, true),
        ('Omeprazole 20mg', 'Medicine', 'pack', 60, 45, 40, 10, true),
        ('Antacid Suspension', 'Medicine', 'pcs', 85, 68, 24, 6, true),
        ('Cetirizine 10mg', 'Medicine', 'pack', 30, 22, 60, 10, true),
        ('Oral Saline (ORS)', 'Medicine', 'pcs', 6, 4, 200, 40, true),
        ('Vitamin C 250mg', 'Medicine', 'pack', 40, 30, 50, 10, true),
        ('Cough Syrup 100ml', 'Medicine', 'pcs', 95, 75, 18, 5, true),
        ('Hand Sanitizer 100ml', 'Accessories', 'pcs', 80, 55, 30, 6, true),
        ('Surgical Mask (10 pcs)', 'Accessories', 'box', 60, 40, 40, 8, true),
        ('Bandage Roll', 'Accessories', 'pcs', 35, 22, 25, 5, true),
        ('BP Check', 'Service', 'service', 50, 0, 0, 0, false),
      ],
      customers: [
        ('Abdul Malek', '01711-224466', 'Lalbagh, Dhaka'),
        ('Shirin Sultana', '01922-334455', 'Azimpur, Dhaka'),
        ('Mizanur Rahman', '01633-998877', 'Chawkbazar, Dhaka'),
      ],
      expenses: [
        ('Shop rent', 'Rent', 6000, PaymentMethod.cash, 1),
        ('Electricity bill', 'Utilities', 900, PaymentMethod.mobileBanking, 6),
        ('Medicine restock', 'Stock purchase', 7500, PaymentMethod.mobileBanking, 12),
        ('Fridge repair', 'Maintenance', 600, PaymentMethod.cash, 18),
      ],
    ),
  ];

  /// One shop, written in the same order the app does it (each step is
  /// what the rules expect next):
  ///  1. shop + owner account + shop settings + owner's staff profile
  ///  2. the free trial (claim on the shop phone + subscription)
  ///  3. staff accounts (employee counter +1 each)
  ///  4. products, customers, sales and expenses
  static Future<void> _seedShop(FirebaseFirestore db, _DemoShop shop) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tenantId = db.collection(FirestoreCollections.tenants).doc().id;
    final tenantRef = db.doc(FirestoreCollections.tenantDoc(tenantId));

    // ---- 1. Shop + owner ----
    final ownerId = db.collection(FirestoreCollections.users).doc().id;
    final owner = _employee(ownerId, shop.owner, today);
    final ownerHash = await PasswordHasher.hash(demoPassword);
    final setup = db.batch()
      ..set(tenantRef, {
        'ownerId': ownerId,
        'shopName': shop.name,
        'ownerName': shop.owner.name,
        'phone': shop.phone,
        'email': shop.owner.email,
        'address': shop.address,
        'businessType': shop.businessType,
        'country': PlanCurrency.bangladesh,
        'currency': PlanCurrency.bdt,
        'employeeCount': 0,
        'subscription': ShopSubscriptionModel.initialMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      })
      ..set(db.doc(FirestoreCollections.userDoc(ownerId)), {
        ..._account(ownerId, tenantId, shop.owner).toNewMap(),
        ...ownerHash.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      })
      ..set(
        db.doc(FirestoreCollections.shopSettingsDoc(tenantId)),
        ShopSettingsModel(
          shopName: shop.name,
          ownerName: shop.owner.name,
          phone: shop.phone,
          email: shop.owner.email,
          address: shop.address,
          businessType: shop.businessType,
          currencySymbol: '৳',
          invoiceFooter: shop.footer,
        ).toMap(),
      )
      ..set(db.doc(FirestoreCollections.employeeDoc(tenantId, ownerId)), {
        ...owner.toProfileMap(),
        'createdAt': toTimestamp(owner.createdAt),
      });
    await setup.commit();

    // ---- 2. Free trial (claims the shop's phone AND email) ----
    final trial = plans.first;
    final trialBatch = db.batch()
      ..set(db.doc(FirestoreCollections.trialClaimDoc(shop.phone)), {
        'tenantId': tenantId,
        'claimedAt': FieldValue.serverTimestamp(),
      })
      ..set(db.doc(FirestoreCollections.trialClaimDoc(shop.owner.email)), {
        'tenantId': tenantId,
        'claimedAt': FieldValue.serverTimestamp(),
      })
      ..update(tenantRef, {
        'subscription': {
          'planId': trial.id,
          'planName': trial.name,
          'status': SubscriptionStatus.trial.key,
          'startedAt': FieldValue.serverTimestamp(),
          'expiresAt': toTimestamp(now.add(Duration(days: trial.durationDays))),
          'maxEmployees': trial.maxEmployees,
          'trialStartedAt': FieldValue.serverTimestamp(),
          'source': SubscriptionSource.trial.key,
          'playPurchaseToken': null,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });
    await trialBatch.commit();

    // ---- 3. Staff ----
    final team = <EmployeeModel>[owner];
    for (final account in shop.staff) {
      final id = db.collection(FirestoreCollections.users).doc().id;
      final employee = _employee(id, account, today);
      final hash = await PasswordHasher.hash(demoPassword);
      final staffBatch = db.batch()
        ..set(db.doc(FirestoreCollections.userDoc(id)), {
          ..._account(id, tenantId, account).toNewMap(),
          ...hash.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        })
        ..set(db.doc(FirestoreCollections.employeeDoc(tenantId, id)), {
          ...employee.toProfileMap(),
          'createdAt': toTimestamp(employee.createdAt),
        })
        ..update(tenantRef, {'employeeCount': FieldValue.increment(1)});
      await staffBatch.commit();
      team.add(employee);
    }

    // ---- 4. Shop data ----
    await _seedShopData(db, tenantId, shop, team, today, now);
  }

  static Future<void> _seedShopData(
    FirebaseFirestore db,
    String tenantId,
    _DemoShop shop,
    List<EmployeeModel> team,
    DateTime today,
    DateTime now,
  ) async {
    final rnd = Random(shop.seed);
    final batch = db.batch();

    // ---- Products ----
    final created = today.subtract(const Duration(days: 30));
    final products = <ProductModel>[];
    for (var i = 0; i < shop.products.length; i++) {
      final (name, category, unit, price, cost, stock, low, track) = shop.products[i];
      products.add(ProductModel(
        id: db.collection(FirestoreCollections.products(tenantId)).doc().id,
        name: name,
        category: category,
        // 89 (Bangladesh) + a per-shop block, so barcodes differ between shops.
        barcode: _ean13('89${shop.seed.toString().padLeft(2, '0')}1234${(i + 1).toString().padLeft(4, '0')}'),
        unit: unit,
        price: price.toDouble(),
        cost: cost.toDouble(),
        stock: stock.toDouble(),
        lowStockAlert: low.toDouble(),
        trackStock: track,
        createdAt: created,
        updatedAt: created,
      ));
    }
    final stock = {for (final p in products) p.id: p.stock};

    // ---- Customers ----
    final customers = [
      for (final (name, phone, address) in shop.customers)
        CustomerModel(
          id: db.collection(FirestoreCollections.customers(tenantId)).doc().id,
          name: name,
          phone: phone,
          address: address,
          createdAt: today.subtract(const Duration(days: 25)),
        ),
    ];
    final spent = {for (final c in customers) c.id: 0.0};
    final dues = {for (final c in customers) c.id: 0.0};
    final visits = {for (final c in customers) c.id: 0};
    final lastPurchase = <String, DateTime>{};

    // ---- Sales: the last 7 days, 3–6 a day ----
    for (var d = 6; d >= 0; d--) {
      final day = today.subtract(Duration(days: d));
      final count = 3 + rnd.nextInt(4);
      for (var s = 0; s < count; s++) {
        var at = day.add(Duration(hours: 9 + rnd.nextInt(12), minutes: rnd.nextInt(60)));
        if (at.isAfter(now)) at = now.subtract(Duration(minutes: (count - s) * 7));

        final items = <SaleItem>[];
        final picked = <String>{};
        final lines = 1 + rnd.nextInt(4);
        for (var l = 0; l < lines; l++) {
          final p = products[rnd.nextInt(products.length)];
          if (!picked.add(p.id)) continue;
          final qty = Catalog.fractionalUnits.contains(p.unit)
              ? 0.5 * (1 + rnd.nextInt(4))
              : (1 + rnd.nextInt(3)).toDouble();
          if (p.trackStock) {
            if (stock[p.id]! - qty < 0) continue;
            stock[p.id] = stock[p.id]! - qty;
          }
          items.add(SaleItem(productId: p.id, name: p.name, price: p.price, cost: p.cost, qty: qty, unit: p.unit));
        }
        if (items.isEmpty) continue;

        final customer = rnd.nextInt(10) < 6 ? customers[rnd.nextInt(customers.length)] : null;
        final roll = rnd.nextInt(10);
        final method = customer != null && roll == 0
            ? PaymentMethod.credit
            : roll < 6
                ? PaymentMethod.cash
                : roll < 8
                    ? PaymentMethod.mobileBanking
                    : PaymentMethod.card;

        final subtotal = items.fold<double>(0, (acc, i) => acc + i.total);
        final discount = subtotal >= 500 && rnd.nextBool() ? (subtotal * 0.05).roundToDouble() : 0.0;
        final total = subtotal - discount;
        final paid = method == PaymentMethod.credit ? (total * 0.4).roundToDouble() : total;
        final due = total - paid;
        final change = method == PaymentMethod.cash ? ((total / 100).ceil() * 100 - total).toDouble() : 0.0;
        final servedBy = team[rnd.nextInt(team.length)];

        batch.set(
          db.collection(FirestoreCollections.sales(tenantId)).doc(),
          SaleModel(
            id: '',
            invoiceNo: SellRepository.newInvoiceNo(at),
            items: items,
            subtotal: subtotal,
            discount: discount,
            total: total,
            paid: paid,
            due: due,
            change: change,
            paymentMethod: method,
            customerId: customer?.id ?? '',
            customerName: customer?.name ?? '',
            customerPhone: customer?.phone ?? '',
            employeeId: servedBy.id,
            employeeName: servedBy.name,
            note: '',
            createdAt: at,
          ).toMap(),
        );

        if (customer != null) {
          spent[customer.id] = spent[customer.id]! + total;
          dues[customer.id] = dues[customer.id]! + due;
          visits[customer.id] = visits[customer.id]! + 1;
          final last = lastPurchase[customer.id];
          if (last == null || at.isAfter(last)) lastPurchase[customer.id] = at;
        }
      }
    }

    // Products and customers are written after the sales so stock and
    // totals match the invoices. Medicines get two lots with different
    // expiry dates (one soon, one ~10 months away); Omeprazole also has an
    // expired lot to show the expiry warnings.
    for (final p in products) {
      var product = p.copyWith(stock: stock[p.id]);
      if (p.category == 'Medicine' && product.stock > 0) {
        final soon = (product.stock * 0.3).roundToDouble();
        final lots = _medicineLots(product.stock, soon, today);
        if (p.name == 'Omeprazole 20mg') {
          lots.add(StockBatch(
            id: StockBatch.newId(),
            qty: 6,
            expiryDate: today.subtract(const Duration(days: 12)),
            receivedAt: today.subtract(const Duration(days: 60)),
          ));
          product = product.copyWith(stock: product.stock + 6);
        }
        product = product.copyWith(batches: lots);
      }
      batch.set(db.doc(FirestoreCollections.productDoc(tenantId, p.id)), product.toMap());
    }
    for (final c in customers) {
      batch.set(db.doc(FirestoreCollections.customerDoc(tenantId, c.id)), {
        ...c.toNewMap(),
        'totalSpent': spent[c.id],
        'totalDue': dues[c.id],
        'visits': visits[c.id],
        'lastPurchaseAt': lastPurchase[c.id] == null ? null : toTimestamp(lastPurchase[c.id]!),
      });
    }

    // ---- Expenses: this month ----
    for (final (title, category, amount, method, dayOfMonth) in shop.expenses) {
      final date = DateTime(now.year, now.month, min(dayOfMonth, now.day), 11);
      batch.set(
        db.collection(FirestoreCollections.expenses(tenantId)).doc(),
        ExpenseModel(
          id: '',
          title: title,
          category: category,
          amount: amount.toDouble(),
          note: '',
          paymentMethod: method,
          date: date,
          createdAt: date,
        ).toMap(),
      );
    }

    await batch.commit();
  }

  static EmployeeModel _employee(String id, _DemoAccount a, DateTime today) => EmployeeModel(
        id: id,
        name: a.name,
        phone: a.phone,
        email: a.email,
        role: switch (a.role) {
          AppRole.owner => Catalog.ownerRole,
          AppRole.manager => Catalog.managerRole,
          AppRole.cashier => 'Cashier',
          AppRole.staff => 'Staff',
        },
        createdAt: today.subtract(const Duration(days: 30)),
      );

  static AppUserModel _account(String id, String tenantId, _DemoAccount a) =>
      AppUserModel(uid: id, tenantId: tenantId, role: a.role, name: a.name, email: a.email, phone: a.phone);

  /// [total] split into a lot expiring in ~20 days ([soon] units) and one
  /// expiring in ~10 months.
  static List<StockBatch> _medicineLots(double total, double soon, DateTime today) {
    final received = today.subtract(const Duration(days: 30));
    return [
      if (soon > 0)
        StockBatch(id: StockBatch.newId(), qty: soon, expiryDate: today.add(const Duration(days: 20)), receivedAt: received),
      if (total - soon > 0)
        StockBatch(
          id: StockBatch.newId(),
          qty: total - soon,
          expiryDate: DateTime(today.year, today.month + 10, 1),
          receivedAt: received,
        ),
    ];
  }

  /// Appends the EAN-13 check digit so seeded barcodes are valid.
  static String _ean13(String twelveDigits) {
    var sum = 0;
    for (var i = 0; i < 12; i++) {
      final digit = int.parse(twelveDigits[i]);
      sum += i.isEven ? digit : digit * 3;
    }
    return '$twelveDigits${(10 - sum % 10) % 10}';
  }
}

class _DemoAccount {
  final String name;
  final String email;
  final String phone;
  final AppRole role;
  const _DemoAccount(this.name, this.email, this.phone, this.role);
}

class _DemoShop {
  final String name;
  final String businessType;
  final String phone; // E.164 — also the trial-claim key, so unique per shop
  final String address;
  final String footer;
  final _DemoAccount owner;
  final List<_DemoAccount> staff;
  final int seed; // each shop's random sales differ but are repeatable
  final List<(String, String, String, num, num, num, num, bool)> products;
  final List<(String, String, String)> customers;
  final List<(String, String, num, PaymentMethod, int)> expenses;

  const _DemoShop({
    required this.name,
    required this.businessType,
    required this.phone,
    required this.address,
    required this.footer,
    required this.owner,
    required this.staff,
    required this.seed,
    required this.products,
    required this.customers,
    required this.expenses,
  });
}
