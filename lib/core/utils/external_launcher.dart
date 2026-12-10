import 'package:url_launcher/url_launcher.dart';

import '../constants/app_info.dart';

/// Opens WhatsApp, the mail app or a web page. Every method returns false
/// when nothing on the device can handle it.
class ExternalLauncher {
  ExternalLauncher._();

  /// Local Bangladeshi numbers (01XXXXXXXXX) get the 880 country code;
  /// anything else is passed through as digits only.
  static String whatsAppNumber(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length == 11 && digits.startsWith('01')) return '88$digits';
    return digits;
  }

  /// Opens a chat with [phone] (or the contact picker when empty) with
  /// [text] already typed.
  static Future<bool> whatsApp({String phone = '', required String text}) {
    final number = whatsAppNumber(phone);
    final uri = Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(text)}');
    return _open(uri);
  }

  static Future<bool> email({String to = '', required String subject, required String body}) {
    // Uri(queryParameters:) encodes spaces as '+', which mail apps show
    // literally — build the query by hand instead.
    final query = 'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}';
    return _open(Uri.parse('mailto:${to.trim()}?$query'));
  }

  static Future<bool> url(String url) => _open(Uri.parse(url));

  static Future<bool> salesWhatsApp(String text) => whatsApp(phone: AppInfo.salesWhatsApp, text: text);

  static Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
