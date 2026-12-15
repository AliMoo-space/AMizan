import '../../core/utils/app_dates.dart';
import '../entities/category.dart';
import '../entities/transaction.dart';
import '../entities/transaction_filter.dart';

/// One day's worth of transactions, for the grouped list view.
class DayGroup {
  const DayGroup({required this.day, required this.transactions});

  /// Start of the calendar day.
  final DateTime day;
  final List<Transaction> transactions;

  int get netMinor => transactions.fold<int>(
    0,
    (sum, t) => switch (t.type) {
      TransactionType.income => sum + t.amountMinor,
      TransactionType.expense => sum - t.amountMinor,
      // Savings is a transfer to savings, not an expense or income.
      TransactionType.savings => sum,
    },
  );
}

/// One category's share of the expenses in a period.
class CategoryExpense {
  const CategoryExpense({
    required this.category,
    required this.totalMinor,
    required this.share,
  });

  final Category category;

  /// Total expenses of this category, in minor units.
  final int totalMinor;

  /// Share of all expenses, 0.0–1.0.
  final double share;
}

/// One bar of the expenses chart: a day (or a week, for long periods).
class ExpenseBarPoint {
  const ExpenseBarPoint({required this.label, required this.totalMinor});

  /// Short label, e.g. `5` for a day or `Jan 5` for a week.
  final String label;

  /// Total expenses of the bucket, in minor units.
  final int totalMinor;
}

/// Pure computations over transaction lists. No Flutter, no database,
/// so every function here is unit-tested directly.
abstract final class TransactionStats {
  /// Applies [filter] to [all] and returns the matching transactions
  /// in the requested order. The list is never mutated.
  static List<Transaction> applyFilter(
    List<Transaction> all,
    TransactionFilter filter,
  ) {
    final query = filter.query.trim().toLowerCase();
    final result = all.where((t) {
      if (filter.periodId != null && t.periodId != filter.periodId) {
        return false;
      }
      if (filter.type != null && t.type != filter.type) return false;
      if (filter.categoryId != null && t.categoryId != filter.categoryId) {
        return false;
      }
      if (filter.paymentMethodId != null &&
          t.paymentMethodId != filter.paymentMethodId) {
        return false;
      }
      if (filter.from != null &&
          AppDates.startOfDay(t.date).isBefore(
            AppDates.startOfDay(filter.from!),
          )) {
        return false;
      }
      if (filter.to != null &&
          AppDates.startOfDay(t.date).isAfter(
            AppDates.startOfDay(filter.to!),
          )) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack =
            '${t.title} ${t.description ?? ''}'.toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();
    switch (filter.sort) {
      case TransactionSort.dateDesc:
        result.sort(_compareDateDesc);
      case TransactionSort.dateAsc:
        result.sort(_compareDateAsc);
      case TransactionSort.amountDesc:
        result.sort(
          (a, b) => b.amountMinor.compareTo(a.amountMinor),
        );
      case TransactionSort.amountAsc:
        result.sort(
          (a, b) => a.amountMinor.compareTo(b.amountMinor),
        );
    }
    return result;
  }

  static int _compareDateDesc(Transaction a, Transaction b) {
    final byDate = b.date.compareTo(a.date);
    return byDate == 0 ? b.id.compareTo(a.id) : byDate;
  }

  static int _compareDateAsc(Transaction a, Transaction b) {
    final byDate = a.date.compareTo(b.date);
    return byDate == 0 ? a.id.compareTo(b.id) : byDate;
  }

  /// Groups [transactions] by calendar day, newest day first.
  static List<DayGroup> groupByDay(List<Transaction> transactions) {
    final byDay = <DateTime, List<Transaction>>{};
    for (final t in transactions) {
      final day = AppDates.startOfDay(t.date);
      (byDay[day] ??= <Transaction>[]).add(t);
    }
    final days = byDay.keys.toList()
      ..sort((a, b) => b.compareTo(a));
    return days
        .map((day) => DayGroup(day: day, transactions: byDay[day]!))
        .toList();
  }

  /// Expenses per category, highest first. Transactions whose
  /// category is unknown are skipped.
  static List<CategoryExpense> expenseByCategory(
    List<Transaction> transactions,
    List<Category> categories,
  ) {
    final totals = <int, int>{};
    var grandTotal = 0;
    for (final t in transactions) {
      if (t.type != TransactionType.expense) continue;
      totals[t.categoryId] = (totals[t.categoryId] ?? 0) + t.amountMinor;
      grandTotal += t.amountMinor;
    }
    if (grandTotal <= 0) return <CategoryExpense>[];
    final byId = <int, Category>{
      for (final c in categories) c.id: c,
    };
    final result = <CategoryExpense>[];
    for (final entry in totals.entries) {
      final category = byId[entry.key];
      if (category == null) continue;
      result.add(
        CategoryExpense(
          category: category,
          totalMinor: entry.value,
          share: entry.value / grandTotal,
        ),
      );
    }
    result.sort((a, b) => b.totalMinor.compareTo(a.totalMinor));
    return result;
  }

  /// Total expense amount (in minor units) on [day].
  static int expenseTotalForDay(
    List<Transaction> transactions,
    DateTime day, {
    Set<int> excludeIds = const <int>{},
  }) {
    var sum = 0;
    for (final t in transactions) {
      if (t.type != TransactionType.expense) continue;
      if (excludeIds.contains(t.id)) continue;
      if (!AppDates.isSameDay(t.date, day)) continue;
      sum += t.amountMinor;
    }
    return sum;
  }

  /// Daily expense totals across [start]..[end] (inclusive) as chart
  /// bars. Days without expenses get a zero bar so the chart spans the
  /// whole range. When the range is longer than 31 days the totals
  /// are bucketed by week instead, so the chart stays readable.
  static List<ExpenseBarPoint> dailyExpenseBars({
    required List<Transaction> transactions,
    required DateTime start,
    required DateTime end,
  }) {
    final firstDay = AppDates.startOfDay(start);
    final lastDay = AppDates.startOfDay(end);
    if (lastDay.isBefore(firstDay)) return <ExpenseBarPoint>[];
    final days = AppDates.daysBetween(firstDay, lastDay) + 1;
    final totals = <DateTime, int>{};
    for (final t in transactions) {
      if (t.type != TransactionType.expense) continue;
      final day = AppDates.startOfDay(t.date);
      if (day.isBefore(firstDay) || day.isAfter(lastDay)) continue;
      totals[day] = (totals[day] ?? 0) + t.amountMinor;
    }
    if (days <= 31) {
      return <ExpenseBarPoint>[
        for (var i = 0; i < days; i++)
          ExpenseBarPoint(
            label: '${AppDates.addDays(firstDay, i).day}',
            totalMinor: totals[AppDates.addDays(firstDay, i)] ?? 0,
          ),
      ];
    }
    // Weekly buckets, each starting on the range's first day.
    final weeks = (days / 7).ceil();
    return <ExpenseBarPoint>[
      for (var w = 0; w < weeks; w++)
        ExpenseBarPoint(
          label:
              '${AppDates.addDays(firstDay, w * 7).day}'
              '/${AppDates.addDays(firstDay, w * 7).month}',
          totalMinor: _weekTotal(
            totals,
            AppDates.addDays(firstDay, w * 7),
            7,
          ),
        ),
    ];
  }

  static int _weekTotal(
    Map<DateTime, int> totals,
    DateTime weekStart,
    int length,
  ) {
    var sum = 0;
    for (var i = 0; i < length; i++) {
      sum += totals[AppDates.addDays(weekStart, i)] ?? 0;
    }
    return sum;
  }
}
