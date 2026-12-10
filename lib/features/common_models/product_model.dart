import '../../core/utils/map_parsers.dart';
import 'stock_batch.dart';

class ProductModel {
  final String id;
  final String name;
  final String category;
  final String barcode;
  final String unit;
  final double price; // selling price
  final double cost; // purchase price (for profit)
  final double stock; // total on hand, all lots
  final double lowStockAlert;
  final bool trackStock; // false for services (BP check, injection push)

  // ---- Pharmacy details (all optional) ----
  /// Generic / molecule name, e.g. "Paracetamol".
  final String genericName;

  /// Strength, e.g. "500 mg" or "4 mg/5 ml".
  final String strength;

  /// Pharma company / manufacturer, e.g. "Beximco Pharmaceuticals Ltd.".
  final String manufacturer;

  /// Shelf / rack where it is kept, e.g. "A-3".
  final String rackLocation;

  /// Sold only against a doctor's prescription (antibiotics, controlled drugs).
  final bool prescriptionRequired;

  /// Usual supplier (optional) — who this product is bought from.
  final String supplierId;
  final String supplierName;

  /// Lots with their own expiry dates, as stored. Read [stockBatches]
  /// instead — it always adds up to [stock].
  final List<StockBatch> batches;

  /// Expiry of products saved before lots existed; becomes the date of
  /// their single implicit lot.
  final DateTime? legacyExpiry;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProductModel({
    required this.id,
    required this.name,
    required this.category,
    required this.barcode,
    required this.unit,
    required this.price,
    required this.cost,
    required this.stock,
    required this.lowStockAlert,
    required this.trackStock,
    this.genericName = '',
    this.strength = '',
    this.manufacturer = '',
    this.rackLocation = '',
    this.prescriptionRequired = false,
    this.supplierId = '',
    this.supplierName = '',
    this.batches = const [],
    this.legacyExpiry,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Pharmacies watch expiry ~3 months ahead (time to return to the company).
  static const int expirySoonDays = 90;

  /// "Napa 500 mg" — the brand plus strength, unless the name already has it.
  String get displayName {
    final st = strength.trim();
    if (st.isEmpty || name.toLowerCase().contains(st.toLowerCase())) return name;
    return '$name $st';
  }

  /// Case-insensitive search across brand, generic, company, dosage form,
  /// rack and barcode. [q] must already be lower-case and trimmed.
  bool matches(String q) {
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) ||
        genericName.toLowerCase().contains(q) ||
        manufacturer.toLowerCase().contains(q) ||
        category.toLowerCase().contains(q) ||
        strength.toLowerCase().contains(q) ||
        rackLocation.toLowerCase().contains(q) ||
        barcode.toLowerCase().contains(q);
  }

  /// The lots on hand, soonest expiry first, always summing to [stock].
  ///
  /// `stock` is the source of truth (it is changed with atomic increments
  /// by sales, voids and older app versions); the lot list is reconciled
  /// against it: missing stock becomes an undated "loose" lot, surplus lot
  /// quantity is trimmed first-expiry-first-out.
  List<StockBatch> get stockBatches {
    if (!trackStock) return const [];
    final list = [for (final b in batches) if (b.qty > 0) b]..sort(StockBatch.fefo);
    final sum = list.fold<double>(0, (s, b) => s + b.qty);
    final onHand = stock < 0 ? 0.0 : stock;
    if (onHand > sum + 0.0001) {
      final extra = onHand - sum;
      final i = list.indexWhere((b) => b.id == StockBatch.looseId);
      if (i >= 0) {
        list[i] = list[i].copyWith(qty: list[i].qty + extra);
      } else {
        list.add(StockBatch(
          id: StockBatch.looseId,
          qty: extra,
          expiryDate: batches.isEmpty ? legacyExpiry : null,
          receivedAt: createdAt,
        ));
      }
      list.sort(StockBatch.fefo);
      return list;
    }
    if (sum > onHand + 0.0001) return takeStock(sum - onHand, from: list).remaining;
    return list;
  }

  /// Takes [qty] out of the lots: unexpired lots first-expiry-first-out,
  /// expired ones only if nothing else is left — or, with [expiredFirst]
  /// (writing off expired stock), the expired lots first.
  ({List<StockBatch> remaining, List<BatchAllocation> taken}) takeStock(
    double qty, {
    List<StockBatch>? from,
    bool expiredFirst = false,
  }) {
    final lots = [...(from ?? stockBatches)];
    final fresh = lots.where((b) => !b.isExpired);
    final expired = lots.where((b) => b.isExpired);
    final order = expiredFirst ? [...expired, ...fresh] : [...fresh, ...expired];
    final taken = <BatchAllocation>[];
    var left = qty;
    for (final b in order) {
      if (left <= 0.0001) break;
      final take = b.qty < left ? b.qty : left;
      taken.add(BatchAllocation(batchId: b.id, qty: take, expiryDate: b.expiryDate));
      left -= take;
      final i = lots.indexWhere((x) => x.id == b.id);
      lots[i] = b.copyWith(qty: b.qty - take);
    }
    return (remaining: [for (final b in lots) if (b.qty > 0.0001) b], taken: taken);
  }

  /// The lots after putting [allocations] back (a voided sale, an undone
  /// stock loss): each into the lot it came from, re-created if that lot
  /// is gone.
  List<StockBatch> returnStock(List<BatchAllocation> allocations, {required DateTime receivedAt}) {
    final lots = [...stockBatches];
    for (final a in allocations) {
      final i = lots.indexWhere((b) => b.id == a.batchId);
      if (i >= 0) {
        lots[i] = lots[i].copyWith(qty: lots[i].qty + a.qty);
      } else {
        lots.add(StockBatch(id: a.batchId, qty: a.qty, expiryDate: a.expiryDate, receivedAt: receivedAt));
      }
    }
    return lots;
  }

  double get expiredQty => stockBatches.where((b) => b.isExpired).fold<double>(0, (s, b) => s + b.qty);

  /// What can actually be sold — expired lots are held back.
  double get sellableStock => trackStock ? stock - expiredQty : double.infinity;

  /// Earliest expiry among the lots still on hand.
  DateTime? get nextExpiry {
    for (final b in stockBatches) {
      if (b.expiryDate != null) return b.expiryDate;
    }
    return null;
  }

  /// Earliest expiry among the lots that can still be sold.
  DateTime? get nextSellableExpiry {
    for (final b in stockBatches) {
      if (b.expiryDate != null && !b.isExpired) return b.expiryDate;
    }
    return null;
  }

  bool get hasExpiredStock => expiredQty > 0.0001;
  bool get hasDatedStock => stockBatches.any((b) => b.expiryDate != null);

  bool get isExpiringSoon => stockBatches.any((b) {
        final d = b.daysToExpiry;
        return d != null && d >= 0 && d <= expirySoonDays;
      });

  bool get isOutOfStock => trackStock && sellableStock <= 0;
  bool get isLowStock => trackStock && sellableStock <= lowStockAlert;
  double get margin => price - cost;

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    final raw = map['batches'];
    return ProductModel(
      id: parseString(map['id']),
      name: parseString(map['name']),
      category: parseString(map['category'], fallback: 'General'),
      barcode: parseString(map['barcode']),
      unit: parseString(map['unit'], fallback: 'pcs'),
      price: parseDouble(map['price']),
      cost: parseDouble(map['cost']),
      stock: parseDouble(map['stock']),
      lowStockAlert: parseDouble(map['lowStockAlert'], fallback: 5),
      trackStock: parseBool(map['trackStock'], fallback: true),
      genericName: parseString(map['genericName']),
      strength: parseString(map['strength']),
      manufacturer: parseString(map['manufacturer']),
      rackLocation: parseString(map['rackLocation']),
      prescriptionRequired: parseBool(map['prescriptionRequired']),
      supplierId: parseString(map['supplierId']),
      supplierName: parseString(map['supplierName']),
      batches: raw is List
          ? raw.whereType<Map>().map((m) => StockBatch.fromMap(Map<String, dynamic>.from(m))).toList()
          : const [],
      legacyExpiry: parseDateOrNull(map['expiryDate']),
      createdAt: parseDate(map['createdAt']),
      updatedAt: parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name.trim(),
        'nameLower': name.trim().toLowerCase(),
        'category': category.trim(),
        'barcode': barcode.trim(),
        'unit': unit,
        'price': price,
        'cost': cost,
        'stock': stock,
        'lowStockAlert': lowStockAlert,
        'trackStock': trackStock,
        'genericName': genericName.trim(),
        'genericLower': genericName.trim().toLowerCase(),
        'strength': strength.trim(),
        'manufacturer': manufacturer.trim(),
        'rackLocation': rackLocation.trim(),
        'prescriptionRequired': prescriptionRequired,
        'supplierId': supplierId,
        'supplierName': supplierName,
        ...lotFields(stockBatches),
        'createdAt': toTimestamp(createdAt),
        'updatedAt': toTimestamp(updatedAt),
      };

  /// The lot list plus `expiryDate` (soonest expiry on hand, kept for
  /// quick reading and older app versions). Null clears the old date.
  static Map<String, dynamic> lotFields(List<StockBatch> lots) {
    final sorted = [for (final b in lots) if (b.qty > 0.0001) b]..sort(StockBatch.fefo);
    DateTime? next;
    for (final b in sorted) {
      if (b.expiryDate != null) {
        next = b.expiryDate;
        break;
      }
    }
    return {
      'batches': sorted.map((b) => b.toMap()).toList(),
      'expiryDate': next == null ? null : toTimestamp(next),
    };
  }

  ProductModel copyWith({
    String? id,
    String? name,
    String? category,
    String? barcode,
    String? unit,
    double? price,
    double? cost,
    double? stock,
    double? lowStockAlert,
    bool? trackStock,
    String? genericName,
    String? strength,
    String? manufacturer,
    String? rackLocation,
    bool? prescriptionRequired,
    String? supplierId,
    String? supplierName,
    List<StockBatch>? batches,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      barcode: barcode ?? this.barcode,
      unit: unit ?? this.unit,
      price: price ?? this.price,
      cost: cost ?? this.cost,
      stock: stock ?? this.stock,
      lowStockAlert: lowStockAlert ?? this.lowStockAlert,
      trackStock: trackStock ?? this.trackStock,
      genericName: genericName ?? this.genericName,
      strength: strength ?? this.strength,
      manufacturer: manufacturer ?? this.manufacturer,
      rackLocation: rackLocation ?? this.rackLocation,
      prescriptionRequired: prescriptionRequired ?? this.prescriptionRequired,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      batches: batches ?? this.batches,
      legacyExpiry: legacyExpiry,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
