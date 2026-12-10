import 'package:flutter/foundation.dart';

import '../../../common_models/product_model.dart';
import '../../../common_models/report_summary.dart';
import '../../../common_models/sale_model.dart';

@immutable
class DashboardData {
  final ReportSummary today;
  final List<DailyTotal> week;
  final List<SaleModel> recentSales;
  final int productCount;
  final List<ProductModel> lowStock;
  final int customerCount;
  final double customersDue;

  const DashboardData({
    required this.today,
    required this.week,
    required this.recentSales,
    required this.productCount,
    required this.lowStock,
    required this.customerCount,
    required this.customersDue,
  });
}
