import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One medicine from the bundled Bangladesh medicine database
/// (`assets/data/medicines.tsv`, ~21,600 brands). Read-only reference data
/// used to fill the Add medicine form — nothing here is stored in Firestore
/// until the pharmacy saves it as its own medicine.
@immutable
class MedicineEntry {
  final String brand;
  final String category; // normalized dosage form, matches Catalog.productCategories
  final String form; // raw dosage form, e.g. "Tablet (Extended Release)"
  final String generic;
  final String strength;
  final String manufacturer;
  final double mrp; // price per [unit], 0 when unknown
  final String unit;
  final int packSize; // units per box, 0 when unknown
  final String packLabel; // e.g. "100 ml bottle"

  const MedicineEntry({
    required this.brand,
    required this.category,
    required this.form,
    required this.generic,
    required this.strength,
    required this.manufacturer,
    required this.mrp,
    required this.unit,
    required this.packSize,
    required this.packLabel,
  });

  /// Lower-case blob searched by [MedicineCatalog.search].
  String get _haystack => '${brand.toLowerCase()} ${generic.toLowerCase()} ${manufacturer.toLowerCase()}';

  static MedicineEntry? parse(String line) {
    // Only strip the line ending: trailing tabs are empty columns.
    final clean = line.endsWith('\r') ? line.substring(0, line.length - 1) : line;
    if (clean.isEmpty || clean.startsWith('#')) return null;
    final f = clean.split('\t');
    if (f.length < 6 || f[0].trim().isEmpty) return null;
    String at(int i) => i < f.length ? f[i].trim() : '';
    return MedicineEntry(
      brand: at(0),
      category: at(1),
      form: at(2),
      generic: at(3),
      strength: at(4),
      manufacturer: at(5),
      mrp: double.tryParse(at(6)) ?? 0,
      unit: at(7).isEmpty ? 'pcs' : at(7),
      packSize: int.tryParse(at(8)) ?? 0,
      packLabel: at(9),
    );
  }
}

/// The loaded database with a fast prefix-first search.
class MedicineCatalog {
  final List<MedicineEntry> entries;
  final List<String> _brandLower;
  final List<String> _haystacks;

  MedicineCatalog(this.entries)
    : _brandLower = [for (final e in entries) e.brand.toLowerCase()],
      _haystacks = [for (final e in entries) e._haystack];

  static const String assetPath = 'assets/data/medicines.tsv';

  /// Brands starting with [query] come first, then brand / generic /
  /// company matches anywhere. Every word of the query must match.
  List<MedicineEntry> search(String query, {int limit = 60}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final words = q.split(RegExp(r'\s+'));
    final starts = <MedicineEntry>[];
    final contains = <MedicineEntry>[];
    for (var i = 0; i < entries.length; i++) {
      final h = _haystacks[i];
      if (!words.every(h.contains)) continue;
      if (_brandLower[i].startsWith(words.first)) {
        starts.add(entries[i]);
        if (starts.length >= limit) break;
      } else if (contains.length < limit) {
        contains.add(entries[i]);
      }
    }
    return [...starts, ...contains].take(limit).toList();
  }
}

List<MedicineEntry> _parseAll(String raw) {
  final out = <MedicineEntry>[];
  for (final line in raw.split('\n')) {
    final e = MedicineEntry.parse(line);
    if (e != null) out.add(e);
  }
  return out;
}

/// Loads the database once (parsed off the UI thread) and keeps it.
final medicineCatalogProvider = FutureProvider<MedicineCatalog>((ref) async {
  ref.keepAlive();
  final raw = await rootBundle.loadString(MedicineCatalog.assetPath);
  final entries = await compute(_parseAll, raw);
  return MedicineCatalog(entries);
});
