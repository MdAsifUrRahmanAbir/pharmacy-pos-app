import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/auth_session_controller.dart';
import '../../../common_models/product_model.dart';
import '../../../common_models/stock_loss_model.dart';
import '../../../expenses/presentation/controllers/expenses_controller.dart';
import '../../data/repositories/stock_losses_repository.dart';

/// Period (the same month ranges as Expenses) and reason filter.
class StockLossFilter {
  final ExpensePeriod period;
  final StockLossReason? reason; // null = all

  const StockLossFilter({this.period = ExpensePeriod.thisMonth, this.reason});

  StockLossFilter copyWith({ExpensePeriod? period, StockLossReason? reason, bool clearReason = false}) =>
      StockLossFilter(period: period ?? this.period, reason: clearReason ? null : (reason ?? this.reason));
}

class StockLossFilterController extends Notifier<StockLossFilter> {
  @override
  StockLossFilter build() => const StockLossFilter();

  void setPeriod(ExpensePeriod p) => state = state.copyWith(period: p);
  void setReason(StockLossReason? r) => state = state.copyWith(reason: r, clearReason: r == null);
}

final stockLossFilterProvider = NotifierProvider.autoDispose<StockLossFilterController, StockLossFilter>(
  StockLossFilterController.new,
);

/// Losses in the selected period (reason filtering happens on device).
final stockLossesInPeriodProvider = StreamProvider.autoDispose<List<StockLossModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  final period = ref.watch(stockLossFilterProvider.select((f) => f.period));
  final (start, end) = period.range;
  return ref.watch(stockLossesRepositoryProvider).watchBetween(start, end);
});

/// Records a loss as the signed-in user — used by Damage & waste and by
/// the Products tab's stock sheet.
Future<void> recordStockLoss(
  WidgetRef ref, {
  required ProductModel product,
  required double qty,
  required StockLossReason reason,
  String note = '',
}) {
  final session = ref.read(authSessionControllerProvider);
  return ref
      .read(stockLossesRepositoryProvider)
      .record(
        product: product,
        qty: qty,
        reason: reason,
        note: note,
        employeeId: session.uid ?? '',
        employeeName: session.user?.name ?? '',
      );
}
