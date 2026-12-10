import '../../core/utils/map_parsers.dart';
import 'subscription_models.dart';

/// Where a history row comes from.
enum HistorySource { trial, manual, play, admin }

/// What happened to it.
enum HistoryStatus {
  running, // trial in progress
  ended, // trial over
  pending, // waiting for approval / for Google Play payment
  approved, // manual payment accepted → plan activated
  rejected, // manual payment declined
  active, // Play: paid period
  cancelled, // Play: paid, won't renew
  expired, // Play: period ended / on hold
  failed, // Play: pending purchase never paid
  refunded, // Play: refunded / charged back
  planSet, // Pharmacy POS team set the plan
  extended; // Pharmacy POS team added days

  static HistoryStatus fromKey(String? key) =>
      HistoryStatus.values.firstWhere((s) => s.name == key, orElse: () => HistoryStatus.pending);
}

/// One row of the shop's Subscription history, merged from:
///  * `tenants/{tid}/payment_requests` — manual payments (pending /
///    approved / rejected by the Pharmacy POS team);
///  * `tenants/{tid}/subscription_history` — Google Play purchases,
///    renewals and refunds (Cloud Functions) and plan changes made by
///    the Pharmacy POS team in the admin site (`source: 'admin'`);
///  * the tenant's `subscription.trialStartedAt` — the free trial.
class SubscriptionHistoryEntry {
  final String id;
  final HistorySource source;
  final HistoryStatus status;
  final String planName;
  final DateTime at;
  final DateTime? startedAt;
  final DateTime? expiresAt;

  /// Days added (admin "Extend").
  final int? days;

  /// Manual payments only.
  final double? amount;
  final String currency;
  final String method;
  final String trxId;
  final DateTime? reviewedAt;

  const SubscriptionHistoryEntry({
    required this.id,
    required this.source,
    required this.status,
    required this.planName,
    required this.at,
    this.startedAt,
    this.expiresAt,
    this.days,
    this.amount,
    this.currency = '',
    this.method = '',
    this.trxId = '',
    this.reviewedAt,
  });

  factory SubscriptionHistoryEntry.fromPaymentRequest(Map<String, dynamic> map) {
    final status = switch (parseString(map['status'])) {
      'approved' => HistoryStatus.approved,
      'rejected' => HistoryStatus.rejected,
      _ => HistoryStatus.pending,
    };
    return SubscriptionHistoryEntry(
      id: 'manual-${parseString(map['id'])}',
      source: HistorySource.manual,
      status: status,
      // The plan actually activated (it may differ from the one asked for)
      // and its dates, saved by the admin site when approving.
      planName: parseString(map['approvedPlanName'], fallback: parseString(map['planName'])),
      at: parseDateOrNull(map['createdAt']) ?? DateTime.now(), // pending server time
      startedAt: parseDateOrNull(map['startedAt']),
      expiresAt: parseDateOrNull(map['expiresAt']),
      amount: parseDouble(map['amount']),
      currency: parseString(map['currency']),
      method: parseString(map['method']),
      trxId: parseString(map['trxId']),
      reviewedAt: parseDateOrNull(map['reviewedAt']),
    );
  }

  /// A `subscription_history` row: Google Play (Cloud Functions) or the
  /// admin site (`source: 'admin'`). Rows without a source are Play's.
  factory SubscriptionHistoryEntry.fromPlayEvent(Map<String, dynamic> map) {
    final admin = parseString(map['source']) == 'admin';
    final rawDays = map['days'];
    return SubscriptionHistoryEntry(
      id: '${admin ? 'admin' : 'play'}-${parseString(map['id'])}',
      source: admin ? HistorySource.admin : HistorySource.play,
      status: HistoryStatus.fromKey(parseString(map['status'])),
      planName: parseString(map['planName']),
      at: parseDateOrNull(map['createdAt']) ?? DateTime.now(),
      startedAt: parseDateOrNull(map['startedAt']),
      expiresAt: parseDateOrNull(map['expiresAt']),
      days: rawDays == null ? null : parseInt(rawDays),
    );
  }

  /// The free trial, if this shop ever started one. Its end date is only
  /// known while the trial is still the current plan.
  static SubscriptionHistoryEntry? trialOf(ShopSubscriptionModel sub, DateTime now) {
    final started = sub.trialStartedAt;
    if (started == null) return null;
    final current = sub.isTrial;
    return SubscriptionHistoryEntry(
      id: 'trial',
      source: HistorySource.trial,
      status: current && sub.isUsableAt(now) ? HistoryStatus.running : HistoryStatus.ended,
      planName: current && sub.planName.isNotEmpty ? sub.planName : '',
      at: started,
      startedAt: started,
      expiresAt: current ? sub.expiresAt : null,
    );
  }

  /// Everything, newest first.
  static List<SubscriptionHistoryEntry> merge({
    required List<Map<String, dynamic>> paymentRequests,
    required List<Map<String, dynamic>> playEvents,
    required ShopSubscriptionModel subscription,
    required DateTime now,
  }) {
    final trial = trialOf(subscription, now);
    return [
      ...paymentRequests.map(SubscriptionHistoryEntry.fromPaymentRequest),
      ...playEvents.map(SubscriptionHistoryEntry.fromPlayEvent),
      ?trial,
    ]..sort((a, b) => b.at.compareTo(a.at));
  }
}
