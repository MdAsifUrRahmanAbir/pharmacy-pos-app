/// App identity — change these when you rebrand (also update pubspec
/// `name`, the Android applicationId and the iOS bundle id).
class AppInfo {
  AppInfo._();

  static const String appName = 'Pharmacy POS';
  static const String version = '1.0.0';
  static const String logoAsset = 'assets/logo/logo.png';
  static const String launcherLogoAsset = 'assets/logo/app_launcher.png'; // splash

  // ---- Developer / sales contact (printed small on every invoice) ----
  static const String developer = 'AmiSysX';
  static const String salesWhatsApp = '01920780034';
  static const String website = 'amisysx.com';
  static const String websiteUrl = 'https://amisysx.com';
  static const String facebookUrl = 'https://www.facebook.com/amisysx';
  static const String facebookShort = 'fb.com/amisysx';

  // ---- Legal ----
  /// Fallback when `app_config/public.privacyUrl` isn't set.
  static const String privacyPolicyUrl =
      'https://doc-hosting.flycricket.io/shopx-pos/d4e9e46b-1c96-4f08-9269-2a41efde86b8/privacy';

  /// Fallback when `app_config/public.termsUrl` isn't set (landing/ site).
  static const String termsUrl = 'https://shopxpos.web.app/terms_of_service';
  static const String landingUrl = 'https://shopxpos.web.app';

  // ---- Payments ----
  /// Google Play Billing is built in but hidden for now: subscriptions are
  /// paid manually (bKash / Nagad) and approved by the Pharmacy POS team. Set to
  /// true (and `app_config/public.paymentMode` to `play_billing`) to switch
  /// the Play purchase flow back on.
  static const bool playBillingEnabled = false;
}
