/// Phone numbers in E.164 (`+8801712345678`) — the form trial claims are
/// keyed by, so one number can't be typed two ways to get two trials.
class PhoneUtils {
  PhoneUtils._();

  static const String bangladeshDialCode = '+880';

  /// Joins a dial code (`+880`) and a local number (`01712-345678`). A
  /// national trunk "0" is dropped, so 01712… and 1712… give the same
  /// result. A number typed with its own `+` is kept as is.
  static String toE164(String dialCode, String local) {
    final raw = local.trim();
    if (raw.startsWith('+')) return '+${_digits(raw)}';
    final code = _digits(dialCode);
    var number = _digits(raw);
    if (number.startsWith(code) && number.length > code.length + 6) number = number.substring(code.length);
    number = number.replaceFirst(RegExp(r'^0+'), '');
    return '+$code$number';
  }

  /// A loose sanity check: `+` then 8–15 digits.
  static bool isValidE164(String phone) => RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone);

  static String _digits(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');
}
