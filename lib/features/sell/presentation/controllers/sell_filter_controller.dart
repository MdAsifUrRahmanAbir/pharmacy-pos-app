import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../common_models/product_model.dart';

/// Search text + category filter for a product grid. UI-only state.
class ProductFilter {
  final String query;
  final String category;

  const ProductFilter({this.query = '', this.category = AppStrings.all});

  ProductFilter copyWith({String? query, String? category}) =>
      ProductFilter(query: query ?? this.query, category: category ?? this.category);

  /// Distinct categories in [products], "All" first. With
  /// [includeLowStock] "Low stock" (and "Expiring", when anything is
  /// expired or expires soon) pseudo-categories follow "All".
  static List<String> categoriesOf(List<ProductModel> products, {bool includeLowStock = false}) {
    final set = <String>{};
    for (final p in products) {
      if (p.category.trim().isNotEmpty) set.add(p.category.trim());
    }
    final list = set.toList()..sort();
    final anyExpiring = includeLowStock && products.any((p) => p.hasExpiredStock || p.isExpiringSoon);
    final anyRx = products.any((p) => p.prescriptionRequired);
    return [
      AppStrings.all,
      if (includeLowStock) AppStrings.lowStock,
      if (anyExpiring) AppStrings.expiringFilter,
      if (anyRx) AppStrings.rxFilter,
      ...list,
    ];
  }

  List<ProductModel> apply(List<ProductModel> products) {
    final q = query.trim().toLowerCase();
    return products.where((p) {
      if (category == AppStrings.lowStock) {
        if (!p.isLowStock) return false;
      } else if (category == AppStrings.expiringFilter) {
        if (!p.hasExpiredStock && !p.isExpiringSoon) return false;
      } else if (category == AppStrings.rxFilter) {
        if (!p.prescriptionRequired) return false;
      } else if (category != AppStrings.all && p.category.trim() != category) {
        return false;
      }
      return p.matches(q);
    }).toList();
  }
}

class ProductFilterController extends Notifier<ProductFilter> {
  @override
  ProductFilter build() => const ProductFilter();

  void setQuery(String q) => state = state.copyWith(query: q);
  void setCategory(String c) => state = state.copyWith(category: c);
}

/// Filter for the Sell (POS) grid.
final sellFilterProvider = NotifierProvider<ProductFilterController, ProductFilter>(ProductFilterController.new);

/// Filter for the Products tab — separate so the two tabs don't clash.
final productsFilterProvider =
    NotifierProvider<ProductFilterController, ProductFilter>(ProductFilterController.new);
