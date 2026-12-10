import '../../core/utils/map_parsers.dart';
import '../../core/utils/server_clock.dart';

/// A shop's own sales currency: Bangladesh shops sell in Taka, others in
/// USD. (Subscription plans use the currency the admin picks — see
/// [SubscriptionCurrency] in `app_config_model.dart`.)
class PlanCurrency {
  PlanCurrency._();

  static const String bangladesh = 'BD';
  static const String bdt = 'BDT';
  static const String usd = 'USD';

  static bool isBangladesh(String country) => country.trim().toUpperCase() == bangladesh;

  static String codeFor(String country) => isBangladesh(country) ? bdt : usd;

  static String symbolFor(String country) => isBangladesh(country) ? '৳' : r'$';
}

/// A Pharmacy POS plan, read from the `subscription_plans` collection so
/// prices can change from the Firebase console without an app update.
/// Nothing about a plan — price, length, employee limit — is hard-coded.
/// [price] is in the subscription currency chosen in the admin site
/// (`app_config/public.subscriptionCurrency`), the same for every plan.
class SubscriptionPlanModel {
  static const String freeTrialId = 'free_trial';

  /// Bumped when the seeded plans change shape; older seeded docs are
  /// replaced once (see `demo_seed.dart`).
  static const int currentSeedVersion = 2;

  final String id;
  final String name;
  final int durationDays;
  final double price; // in the subscription currency
  final int? maxEmployees; // null = unlimited
  final List<String> features;
  final String badge; // e.g. "Save 25% · Most popular"
  final bool highlight;
  final int sortOrder;
  final bool active;
  final bool isTrial;
  final String playProductId; // Play subscription / one-time product id
  final String playBasePlanId; // base plan inside a subscription; empty for one-time products

  const SubscriptionPlanModel({
    required this.id,
    required this.name,
    required this.durationDays,
    required this.price,
    this.maxEmployees,
    this.features = const [],
    this.badge = '',
    this.highlight = false,
    this.sortOrder = 0,
    this.active = true,
    this.isTrial = false,
    this.playProductId = '',
    this.playBasePlanId = '',
  });

  /// Whole months, for "/ 6 months" labels and the per-month price.
  int get durationMonths {
    final m = (durationDays / 30.4).round();
    return m < 1 ? 1 : m;
  }

  bool get isUnlimitedEmployees => maxEmployees == null;
  bool get isOneTimePurchase => playBasePlanId.isEmpty;

  double get perMonth => price / durationMonths;

  factory SubscriptionPlanModel.fromMap(Map<String, dynamic> map) {
    final rawFeatures = map['features'];
    final rawMax = map['maxEmployees'];
    final days = map['durationDays'] != null
        ? parseInt(map['durationDays'], fallback: 30)
        : parseInt(map['durationMonths'], fallback: 1) * 30;
    final id = parseString(map['id']);
    return SubscriptionPlanModel(
      id: id,
      name: parseString(map['name']),
      durationDays: days,
      // `priceUSD` = plans saved before the currency became configurable.
      price: parseDouble(map['price'] ?? map['priceUSD']),
      maxEmployees: rawMax == null ? null : parseInt(rawMax),
      features: rawFeatures is List ? rawFeatures.map((e) => e.toString()).toList() : const [],
      badge: parseString(map['badge']),
      highlight: parseBool(map['highlight']),
      sortOrder: parseInt(map['sortOrder']),
      active: parseBool(map['active'], fallback: true),
      isTrial: parseBool(map['isTrial'], fallback: id == freeTrialId),
      playProductId: parseString(map['playProductId']),
      playBasePlanId: parseString(map['playBasePlanId']),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'durationDays': durationDays,
        'price': price,
        'maxEmployees': maxEmployees,
        'features': features,
        'badge': badge,
        'highlight': highlight,
        'sortOrder': sortOrder,
        'active': active,
        'isTrial': isTrial,
        'playProductId': playProductId,
        'playBasePlanId': playBasePlanId,
        'seedVersion': currentSeedVersion,
      };
}

enum SubscriptionStatus {
  none('none'),
  trial('trial'),
  active('active'),
  pendingPayment('pending_payment'),
  expired('expired'),
  cancelled('cancelled');

  final String key;
  const SubscriptionStatus(this.key);

  static SubscriptionStatus fromKey(String? key) =>
      SubscriptionStatus.values.firstWhere((s) => s.key == key, orElse: () => SubscriptionStatus.none);
}

/// How a subscription was paid for.
enum SubscriptionSource {
  trial('trial'),
  play('play'),
  manual('manual');

  final String key;
  const SubscriptionSource(this.key);

  static SubscriptionSource? fromKey(String? key) =>
      SubscriptionSource.values.where((s) => s.key == key).firstOrNull;
}

/// A shop's plan: the `subscription` map on `tenants/{tenantId}`.
///
/// Only the free trial is written by the app. Paid plans are written by
/// the `verifyPlayPurchase` Cloud Function (Play) or by an admin (manual
/// payments) — never by the app itself.
class ShopSubscriptionModel {
  final String planId;
  final String planName;
  final SubscriptionStatus status;
  final DateTime? startedAt;
  final DateTime? expiresAt;
  final int? maxEmployees; // null = unlimited
  final DateTime? trialStartedAt; // set once, never cleared
  final SubscriptionSource? source;
  final String playPurchaseToken;

  const ShopSubscriptionModel({
    this.planId = '',
    this.planName = '',
    this.status = SubscriptionStatus.none,
    this.startedAt,
    this.expiresAt,
    this.maxEmployees,
    this.trialStartedAt,
    this.source,
    this.playPurchaseToken = '',
  });

  bool get trialUsed => trialStartedAt != null;
  bool get isTrial => planId == SubscriptionPlanModel.freeTrialId || source == SubscriptionSource.trial;

  /// Days left by calendar date (negative once expired); null without an
  /// end date. Uses the server-corrected clock.
  int? daysLeftAt(DateTime now) {
    if (expiresAt == null) return null;
    final e = expiresAt!;
    return DateTime(e.year, e.month, e.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  }

  int? get daysLeft => daysLeftAt(ServerClock.now());

  /// Selling, adding products etc. are allowed only before [expiresAt] —
  /// the same check the security rules make.
  bool isUsableAt(DateTime now) => expiresAt != null && expiresAt!.isAfter(now);

  bool get isUsable => isUsableAt(ServerClock.now());

  /// End date after buying a plan of [days] at [now]: the days left on the
  /// current plan (trial included) are kept and the new days start after
  /// them — the same rule the Pharmacy POS team uses when approving a payment.
  DateTime renewalEndAt(int days, DateTime now) {
    final from = isUsableAt(now) ? expiresAt! : now;
    return from.add(Duration(days: days));
  }

  /// Status corrected by the date — a plan past its end date is expired
  /// even if nobody has updated the document yet.
  SubscriptionStatus effectiveStatusAt(DateTime now) {
    if (status == SubscriptionStatus.none) return status;
    if (status == SubscriptionStatus.pendingPayment && !isUsableAt(now)) return status;
    if (expiresAt != null && !isUsableAt(now)) return SubscriptionStatus.expired;
    return status;
  }

  SubscriptionStatus get effectiveStatus => effectiveStatusAt(ServerClock.now());

  /// True when another employee may be added ([count] = current employees).
  bool canAddEmployee(int count) => maxEmployees == null || count < maxEmployees!;

  factory ShopSubscriptionModel.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const ShopSubscriptionModel();
    final rawMax = map['maxEmployees'];
    return ShopSubscriptionModel(
      planId: parseString(map['planId']),
      planName: parseString(map['planName']),
      status: SubscriptionStatus.fromKey(map['status'] as String?),
      startedAt: parseDateOrNull(map['startedAt']),
      expiresAt: parseDateOrNull(map['expiresAt']),
      maxEmployees: rawMax == null ? null : parseInt(rawMax),
      trialStartedAt: parseDateOrNull(map['trialStartedAt']),
      source: SubscriptionSource.fromKey(map['source'] as String?),
      playPurchaseToken: parseString(map['playPurchaseToken']),
    );
  }

  /// The empty subscription a new tenant starts with.
  static Map<String, dynamic> initialMap() => {
        'planId': null,
        'status': SubscriptionStatus.none.key,
        'startedAt': null,
        'expiresAt': null,
        'maxEmployees': null,
        'trialStartedAt': null,
        'source': null,
        'playPurchaseToken': null,
      };
}
