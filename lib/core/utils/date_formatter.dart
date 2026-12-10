import 'package:intl/intl.dart';

import '../constants/app_strings.dart';

class DateFormatter {
  DateFormatter._();

  static String shortDate(DateTime d) => DateFormat('dd MMM yyyy').format(d);
  static String dateTime(DateTime d) => DateFormat('dd MMM yyyy, hh:mm a').format(d);
  static String time(DateTime d) => DateFormat('hh:mm a').format(d);
  static String weekday(DateTime d) => DateFormat('EEE').format(d);
  static String dayMonth(DateTime d) => DateFormat('dd MMM').format(d);
  static String monthYear(DateTime d) => DateFormat('MMMM yyyy').format(d);
  static String stamp(DateTime d) => DateFormat('yyMMdd-HHmmss').format(d);

  /// "Today", "Yesterday" or "24 Oct 2026".
  static String relativeDay(DateTime d) {
    final now = DateTime.now();
    if (isSameDay(d, now)) return AppStrings.today;
    if (isSameDay(d, now.subtract(const Duration(days: 1)))) return AppStrings.yesterday;
    return shortDate(d);
  }

  static DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Midnight that *starts the next day* — use as an exclusive upper bound.
  static DateTime nextDay(DateTime d) => DateTime(d.year, d.month, d.day + 1);

  static DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month);

  static DateTime startOfNextMonth(DateTime d) => DateTime(d.year, d.month + 1);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Every calendar day from [start] (inclusive) to [endExclusive].
  static List<DateTime> daysBetween(DateTime start, DateTime endExclusive) {
    final days = <DateTime>[];
    var d = startOfDay(start);
    while (d.isBefore(endExclusive)) {
      days.add(d);
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return days;
  }
}
