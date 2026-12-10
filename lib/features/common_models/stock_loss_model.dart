import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/utils/map_parsers.dart';
import 'stock_batch.dart';

/// Why stock left the shelf without being sold. Stored by [key].
enum StockLossReason {
  damaged('damaged', Icons.broken_image_outlined),
  expired('expired', Icons.event_busy_outlined),
  waste('waste', Icons.delete_outline_rounded),
  lost('lost', Icons.help_outline_rounded),
  other('other', Icons.more_horiz_rounded);

  const StockLossReason(this.key, this.icon);

  final String key;
  final IconData icon;

  String get label => switch (this) {
    StockLossReason.damaged => AppStrings.lossDamaged,
    StockLossReason.expired => AppStrings.lossExpired,
    StockLossReason.waste => AppStrings.lossWaste,
    StockLossReason.lost => AppStrings.lossLost,
    StockLossReason.other => AppStrings.lossOther,
  };

  static StockLossReason fromKey(String? key) =>
      StockLossReason.values.firstWhere((r) => r.key == key, orElse: () => StockLossReason.other);
}

/// Damaged / expired / wasted / lost stock — `tenants/{tid}/stock_losses/{id}`.
/// Written in the same batch as the product's stock decrement, and never
/// edited: undoing one deletes it and puts the stock back.
class StockLossModel {
  final String id;
  final String productId;
  final String productName;
  final String unit;
  final double qty;

  /// Purchase price per unit at the time — [value] is what the shop lost.
  final double unitCost;
  final StockLossReason reason;
  final String note;

  /// Which lots the stock came out of (to restore them on undo).
  final List<BatchAllocation> batches;
  final String employeeId;
  final String employeeName;
  final DateTime createdAt;

  const StockLossModel({
    required this.id,
    required this.productId,
    required this.productName,
    required this.unit,
    required this.qty,
    required this.unitCost,
    required this.reason,
    this.note = '',
    this.batches = const [],
    this.employeeId = '',
    this.employeeName = '',
    required this.createdAt,
  });

  double get value => qty * unitCost;

  factory StockLossModel.fromMap(Map<String, dynamic> map) {
    final raw = map['batches'];
    return StockLossModel(
      id: parseString(map['id']),
      productId: parseString(map['productId']),
      productName: parseString(map['productName']),
      unit: parseString(map['unit'], fallback: 'pcs'),
      qty: parseDouble(map['qty']),
      unitCost: parseDouble(map['unitCost']),
      reason: StockLossReason.fromKey(map['reason'] as String?),
      note: parseString(map['note']),
      batches: raw is List
          ? raw.whereType<Map>().map((m) => BatchAllocation.fromMap(Map<String, dynamic>.from(m))).toList()
          : const [],
      employeeId: parseString(map['employeeId']),
      employeeName: parseString(map['employeeName']),
      createdAt: parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'productId': productId,
    'productName': productName,
    'unit': unit,
    'qty': qty,
    'unitCost': unitCost,
    'value': value,
    'reason': reason.key,
    'note': note.trim(),
    if (batches.isNotEmpty) 'batches': batches.map((b) => b.toMap()).toList(),
    'employeeId': employeeId,
    'employeeName': employeeName,
    'createdAt': toTimestamp(createdAt),
  };
}
