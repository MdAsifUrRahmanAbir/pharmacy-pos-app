import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_pos/features/common_models/app_user_model.dart';
import 'package:pharmacy_pos/features/common_models/product_model.dart';
import 'package:pharmacy_pos/features/medicine_catalog/data/medicine_catalog_repository.dart';

ProductModel _med({String name = 'Napa', String strength = '500 mg', bool rx = false}) => ProductModel(
  id: 'p1',
  name: name,
  category: 'Tablet',
  barcode: '8941',
  unit: 'tablet',
  price: 1.2,
  cost: 0.9,
  stock: 100,
  lowStockAlert: 10,
  trackStock: true,
  genericName: 'Paracetamol',
  strength: strength,
  manufacturer: 'Beximco Pharmaceuticals Ltd.',
  rackLocation: 'A-3',
  prescriptionRequired: rx,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  group('medicine model', () {
    test('displayName adds the strength unless the name already has it', () {
      expect(_med().displayName, 'Napa 500 mg');
      expect(_med(name: 'Napa 500 mg').displayName, 'Napa 500 mg');
      expect(_med(strength: '').displayName, 'Napa');
    });

    test('search matches brand, generic, company, rack and barcode', () {
      final m = _med();
      for (final q in ['napa', 'paracet', 'beximco', 'a-3', '8941', 'tablet']) {
        expect(m.matches(q), isTrue, reason: q);
      }
      expect(m.matches('omeprazole'), isFalse);
    });

    test('pharmacy fields round-trip through a map', () {
      final back = ProductModel.fromMap({..._med(rx: true).toMap(), 'id': 'p1'});
      expect(back.genericName, 'Paracetamol');
      expect(back.strength, '500 mg');
      expect(back.manufacturer, 'Beximco Pharmaceuticals Ltd.');
      expect(back.rackLocation, 'A-3');
      expect(back.prescriptionRequired, isTrue);
    });

    test('old products without pharmacy fields still load', () {
      final old = ProductModel.fromMap({'id': 'x', 'name': 'Old', 'price': 5, 'stock': 2});
      expect(old.genericName, isEmpty);
      expect(old.prescriptionRequired, isFalse);
      expect(old.displayName, 'Old');
    });

    test('pharmacist sells with cashier permissions', () {
      expect(AppRole.fromLabel('Pharmacist'), AppRole.cashier);
    });
  });

  group('medicine database', () {
    test('parses a TSV line and skips the header', () {
      expect(MedicineEntry.parse('# brand\tcategory'), isNull);
      final e = MedicineEntry.parse(
        'Napa\tTablet\tTablet\tParacetamol\t500 mg\tBeximco Pharmaceuticals Ltd.\t1.2\ttablet\t200\t',
      )!;
      expect(e.brand, 'Napa');
      expect(e.mrp, 1.2);
      expect(e.packSize, 200);
    });

    test('bundled asset loads and brand prefix matches rank first', () {
      final raw = File('assets/data/medicines.tsv').readAsStringSync();
      final entries = [for (final l in raw.split('\n')) ?MedicineEntry.parse(l)];
      expect(entries.length, greaterThan(20000));
      final db = MedicineCatalog(entries);
      final napa = db.search('napa');
      expect(napa, isNotEmpty);
      expect(napa.first.brand.toLowerCase(), startsWith('napa'));
      final byGeneric = db.search('omeprazole');
      expect(
        byGeneric.every(
          (e) =>
              e.generic.toLowerCase().contains('omeprazole') ||
              e.brand.toLowerCase().contains('omeprazole') ||
              e.manufacturer.toLowerCase().contains('omeprazole'),
        ),
        isTrue,
      );
      expect(db.search(''), isEmpty);
    });
  });
}
