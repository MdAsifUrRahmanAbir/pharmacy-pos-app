import '../../core/constants/app_info.dart';
import '../../core/utils/map_parsers.dart';

/// How paid plans are bought.
enum PaymentMode {
  /// Google Play Billing — required for the Play Store build.
  playBilling('play_billing'),

  /// bKash / Nagad + admin approval — ONLY for APKs distributed outside
  /// Google Play.
  manual('manual');

  final String key;
  const PaymentMode(this.key);

  static PaymentMode fromKey(String? key) =>
      PaymentMode.values.firstWhere((m) => m.key == key, orElse: () => PaymentMode.playBilling);
}

/// The currency every subscription plan is priced in — picked in the admin
/// site, stored as `app_config/public.subscriptionCurrency`. (A shop's own
/// sales currency is separate: `tenants/{tid}.currency`.)
class SubscriptionCurrency {
  final String code; // ISO 4217, e.g. "USD", "BDT"
  final String symbol; // e.g. "$", "৳"

  const SubscriptionCurrency({this.code = 'USD', this.symbol = r'$'});

  factory SubscriptionCurrency.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const SubscriptionCurrency();
    final code = parseString(map['code']).trim().toUpperCase();
    final symbol = parseString(map['symbol']).trim();
    return SubscriptionCurrency(
      code: code.isEmpty ? 'USD' : code,
      symbol: symbol.isEmpty ? (code.isEmpty ? r'$' : code) : symbol,
    );
  }

  Map<String, dynamic> toMap() => {'code': code, 'symbol': symbol};
}

/// One way to pay in manual mode (e.g. bKash personal number).
class ManualPaymentMethod {
  final String id; // "bkash", "nagad"…
  final String label;
  final String number;

  const ManualPaymentMethod({required this.id, required this.label, required this.number});

  factory ManualPaymentMethod.fromMap(Map<String, dynamic> map) => ManualPaymentMethod(
        id: parseString(map['id']),
        label: parseString(map['label']),
        number: parseString(map['number']),
      );

  Map<String, dynamic> toMap() => {'id': id, 'label': label, 'number': number};
}

/// `app_config/public` — platform settings everyone can read.
class AppConfigModel {
  final PaymentMode paymentMode;
  final SubscriptionCurrency subscriptionCurrency;
  final String whatsappNumber; // international, digits only: 8801…
  final String whatsappMessage;
  final String termsUrl;
  final String privacyUrl;
  final String supportEmail;
  final String manualInstructions;
  final List<ManualPaymentMethod> manualMethods;

  const AppConfigModel({
    this.paymentMode = PaymentMode.playBilling,
    this.subscriptionCurrency = const SubscriptionCurrency(),
    this.whatsappNumber = '',
    this.whatsappMessage = '',
    this.termsUrl = AppInfo.termsUrl,
    this.privacyUrl = AppInfo.privacyPolicyUrl,
    this.supportEmail = '',
    this.manualInstructions = '',
    this.manualMethods = const [],
  });

  factory AppConfigModel.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const AppConfigModel();
    final manual = map['manualPayment'];
    final manualMap = manual is Map ? Map<String, dynamic>.from(manual) : const <String, dynamic>{};
    final methods = manualMap['methods'];
    return AppConfigModel(
      paymentMode: PaymentMode.fromKey(map['paymentMode'] as String?),
      subscriptionCurrency: SubscriptionCurrency.fromMap(
        map['subscriptionCurrency'] is Map ? Map<String, dynamic>.from(map['subscriptionCurrency'] as Map) : null,
      ),
      whatsappNumber: parseString(map['whatsappNumber']),
      whatsappMessage: parseString(map['whatsappMessage']),
      termsUrl: parseString(map['termsUrl'], fallback: AppInfo.termsUrl),
      privacyUrl: parseString(map['privacyUrl'], fallback: AppInfo.privacyPolicyUrl),
      supportEmail: parseString(map['supportEmail']),
      manualInstructions: parseString(manualMap['instructions']),
      manualMethods: methods is List
          ? [for (final m in methods) if (m is Map) ManualPaymentMethod.fromMap(Map<String, dynamic>.from(m))]
          : const [],
    );
  }

  Map<String, dynamic> toMap() => {
        'paymentMode': paymentMode.key,
        'subscriptionCurrency': subscriptionCurrency.toMap(),
        'whatsappNumber': whatsappNumber,
        'whatsappMessage': whatsappMessage,
        'termsUrl': termsUrl,
        'privacyUrl': privacyUrl,
        'supportEmail': supportEmail,
        'manualPayment': {
          'instructions': manualInstructions,
          'methods': [for (final m in manualMethods) m.toMap()],
        },
      };
}
