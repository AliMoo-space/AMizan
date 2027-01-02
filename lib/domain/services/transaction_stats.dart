import '../../core/utils/app_dates.dart';
import '../entities/category.dart';
import '../entities/financial_period.dart';
import '../entities/transaction.dart';
import '../entities/transaction_filter.dart';

/// One day's worth of transactions, for the grouped list view.
class DayGroup {
  const DayGroup({required this.day, required this.transactions});

  /// Start of the calendar day.
  final DateTime day;
  final List<Transaction> transactions;

  int get expenseMinor => transactions.fold<int>(
    0,
    (int sum, Transaction t) =>
        t.type == TransactionType.expense ? sum + t.amountMinor : sum,
  );

  int get incomeMinor => transactions.fold<int>(
    0,
    (int sum, Transaction t) =>
        t.type == TransactionType.income ? sum + t.amountMinor : sum,
  );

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

/// Pace status of a day's spending relative to the period's safe daily limit.
enum DailySpendingStatus {
  noSpending,
  safe,
  nearLimit,
  overLimit,
  noAllowance,
}

/// Total expenses and transaction count for a single calendar day.
class DayExpensePoint {
  const DayExpensePoint({
    required this.day,
    required this.totalExpenseMinor,
    required this.transactionCount,
  });

  final DateTime day;
  final int totalExpenseMinor;
  final int transactionCount;
}

/// Rich daily spending breakdown for a single day inside an active period.
class DailySpendingSummary {
  const DailySpendingSummary({
    required this.day,
    required this.totalExpenseMinor,
    required this.transactionCount,
    required this.expenseTransactions,
    required this.categoryBreakdown,
    required this.safeDailyAllowanceMinor,
    required this.remainingDaysInPeriod,
    required this.averageDailyExpenseMinor,
    required this.elapsedDaysInPeriod,
  });

  final DateTime day;
  final int totalExpenseMinor;
  final int transactionCount;
  final List<Transaction> expenseTransactions;
  final List<CategoryExpense> categoryBreakdown;

  /// Recommended daily spending limit based on start-of-day available balance
  /// divided by remaining days in the active period (`null` when open-ended).
  final int? safeDailyAllowanceMinor;

  /// Remaining calendar days in the active period including today (`null` when
  /// open-ended).
  final int? remainingDaysInPeriod;

  /// Average daily spending across elapsed days in the active period.
  final int averageDailyExpenseMinor;

  /// Number of elapsed calendar days in the active period (at least 1).
  final int elapsedDaysInPeriod;

  /// Ratio of day's expenses to [safeDailyAllowanceMinor] (`null` when no limit).
  double? get allowanceUsageRatio {
    final limit = safeDailyAllowanceMinor;
    if (limit == null) return null;
    if (limit <= 0) return totalExpenseMinor > 0 ? 1.5 : 0.0;
    return totalExpenseMinor / limit;
  }

  /// Positive when under the safe daily limit, negative when exceeded.
  int? get remainingAllowanceMinor {
    final limit = safeDailyAllowanceMinor;
    if (limit == null) return null;
    return limit - totalExpenseMinor;
  }

  DailySpendingStatus get status {
    if (totalExpenseMinor <= 0) return DailySpendingStatus.noSpending;
    final limit = safeDailyAllowanceMinor;
    if (limit == null) return DailySpendingStatus.noAllowance;
    if (limit <= 0 || totalExpenseMinor > limit) {
      return DailySpendingStatus.overLimit;
    }
    if (totalExpenseMinor / limit >= 0.85) {
      return DailySpendingStatus.nearLimit;
    }
    return DailySpendingStatus.safe;
  }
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

  /// Builds a rich daily spending summary for [day] including category
  /// breakdown, period daily average, and recommended daily spending limit.
  ///
  /// The safe daily allowance is anchored to the balance at the start of
  /// [today] (`availableBalanceMinor + todayExpenseMinor`) divided evenly
  /// across the remaining inclusive days of [activePeriod], so the daily
  /// target stays stable throughout the day while spending progresses.
  static DailySpendingSummary dailySpendingSummary({
    required List<Transaction> periodTransactions,
    required List<Category> categories,
    required DateTime day,
    FinancialPeriod? activePeriod,
    int? availableBalanceMinor,
    DateTime? today,
    Set<int> excludeIds = const <int>{},
  }) {
    final targetDay = AppDates.startOfDay(day);
    final todayDay = AppDates.startOfDay(today ?? DateTime.now());
    final dayExpenses = periodTransactions
        .where(
          (Transaction t) =>
              t.type == TransactionType.expense &&
              !excludeIds.contains(t.id) &&
              AppDates.isSameDay(t.date, targetDay),
        )
        .toList()
      ..sort((Transaction a, Transaction b) => b.id.compareTo(a.id));

    final dayTotal = dayExpenses.fold<int>(
      0,
      (int sum, Transaction t) => sum + t.amountMinor,
    );
    final categoryBreakdown = expenseByCategory(dayExpenses, categories);

    var elapsedDays = 1;
    var averageDailyMinor = 0;
    int? remainingDays;
    int? safeDailyAllowanceMinor;

    if (activePeriod != null) {
      final startDay = AppDates.startOfDay(activePeriod.startDate);
      final endDay = activePeriod.endDate == null
          ? null
          : AppDates.startOfDay(activePeriod.endDate!);
      final effectiveEnd = endDay == null || todayDay.isBefore(endDay)
          ? todayDay
          : endDay;
      if (!effectiveEnd.isBefore(startDay)) {
        elapsedDays = AppDates.daysBetween(startDay, effectiveEnd) + 1;
      }
      var periodExpenseSum = 0;
      for (final t in periodTransactions) {
        if (t.type != TransactionType.expense) continue;
        if (excludeIds.contains(t.id)) continue;
        final d = AppDates.startOfDay(t.date);
        if (d.isBefore(startDay) || d.isAfter(effectiveEnd)) continue;
        periodExpenseSum += t.amountMinor;
      }
      averageDailyMinor = (periodExpenseSum / elapsedDays).round();

      if (endDay != null && availableBalanceMinor != null) {
        final rawRemaining = AppDates.daysBetween(todayDay, endDay) + 1;
        remainingDays = rawRemaining < 1 ? 1 : rawRemaining;
        final todayExpense = expenseTotalForDay(
          periodTransactions,
          todayDay,
          excludeIds: excludeIds,
        );
        final startOfTodayBalance = availableBalanceMinor + todayExpense;
        safeDailyAllowanceMinor =
            startOfTodayBalance <= 0 ? 0 : startOfTodayBalance ~/ remainingDays;
      }
    }

    return DailySpendingSummary(
      day: targetDay,
      totalExpenseMinor: dayTotal,
      transactionCount: dayExpenses.length,
      expenseTransactions: dayExpenses,
      categoryBreakdown: categoryBreakdown,
      safeDailyAllowanceMinor: safeDailyAllowanceMinor,
      remainingDaysInPeriod: remainingDays,
      averageDailyExpenseMinor: averageDailyMinor,
      elapsedDaysInPeriod: elapsedDays,
    );
  }

  /// Chronological daily expense totals for the [days] calendar days ending
  /// on [endDay] (inclusive). Days without expenses have zero total.
  static List<DayExpensePoint> recentDaysExpenses({
    required List<Transaction> transactions,
    required DateTime endDay,
    int days = 7,
    Set<int> excludeIds = const <int>{},
  }) {
    if (days <= 0) return const <DayExpensePoint>[];
    final lastDay = AppDates.startOfDay(endDay);
    final firstDay = AppDates.addDays(lastDay, -(days - 1));
    final totals = <DateTime, int>{};
    final counts = <DateTime, int>{};
    for (final t in transactions) {
      if (t.type != TransactionType.expense) continue;
      if (excludeIds.contains(t.id)) continue;
      final d = AppDates.startOfDay(t.date);
      if (d.isBefore(firstDay) || d.isAfter(lastDay)) continue;
      totals[d] = (totals[d] ?? 0) + t.amountMinor;
      counts[d] = (counts[d] ?? 0) + 1;
    }
    return <DayExpensePoint>[
      for (var i = 0; i < days; i++)
        (() {
          final d = AppDates.addDays(firstDay, i);
          return DayExpensePoint(
            day: d,
            totalExpenseMinor: totals[d] ?? 0,
            transactionCount: counts[d] ?? 0,
          );
        })(),
    ];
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
