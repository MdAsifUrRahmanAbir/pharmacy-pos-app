/// Formats money with the shop's currency symbol and South-Asian
/// (lakh-style) grouping: ৳1,60,000 / ৳12,500.50.
///
/// [symbol] is a process-wide setting updated from Shop settings at
/// startup (see `main.dart`), so widgets can simply call [format].
class CurrencyFormatter {
  CurrencyFormatter._();

  static String symbol = '৳';

  static String format(num amount, {String? symbol}) {
    final s = symbol ?? CurrencyFormatter.symbol;
    final value = amount.toDouble();
    final isWhole = value == value.roundToDouble();
    final fixed = isWhole ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
    final negative = fixed.startsWith('-');
    final unsigned = negative ? fixed.substring(1) : fixed;
    final parts = unsigned.split('.');
    final grouped = _groupSouthAsian(parts[0]);
    final decimals = parts.length > 1 ? '.${parts[1]}' : '';
    return '${negative ? '-' : ''}$s$grouped$decimals';
  }

  /// Short form for tight spaces: ৳950, ৳12.5K, ৳3.2L (lakh), ৳1.1Cr.
  static String compact(num amount, {String? symbol}) {
    final s = symbol ?? CurrencyFormatter.symbol;
    final v = amount.toDouble().abs();
    final sign = amount < 0 ? '-' : '';
    String body;
    if (v >= 10000000) {
      body = '${_trim(v / 10000000)}Cr';
    } else if (v >= 100000) {
      body = '${_trim(v / 100000)}L';
    } else if (v >= 1000) {
      body = '${_trim(v / 1000)}K';
    } else {
      body = _trim(v);
    }
    return '$sign$s$body';
  }

  /// Symbol safe for the built-in PDF font (Latin only). Non-ASCII
  /// symbols like ৳ fall back to "Tk ".
  static String pdfSymbol() {
    final ascii = symbol.codeUnits.every((c) => c < 128);
    return ascii ? symbol : 'Tk ';
  }

  /// 2 → "2", 1.5 → "1.5", 0.25 → "0.25".
  static String qty(num value) {
    final d = value.toDouble();
    if (d == d.roundToDouble()) return d.toStringAsFixed(0);
    return d.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }

  static String _trim(double v) {
    if (v == v.roundToDouble()) return v.toStringAsFixed(0);
    return v.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');
  }

  static String _groupSouthAsian(String digits) {
    if (digits.length <= 3) return digits;
    var rest = digits.substring(0, digits.length - 3);
    final groups = <String>[digits.substring(digits.length - 3)];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) groups.insert(0, rest);
    return groups.join(',');
  }
}
