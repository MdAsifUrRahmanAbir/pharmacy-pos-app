import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../common_models/expense_model.dart';
import '../../data/repositories/expenses_repository.dart';

enum ExpensePeriod { thisMonth, lastMonth, last3Months }

extension ExpensePeriodX on ExpensePeriod {
  String get label => switch (this) {
        ExpensePeriod.thisMonth => AppStrings.thisMonth,
        ExpensePeriod.lastMonth => AppStrings.lastMonth,
        ExpensePeriod.last3Months => AppStrings.last3Months,
      };

  (DateTime, DateTime) get range {
    final now = DateTime.now();
    return switch (this) {
      ExpensePeriod.thisMonth => (DateFormatter.startOfMonth(now), DateFormatter.startOfNextMonth(now)),
      ExpensePeriod.lastMonth => (DateTime(now.year, now.month - 1), DateFormatter.startOfMonth(now)),
      ExpensePeriod.last3Months => (DateTime(now.year, now.month - 2), DateFormatter.startOfNextMonth(now)),
    };
  }
}

class ExpensesFilter {
  final ExpensePeriod period;
  final String category;

  const ExpensesFilter({this.period = ExpensePeriod.thisMonth, this.category = AppStrings.all});

  ExpensesFilter copyWith({ExpensePeriod? period, String? category}) =>
      ExpensesFilter(period: period ?? this.period, category: category ?? this.category);
}

class ExpensesFilterController extends Notifier<ExpensesFilter> {
  @override
  ExpensesFilter build() => const ExpensesFilter();

  void setPeriod(ExpensePeriod p) => state = state.copyWith(period: p);
  void setCategory(String c) => state = state.copyWith(category: c);
}

final expensesFilterProvider =
    NotifierProvider.autoDispose<ExpensesFilterController, ExpensesFilter>(ExpensesFilterController.new);

/// Expenses for the selected period (category filtering happens on device).
final expensesInPeriodProvider = StreamProvider.autoDispose<List<ExpenseModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  final period = ref.watch(expensesFilterProvider.select((f) => f.period));
  final (start, end) = period.range;
  return ref.watch(expensesRepositoryProvider).watchExpensesBetween(start, end);
});
