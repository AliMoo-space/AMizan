import '../../core/errors/failures.dart';
import '../../core/utils/app_dates.dart';
import '../../core/utils/money.dart';
import '../entities/financial_period.dart';

/// Pure rules of the financial-period system. No Flutter, no database.
///
/// Every rule here is unit-tested; the repository and use cases only
/// call these rules, they never re-implement them.
abstract final class PeriodRules {
  /// The period a [date] belongs to: the period whose
  /// [startDate, endDate] range contains the date (calendar days,
  /// both ends inclusive). An open period has no end, so it contains
  /// every date from its start onwards. Returns null when no period
  /// covers the date (e.g. before the first period started).
  static FinancialPeriod? resolvePeriodForDate(
    DateTime date,
    List<FinancialPeriod> periods,
  ) {
    final day = AppDates.startOfDay(date);
    for (final period in periods) {
      final start = AppDates.startOfDay(period.startDate);
      final end = period.endDate == null
          ? null
          : AppDates.startOfDay(period.endDate!);
      if (!day.isBefore(start) && (end == null || !day.isAfter(end))) {
        return period;
      }
    }
    return null;
  }

  /// Two date ranges overlap when they share at least one calendar day.
  /// A null end date means "open-ended".
  static bool rangesOverlap(
    DateTime startA,
    DateTime? endA,
    DateTime startB,
    DateTime? endB,
  ) {
    final aStart = AppDates.startOfDay(startA);
    final bStart = AppDates.startOfDay(startB);
    final aEnd = endA == null ? null : AppDates.startOfDay(endA);
    final bEnd = endB == null ? null : AppDates.startOfDay(endB);
    if (aEnd != null && aEnd.isBefore(bStart)) return false;
    if (bEnd != null && bEnd.isBefore(aStart)) return false;
    return true;
  }

  /// Validates the dates of a new period against the periods that
  /// already exist. Throws [ValidationFailure] on any violation:
  /// end before start, or overlap with an existing period.
  static void validateNewPeriodDates({
    required DateTime startDate,
    required DateTime? endDate,
    required List<FinancialPeriod> existingPeriods,
  }) {
    final start = AppDates.startOfDay(startDate);
    if (endDate != null &&
        AppDates.startOfDay(endDate).isBefore(start)) {
      throw const ValidationFailure('period_end_before_start');
    }
    for (final existing in existingPeriods) {
      if (rangesOverlap(
        start,
        endDate,
        existing.startDate,
        existing.endDate,
      )) {
        throw const ValidationFailure('period_overlaps_existing');
      }
    }
  }

  /// Default scheduled end date for a monthly cycle starting on [startDate]:
  /// one calendar month later minus one day, e.g.:
  /// - Jan 5 -> Feb 4
  /// - Feb 5 -> Mar 4
  /// - Mar 5 -> Apr 4
  /// - Dec 5 -> Jan 4 (next year)
  /// - Jan 31 -> Feb 27/28 (clamped to month end)
  static DateTime defaultEndDateFor(DateTime startDate) {
    final start = AppDates.startOfDay(startDate);
    final nextMonth = AppDates.addMonthsClamped(start, 1);
    final end = AppDates.addDays(nextMonth, -1);
    return end.isBefore(start) ? start : end;
  }

  /// The standard start date for the next period following [endDate]:
  /// the next calendar day (DST-safe).
  static DateTime nextStartDateAfter(DateTime endDate) =>
      AppDates.addDays(AppDates.startOfDay(endDate), 1);

  /// Whether closing [activePeriod] on [today] is an early closing
  /// (strictly before its scheduled end date). Returns false when the
  /// period has no scheduled end date.
  static bool isEarlyClosing({
    required FinancialPeriod activePeriod,
    required DateTime today,
  }) {
    final scheduledEnd = activePeriod.endDate;
    if (scheduledEnd == null) return false;
    return AppDates.startOfDay(today).isBefore(
      AppDates.startOfDay(scheduledEnd),
    );
  }

  /// Whether [activePeriod] is overdue for automatic closing on [today].
  /// For a period ending on Feb 4 (inclusive), automatic closing triggers
  /// once Feb 5 begins (`today > scheduledEndDate`). Legacy open-ended
  /// periods (`endDate == null`) are never auto-closed.
  static bool isOverdueForAutoClose({
    required FinancialPeriod activePeriod,
    required DateTime today,
  }) {
    if (!activePeriod.isActive) return false;
    final scheduledEnd = activePeriod.endDate;
    if (scheduledEnd == null) return false;
    return AppDates.startOfDay(today).isAfter(
      AppDates.startOfDay(scheduledEnd),
    );
  }

  /// Whether [activePeriod] has reached or passed its scheduled end date
  /// on [today] (`today >= scheduledEndDate`), so the user should be
  /// prompted to either extend it or close it and start a new cycle.
  /// Open-ended periods (`endDate == null`) never trigger the alert.
  static bool isAtOrPastScheduledEnd({
    required FinancialPeriod activePeriod,
    required DateTime today,
  }) {
    if (!activePeriod.isActive) return false;
    final scheduledEnd = activePeriod.endDate;
    if (scheduledEnd == null) return false;
    return !AppDates.startOfDay(today).isBefore(
      AppDates.startOfDay(scheduledEnd),
    );
  }

  /// Whole calendar days elapsed since [activePeriod]'s scheduled end date:
  /// - `> 0`: overdue by that many days
  /// - `0`: ends today (or period is open-ended / inactive)
  /// - `< 0`: still that many days before the scheduled end date
  static int daysPastScheduledEnd({
    required FinancialPeriod activePeriod,
    required DateTime today,
  }) {
    if (!activePeriod.isActive || activePeriod.endDate == null) return 0;
    return AppDates.daysBetween(
      AppDates.startOfDay(activePeriod.endDate!),
      AppDates.startOfDay(today),
    );
  }

  /// Computes a sensible quick-extension target date anchored to whichever
  /// is later between [today] and [activePeriod.endDate], so extending an
  /// overdue period always yields a date strictly in the future.
  static DateTime suggestedExtendedEndDate({
    required FinancialPeriod activePeriod,
    required DateTime today,
    int addDays = 0,
    int addMonths = 0,
  }) {
    final todayDay = AppDates.startOfDay(today);
    final currentEnd = activePeriod.endDate == null
        ? todayDay
        : AppDates.startOfDay(activePeriod.endDate!);
    final base = currentEnd.isAfter(todayDay) ? currentEnd : todayDay;
    if (addMonths > 0) {
      return AppDates.addMonthsClamped(base, addMonths);
    }
    return AppDates.addDays(base, addDays);
  }

  /// Validates extending [activePeriod]'s end date to [newEndDate] (or
  /// `null` to convert it to an open-ended period).
  ///
  /// Enforces:
  /// - [activePeriod] must be active (archived periods are immutable).
  /// - If [newEndDate] is non-null, it cannot be before [activePeriod.startDate],
  ///   and when [activePeriod.endDate] is already set, [newEndDate] must be
  ///   strictly later than the current scheduled end date.
  /// - The extended range must not overlap any other existing period.
  static void validateExtendEndDate({
    required FinancialPeriod activePeriod,
    required DateTime? newEndDate,
    required List<FinancialPeriod> existingPeriods,
  }) {
    if (!activePeriod.isActive) {
      throw const ValidationFailure('period_closed_immutable');
    }
    final activeStart = AppDates.startOfDay(activePeriod.startDate);
    final nextEnd = newEndDate == null ? null : AppDates.startOfDay(newEndDate);
    if (nextEnd != null) {
      if (nextEnd.isBefore(activeStart)) {
        throw const ValidationFailure('period_end_before_start');
      }
      if (activePeriod.endDate != null &&
          !nextEnd.isAfter(AppDates.startOfDay(activePeriod.endDate!))) {
        throw const ValidationFailure('period_extend_not_later');
      }
    }
    for (final other in existingPeriods) {
      if (other.id == activePeriod.id) continue;
      if (rangesOverlap(activeStart, nextEnd, other.startDate, other.endDate)) {
        throw const ValidationFailure('period_overlaps_existing');
      }
    }
  }

  /// Default proposed closing end date when opening the manual reset flow:
  /// preselects actual current local date [today], clamped to
  /// [activePeriod.startDate] if [today] is earlier than the period start.
  static DateTime defaultClosingEndDate({
    required FinancialPeriod activePeriod,
    required DateTime today,
  }) {
    final start = AppDates.startOfDay(activePeriod.startDate);
    final currentDay = AppDates.startOfDay(today);
    return currentDay.isBefore(start) ? start : currentDay;
  }

  /// Validates a period's monthly budget/salary (must be >= 0 and finite).
  static void validateBudgetMinor(int budgetMinor) {
    if (budgetMinor < 0) {
      throw const ValidationFailure('period_budget_negative');
    }
    if (budgetMinor > Money.maxAmountMinor) {
      throw const ValidationFailure('amount_too_large');
    }
  }

  /// Validates a period's opening balance (must be >= 0 and within safe bounds).
  static void validateOpeningBalanceMinor(int openingBalanceMinor) {
    if (openingBalanceMinor < 0) {
      throw const ValidationFailure('period_opening_balance_negative');
    }
    if (openingBalanceMinor > Money.maxAmountMinor) {
      throw const ValidationFailure('amount_too_large');
    }
  }

  /// Validates a manual reset with an explicit [closingEndDate] for
  /// [activePeriod] and a [newStartDate] / optional [newEndDate] for the
  /// next period.
  ///
  /// Enforces:
  /// - [closingEndDate] is not before [activePeriod.startDate].
  /// - [closingEndDate] is not before [latestActiveTransactionDate] (so no
  ///   recorded transaction in the closing period falls outside its range).
  /// - [newStartDate] is strictly after [closingEndDate].
  /// - [newEndDate] (if set) is not before [newStartDate].
  /// - Neither the closed range nor the new range overlaps any other
  ///   existing period.
  static void validateResetDates({
    required FinancialPeriod activePeriod,
    required DateTime closingEndDate,
    required DateTime newStartDate,
    DateTime? newEndDate,
    required List<FinancialPeriod> existingPeriods,
    DateTime? latestActiveTransactionDate,
  }) {
    final activeStart = AppDates.startOfDay(activePeriod.startDate);
    final closeEnd = AppDates.startOfDay(closingEndDate);
    final nextStart = AppDates.startOfDay(newStartDate);
    final nextEnd = newEndDate == null ? null : AppDates.startOfDay(newEndDate);

    if (closeEnd.isBefore(activeStart)) {
      throw const ValidationFailure('period_end_before_start');
    }
    if (latestActiveTransactionDate != null &&
        closeEnd.isBefore(AppDates.startOfDay(latestActiveTransactionDate))) {
      throw const ValidationFailure('period_close_before_last_transaction');
    }
    if (!nextStart.isAfter(closeEnd)) {
      throw const ValidationFailure('period_new_start_before_previous_end');
    }
    if (nextEnd != null && nextEnd.isBefore(nextStart)) {
      throw const ValidationFailure('period_end_before_start');
    }

    final otherPeriods = existingPeriods
        .where((p) => p.id != activePeriod.id)
        .toList();
    for (final other in otherPeriods) {
      if (rangesOverlap(activeStart, closeEnd, other.startDate, other.endDate)) {
        throw const ValidationFailure('period_overlaps_existing');
      }
      if (rangesOverlap(nextStart, nextEnd, other.startDate, other.endDate)) {
        throw const ValidationFailure('period_overlaps_existing');
      }
    }
  }

  /// Validates a reset: the new period must start strictly after the
  /// active period. When the active period has an explicit end date,
  /// the new start must be after that end date; when it has none, the
  /// new start must be after its start date (the old period is then
  /// auto-closed the day before the new start).
  static void validateResetStartDate({
    required DateTime newStartDate,
    required FinancialPeriod activePeriod,
  }) {
    final start = AppDates.startOfDay(newStartDate);
    final activeStart = AppDates.startOfDay(activePeriod.startDate);
    if (activePeriod.endDate != null) {
      if (!start.isAfter(AppDates.startOfDay(activePeriod.endDate!))) {
        throw const ValidationFailure(
          'period_new_start_before_previous_end',
        );
      }
    } else if (!start.isAfter(activeStart)) {
      throw const ValidationFailure(
        'period_new_start_before_previous_end',
      );
    }
  }

  /// The end date the active period gets when it is closed by a reset:
  /// [explicitClosingEndDate] when provided, else its explicit end date
  /// when set, otherwise the calendar day before the new period starts.
  static DateTime closingEndDateFor({
    required FinancialPeriod activePeriod,
    required DateTime newStartDate,
    DateTime? explicitClosingEndDate,
  }) {
    if (explicitClosingEndDate != null) {
      return AppDates.startOfDay(explicitClosingEndDate);
    }
    if (activePeriod.endDate != null) {
      return AppDates.startOfDay(activePeriod.endDate!);
    }
    return AppDates.addDays(AppDates.startOfDay(newStartDate), -1);
  }

  /// Available spendable balance of a period:
  /// `Opening Balance + Income - Expenses - Savings`.
  /// Monthly budget / salary is intentionally never added here.
  static int availableBalanceMinor({
    required int openingBalanceMinor,
    required int totalIncomeMinor,
    required int totalExpenseMinor,
    required int totalSavingsMinor,
  }) =>
      openingBalanceMinor +
      totalIncomeMinor -
      totalExpenseMinor -
      totalSavingsMinor;

  /// Remaining spendable balance of a period (delegates to
  /// [availableBalanceMinor]; [budgetMinor] is intentionally ignored so
  /// monthly salary/budget is never automatically added to Available Balance).
  static int remainingBudgetMinor({
    int budgetMinor = 0,
    int openingBalanceMinor = 0,
    required int totalIncomeMinor,
    required int totalExpenseMinor,
    required int totalSavingsMinor,
  }) => availableBalanceMinor(
    openingBalanceMinor: openingBalanceMinor,
    totalIncomeMinor: totalIncomeMinor,
    totalExpenseMinor: totalExpenseMinor,
    totalSavingsMinor: totalSavingsMinor,
  );

  /// Automatic savings earned when a period closes: any positive remaining
  /// available balance automatically transfers into accumulated savings;
  /// zero or negative remaining balance contributes 0.
  static int autoSavingsOnCloseMinor(int availableBalanceMinor) =>
      availableBalanceMinor > 0 ? availableBalanceMinor : 0;

  /// Closing balance of a period: remaining available balance at close.
  static int closingBalance({
    required int openingBalanceMinor,
    int budgetMinor = 0,
    required int totalIncomeMinor,
    required int totalExpenseMinor,
    int totalSavingsMinor = 0,
  }) => availableBalanceMinor(
    openingBalanceMinor: openingBalanceMinor,
    totalIncomeMinor: totalIncomeMinor,
    totalExpenseMinor: totalExpenseMinor,
    totalSavingsMinor: totalSavingsMinor,
  );

  /// Opening balance of a new period after a reset: the previous
  /// period's closing balance plus any documented opening adjustment
  /// (which may be negative, e.g. a correction).
  static int openingBalanceAfterReset({
    required int previousClosingBalanceMinor,
    required int openingAdjustmentMinor,
  }) => previousClosingBalanceMinor + openingAdjustmentMinor;

  /// Default display name for a period when the user leaves the name
  /// empty: the start date, e.g. `2026-01-05`. Locale-independent so
  /// the stored name never depends on the display language.
  static String defaultNameFor(DateTime startDate) {
    final day = AppDates.startOfDay(startDate);
    final month = day.month.toString().padLeft(2, '0');
    final date = day.day.toString().padLeft(2, '0');
    return '${day.year}-$month-$date';
  }
}
