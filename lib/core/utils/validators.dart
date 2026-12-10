import '../constants/app_strings.dart';

/// Form validators. Messages come from [AppStrings].
class Validators {
  Validators._();

  static String? required(String? value) {
    if (value == null || value.trim().isEmpty) return AppStrings.errRequired;
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return AppStrings.errRequired;
    final ok = RegExp(r'^[\w\.\-+]+@[\w\-]+(\.[\w\-]+)+$').hasMatch(value.trim());
    return ok ? null : AppStrings.errEmail;
  }

  static String? optionalEmail(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return email(value);
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) return AppStrings.errRequired;
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.length >= 6 ? null : AppStrings.errPhone;
  }

  static String? optionalPhone(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return phone(value);
  }

  static String? positiveNumber(String? value) {
    final n = double.tryParse((value ?? '').trim());
    if (n == null) return AppStrings.errNumber;
    if (n <= 0) return AppStrings.errPositive;
    return null;
  }

  static String? nonNegativeNumber(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final n = double.tryParse(value.trim());
    if (n == null) return AppStrings.errNumber;
    if (n < 0) return AppStrings.errNonNegative;
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return AppStrings.errRequired;
    if (value.length < 6) return AppStrings.errPasswordLength;
    return null;
  }

  /// For edit forms: empty means "keep the current password".
  static String? optionalPassword(String? value) {
    if (value == null || value.isEmpty) return null;
    return password(value);
  }

  static double toDouble(String text, {double fallback = 0}) =>
      double.tryParse(text.trim()) ?? fallback;
}
