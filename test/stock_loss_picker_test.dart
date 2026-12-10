import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_pos/features/common_models/product_model.dart';
import 'package:pharmacy_pos/features/stock_losses/presentation/widgets/product_picker_sheet.dart';

ProductModel _p(String id, String name, {String barcode = '', String category = '', double stock = 5, bool track = true}) =>
    ProductModel(
      id: id,
      name: name,
      category: category,
      barcode: barcode,
      unit: 'pcs',
      price: 10,
      cost: 8,
      stock: stock,
      lowStockAlert: 0,
      trackStock: track,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

void main() {
  final products = [
    _p('1', 'Fresh Milk 1L', barcode: '8901234567890', category: 'Dairy'),
    _p('2', 'Rice 5kg', category: 'Grocery'),
    _p('3', 'Empty Bottle', stock: 0),
    _p('4', 'Delivery fee', track: false),
  ];

  List<String> ids(String q) => ProductPickerSheet.filter(products, q).map((p) => p.id).toList();

  test('empty query lists only stock-tracked products with stock', () {
    expect(ids(''), ['1', '2']);
  });

  test('matches name case-insensitively, partial barcode and category', () {
    expect(ids('milk'), ['1']);
    expect(ids('  RICE '), ['2']);
    expect(ids('890123'), ['1']);
    expect(ids('grocery'), ['2']);
  });

  test('never returns out-of-stock or untracked products', () {
    expect(ids('bottle'), isEmpty);
    expect(ids('delivery'), isEmpty);
  });
}
