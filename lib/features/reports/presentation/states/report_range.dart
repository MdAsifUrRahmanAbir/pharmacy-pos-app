import 'package:flutter/foundation.dart';

import '../../../../core/utils/date_formatter.dart';

enum RangePreset { today, yesterday, last7Days, last30Days, thisMonth, custom }

/// A report period: `[start, end)`.
@immutable
class ReportRange {
  final RangePreset preset;
  final DateTime start;
  final DateTime end;

  const ReportRange({required this.preset, required this.start, required this.end});

  factory ReportRange.forPreset(RangePreset preset) {
    final now = DateTime.now();
    final today = DateFormatter.startOfDay(now);
    final tomorrow = DateFormatter.nextDay(now);
    return switch (preset) {
      RangePreset.today => ReportRange(preset: preset, start: today, end: tomorrow),
      RangePreset.yesterday =>
        ReportRange(preset: preset, start: DateTime(today.year, today.month, today.day - 1), end: today),
      RangePreset.last7Days =>
        ReportRange(preset: preset, start: DateTime(today.year, today.month, today.day - 6), end: tomorrow),
      RangePreset.last30Days =>
        ReportRange(preset: preset, start: DateTime(today.year, today.month, today.day - 29), end: tomorrow),
      RangePreset.thisMonth =>
        ReportRange(preset: preset, start: DateFormatter.startOfMonth(now), end: tomorrow),
      RangePreset.custom => ReportRange(preset: preset, start: today, end: tomorrow),
    };
  }

  int get days => end.difference(start).inDays;

  String get subtitle {
    final last = end.subtract(const Duration(days: 1));
    if (DateFormatter.isSameDay(start, last)) return DateFormatter.shortDate(start);
    return '${DateFormatter.dayMonth(start)} – ${DateFormatter.shortDate(last)}';
  }
}
