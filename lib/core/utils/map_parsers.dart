import 'package:cloud_firestore/cloud_firestore.dart';

/// Tolerant readers for Firestore maps, so a missing or oddly-typed field
/// never crashes a list screen.
DateTime parseDate(dynamic value, {DateTime? fallback}) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? (fallback ?? DateTime.now());
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  return fallback ?? DateTime.now();
}

DateTime? parseDateOrNull(dynamic value) => value == null ? null : parseDate(value);

double parseDouble(dynamic value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

int parseInt(dynamic value, {int fallback = 0}) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

String parseString(dynamic value, {String fallback = ''}) {
  if (value == null) return fallback;
  return value.toString();
}

bool parseBool(dynamic value, {bool fallback = false}) {
  if (value is bool) return value;
  return fallback;
}

/// DateTime → Firestore Timestamp (what range queries compare against).
Timestamp toTimestamp(DateTime date) => Timestamp.fromDate(date);
