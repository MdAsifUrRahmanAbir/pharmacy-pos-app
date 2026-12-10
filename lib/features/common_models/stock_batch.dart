import 'dart:math';

import '../../core/utils/map_parsers.dart';

/// One lot of a product on the shelf. The same product (same barcode) can
/// have several lots that expire on different dates — e.g. 40 strips of
/// Paracetamol expiring in March and 60 expiring in October.
class StockBatch {
  final String id;
  final double qty;
  final DateTime? expiryDate; // null = doesn't expire
  final DateTime receivedAt;

  const StockBatch({required this.id, required this.qty, this.expiryDate, required this.receivedAt});

  /// Id for the stock that isn't assigned to any dated lot (old products,
  /// or stock added without an expiry date).
  static const String looseId = 'loose';

  static final Random _rnd = Random();

  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rnd.nextInt(1296).toRadixString(36)}';

  bool get isExpired => expiryDate != null && daysToExpiry! < 0;

  /// Days until expiry (negative once expired); null when it doesn't expire.
  int? get daysToExpiry {
    if (expiryDate == null) return null;
    final now = DateTime.now();
    final e = expiryDate!;
    return DateTime(e.year, e.month, e.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  }

  /// Same lot date (day precision) — used to merge restocks into an
  /// existing lot instead of creating a duplicate.
  bool sameExpiryAs(DateTime? other) {
    if (expiryDate == null || other == null) return expiryDate == null && other == null;
    return expiryDate!.year == other.year && expiryDate!.month == other.month && expiryDate!.day == other.day;
  }

  /// First-expiry-first-out: soonest expiry first, undated lots last,
  /// then oldest received first.
  static int fefo(StockBatch a, StockBatch b) {
    if (a.expiryDate == null && b.expiryDate != null) return 1;
    if (a.expiryDate != null && b.expiryDate == null) return -1;
    if (a.expiryDate != null && b.expiryDate != null) {
      final c = a.expiryDate!.compareTo(b.expiryDate!);
      if (c != 0) return c;
    }
    return a.receivedAt.compareTo(b.receivedAt);
  }

  factory StockBatch.fromMap(Map<String, dynamic> map) => StockBatch(
        id: parseString(map['id'], fallback: looseId),
        qty: parseDouble(map['qty']),
        expiryDate: parseDateOrNull(map['expiryDate']),
        receivedAt: parseDate(map['receivedAt']),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'qty': qty,
        'expiryDate': expiryDate == null ? null : toTimestamp(expiryDate!),
        'receivedAt': toTimestamp(receivedAt),
      };

  StockBatch copyWith({double? qty}) =>
      StockBatch(id: id, qty: qty ?? this.qty, expiryDate: expiryDate, receivedAt: receivedAt);
}

/// How much of one lot a sale line took — stored on the invoice so the
/// receipt can print the expiry and a void can put stock back in the
/// right lot.
class BatchAllocation {
  final String batchId;
  final double qty;
  final DateTime? expiryDate;

  const BatchAllocation({required this.batchId, required this.qty, this.expiryDate});

  factory BatchAllocation.fromMap(Map<String, dynamic> map) => BatchAllocation(
        batchId: parseString(map['batchId'], fallback: StockBatch.looseId),
        qty: parseDouble(map['qty']),
        expiryDate: parseDateOrNull(map['expiryDate']),
      );

  Map<String, dynamic> toMap() => {
        'batchId': batchId,
        'qty': qty,
        'expiryDate': expiryDate == null ? null : toTimestamp(expiryDate!),
      };
}
