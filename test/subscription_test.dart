import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_pos/core/session/auth_session_state.dart';
import 'package:pharmacy_pos/core/utils/phone_utils.dart';
import 'package:pharmacy_pos/core/utils/server_clock.dart';
import 'package:pharmacy_pos/features/common_models/app_config_model.dart';
import 'package:pharmacy_pos/features/common_models/app_user_model.dart';
import 'package:pharmacy_pos/features/common_models/subscription_history_model.dart';
import 'package:pharmacy_pos/features/common_models/subscription_models.dart';
import 'package:pharmacy_pos/features/common_models/tenant_model.dart';

void main() {
  group('SubscriptionPlanModel.fromMap', () {
    test('parses every field of a seeded plan', () {
      final plan = SubscriptionPlanModel.fromMap({
        'id': 'yearly',
        'name': 'Yearly',
        'durationDays': 365,
        'priceUSD': 17.99,
        'maxEmployees': null,
        'badge': 'Save 25% · Most popular',
        'features': ['A', 'B'],
        'highlight': true,
        'sortOrder': 3,
        'active': true,
        'playProductId': 'mini_pos_pro',
        'playBasePlanId': 'yearly',
      });
      expect(plan.id, 'yearly');
      expect(plan.durationDays, 365);
      expect(plan.durationMonths, 12);
      expect(plan.price, 17.99, reason: 'old priceUSD docs still read');
      expect(plan.isUnlimitedEmployees, isTrue);
      expect(plan.features, ['A', 'B']);
      expect(plan.highlight, isTrue);
      expect(plan.isTrial, isFalse);
      expect(plan.isOneTimePurchase, isFalse);
    });

    test('is tolerant of missing and oddly typed fields', () {
      final plan = SubscriptionPlanModel.fromMap({
        'id': 'free_trial',
        'durationDays': '30',
        'priceUSD': '0',
        'maxEmployees': 2.0,
        'features': 'not a list',
      });
      expect(plan.durationDays, 30);
      expect(plan.maxEmployees, 2);
      expect(plan.features, isEmpty);
      expect(plan.active, isTrue);
      expect(plan.isTrial, isTrue, reason: 'free_trial is a trial even without isTrial');
    });

    test('reads the legacy durationMonths field', () {
      final plan = SubscriptionPlanModel.fromMap({'id': 'm', 'durationMonths': 6, 'priceUSD': 9.99});
      expect(plan.durationDays, 180);
      expect(plan.durationMonths, 6);
    });

    test('writes a currency-neutral price, with the seed version', () {
      const plan = SubscriptionPlanModel(id: 'monthly', name: 'Monthly', durationDays: 30, price: 1.99);
      final map = plan.toMap();
      expect(map['price'], 1.99);
      expect(map.containsKey('priceUSD'), isFalse);
      expect(map.containsKey('priceBDT'), isFalse);
      expect(map['seedVersion'], SubscriptionPlanModel.currentSeedVersion);
    });

    test('a new price field wins over the old priceUSD', () {
      final plan = SubscriptionPlanModel.fromMap({'id': 'm', 'durationDays': 30, 'price': 199, 'priceUSD': 1.99});
      expect(plan.price, 199);
    });

    test('3 years is a one-time product', () {
      final plan = SubscriptionPlanModel.fromMap({'id': 'three_years', 'durationDays': 1095, 'playProductId': 'x'});
      expect(plan.isOneTimePurchase, isTrue);
      expect(plan.durationMonths, 36);
    });
  });

  group('price and currency', () {
    const plan = SubscriptionPlanModel(id: 'half', name: 'Half', durationDays: 182, price: 9.99);

    test('plans are USD for everyone; shops keep their own sales currency', () {
      expect(plan.price, 9.99);
      expect(const SubscriptionCurrency().symbol, r'$', reason: 'default until the admin picks one');
      expect(PlanCurrency.symbolFor('BD'), '৳');
      expect(PlanCurrency.symbolFor('US'), r'$');
      expect(PlanCurrency.codeFor('BD'), 'BDT');
      expect(PlanCurrency.codeFor('AE'), 'USD');
    });

    test('per-month equivalent', () {
      expect(plan.durationMonths, 6);
      expect(plan.perMonth, closeTo(1.665, 0.001));
    });
  });

  group('ShopSubscriptionModel', () {
    final now = DateTime(2026, 10, 29, 12);

    ShopSubscriptionModel sub({required DateTime? expiresAt, String status = 'trial', int? max}) =>
        ShopSubscriptionModel.fromMap({
          'planId': 'free_trial',
          'status': status,
          'expiresAt': expiresAt == null ? null : Timestamp.fromDate(expiresAt),
          'maxEmployees': max,
          'source': 'trial',
        });

    test('days left by calendar date', () {
      expect(sub(expiresAt: DateTime(2026, 11, 1, 8)).daysLeftAt(now), 3);
      expect(sub(expiresAt: DateTime(2026, 10, 29, 23)).daysLeftAt(now), 0);
      expect(sub(expiresAt: DateTime(2026, 10, 20)).daysLeftAt(now), -9);
      expect(sub(expiresAt: null).daysLeftAt(now), isNull);
    });

    test('usable only before expiresAt (same check as the rules)', () {
      expect(sub(expiresAt: now.add(const Duration(minutes: 1))).isUsableAt(now), isTrue);
      expect(sub(expiresAt: now.subtract(const Duration(minutes: 1))).isUsableAt(now), isFalse);
      expect(sub(expiresAt: null, status: 'none').isUsableAt(now), isFalse);
    });

    test('a plan past its end date reads as expired', () {
      final s = sub(expiresAt: now.subtract(const Duration(days: 1)), status: 'active');
      expect(s.effectiveStatusAt(now), SubscriptionStatus.expired);
      expect(sub(expiresAt: null, status: 'none').effectiveStatusAt(now), SubscriptionStatus.none);
      expect(sub(expiresAt: null, status: 'pending_payment').effectiveStatusAt(now), SubscriptionStatus.pendingPayment);
    });

    test('employee limit', () {
      expect(sub(expiresAt: now, max: 2).canAddEmployee(1), isTrue);
      expect(sub(expiresAt: now, max: 2).canAddEmployee(2), isFalse);
      expect(sub(expiresAt: now).canAddEmployee(500), isTrue, reason: 'null = unlimited');
    });

    test('trialUsed comes from trialStartedAt', () {
      expect(const ShopSubscriptionModel().trialUsed, isFalse);
      expect(ShopSubscriptionModel(trialStartedAt: now).trialUsed, isTrue);
    });
  });

  group('AuthSessionState', () {
    tearDown(() => ServerClock.offset = Duration.zero);

    AuthSessionState session({required DateTime expiresAt, int count = 0, int? max = 2}) => AuthSessionState(
          status: SessionStatus.ready,
          uid: 'u1',
          user: const AppUserModel(uid: 'u1', tenantId: 'u1', role: AppRole.owner),
          tenant: TenantModel(
            id: 'u1',
            employeeCount: count,
            subscription: ShopSubscriptionModel(
              planId: 'free_trial',
              status: SubscriptionStatus.trial,
              expiresAt: expiresAt,
              maxEmployees: max,
            ),
          ),
        );

    test('read-only once expired, judged by the server clock', () {
      final expires = DateTime.now().add(const Duration(hours: 2));
      expect(session(expiresAt: expires).isReadOnly, isFalse);
      // The device clock is 3 hours behind the server.
      ServerClock.offset = const Duration(hours: 3);
      expect(session(expiresAt: expires).isReadOnly, isTrue);
    });

    test('canAddEmployee uses employeeCount vs maxEmployees', () {
      final later = DateTime.now().add(const Duration(days: 10));
      expect(session(expiresAt: later, count: 1).canAddEmployee, isTrue);
      expect(session(expiresAt: later, count: 2).canAddEmployee, isFalse);
      expect(session(expiresAt: later, count: 9, max: null).canAddEmployee, isTrue);
    });

    test('a new shop needs a subscription', () {
      const s = AuthSessionState(
        status: SessionStatus.ready,
        user: AppUserModel(uid: 'u1', tenantId: 'u1', role: AppRole.owner),
        tenant: TenantModel(id: 'u1'),
      );
      expect(s.needsSubscription, isTrue);
      expect(s.isReadOnly, isTrue);
    });

    test('inactive users get no tenant id', () {
      const s = AuthSessionState(user: AppUserModel(uid: 'e', tenantId: 't', role: AppRole.cashier, active: false));
      expect(s.tenantId, isNull);
    });
  });

  group('roles', () {
    test('form labels map to permission levels', () {
      expect(AppRole.fromLabel('Owner'), AppRole.owner);
      expect(AppRole.fromLabel('Manager'), AppRole.manager);
      expect(AppRole.fromLabel('Cashier'), AppRole.cashier);
      expect(AppRole.fromLabel('Salesperson'), AppRole.staff);
      expect(AppRole.manager.canManageShop, isTrue);
      expect(AppRole.manager.canManageStaff, isFalse);
      expect(AppRole.cashier.canManageShop, isFalse);
    });
  });

  group('PhoneUtils.toE164', () {
    test('Bangladesh numbers with or without the trunk 0', () {
      expect(PhoneUtils.toE164('+880', '01712-345678'), '+8801712345678');
      expect(PhoneUtils.toE164('+880', '1712345678'), '+8801712345678');
      expect(PhoneUtils.toE164('880', '8801712345678'), '+8801712345678');
      expect(PhoneUtils.toE164('+91', '+91 98765 43210'), '+919876543210');
      expect(PhoneUtils.isValidE164('+8801712345678'), isTrue);
      expect(PhoneUtils.isValidE164('+88017'), isFalse);
    });
  });

  group('SubscriptionCurrency (set in the admin site)', () {
    test('reads code + symbol from app_config/public', () {
      final c = AppConfigModel.fromMap({
        'subscriptionCurrency': {'code': 'bdt', 'symbol': '৳'},
      });
      expect(c.subscriptionCurrency.code, 'BDT');
      expect(c.subscriptionCurrency.symbol, '৳');
      expect(c.toMap()['subscriptionCurrency'], {'code': 'BDT', 'symbol': '৳'});
    });

    test('defaults to USD / \$, and a missing symbol falls back to the code', () {
      expect(AppConfigModel.fromMap({}).subscriptionCurrency.code, 'USD');
      expect(AppConfigModel.fromMap(null).subscriptionCurrency.symbol, r'$');
      expect(SubscriptionCurrency.fromMap({'code': 'EUR'}).symbol, 'EUR');
    });
  });

  group('AppConfigModel', () {
    test('defaults to Play Billing and parses manual methods', () {
      expect(AppConfigModel.fromMap(null).paymentMode, PaymentMode.playBilling);
      final c = AppConfigModel.fromMap({
        'paymentMode': 'manual',
        'manualPayment': {
          'methods': [
            {'id': 'bkash', 'label': 'bKash', 'number': '017'},
          ],
        },
      });
      expect(c.paymentMode, PaymentMode.manual);
      expect(c.manualMethods.single.label, 'bKash');
      expect(c.privacyUrl, isNotEmpty);
    });
  });

  group('subscription history', () {
    final now = DateTime(2026, 11, 7);

    test('trial, manual payments and Play events merge newest first', () {
      final sub = ShopSubscriptionModel(
        planId: 'free_trial',
        planName: 'Free trial',
        status: SubscriptionStatus.pendingPayment,
        source: SubscriptionSource.trial,
        trialStartedAt: DateTime(2026, 10, 1),
        expiresAt: DateTime(2026, 11, 1), // trial over; payment waiting
      );
      final list = SubscriptionHistoryEntry.merge(
        paymentRequests: [
          {'id': 'r1', 'planName': 'Monthly', 'amount': 4.99, 'currency': 'USD', 'method': 'bKash', 'trxId': 'TX1',
           'status': 'pending', 'createdAt': Timestamp.fromDate(DateTime(2026, 11, 5))},
          {'id': 'r0', 'planName': 'Monthly', 'amount': 4.99, 'currency': 'USD', 'status': 'rejected',
           'createdAt': Timestamp.fromDate(DateTime(2026, 10, 20))},
        ],
        playEvents: [
          {'id': 'h_failed_0', 'status': 'failed', 'planName': 'Yearly', 'createdAt': Timestamp.fromDate(DateTime(2026, 10, 25))},
        ],
        subscription: sub,
        now: now,
      );
      expect(list.map((e) => e.status), [
        HistoryStatus.pending,
        HistoryStatus.failed,
        HistoryStatus.rejected,
        HistoryStatus.ended,
      ]);
      expect(list.first.source, HistorySource.manual);
      expect(list.first.trxId, 'TX1');
      expect(list.last.source, HistorySource.trial);
      // A pending payment never makes the shop usable by itself.
      expect(sub.isUsableAt(now), isFalse);
    });

    test('no trial started and nothing paid = empty', () {
      expect(
        SubscriptionHistoryEntry.merge(
          paymentRequests: const [],
          playEvents: const [],
          subscription: const ShopSubscriptionModel(),
          now: now,
        ),
        isEmpty,
      );
    });
  });
}
