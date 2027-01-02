import 'package:flutter_test/flutter_test.dart';
import 'package:amizan/core/errors/failures.dart';
import 'package:amizan/domain/entities/financial_period.dart';
import 'package:amizan/domain/entities/period_summary.dart';
import 'package:amizan/domain/entities/periods_overview.dart';
import 'package:amizan/domain/services/period_rules.dart';

FinancialPeriod period({
  int id = 1,
  DateTime? start,
  DateTime? end,
  int budget = 0,
  int opening = 0,
  PeriodStatus status = PeriodStatus.active,
}) => FinancialPeriod(
  id: id,
  name: 'Period $id',
  startDate: start ?? DateTime(2026, 1, 5),
  endDate: end,
  budgetMinor: budget,
  openingBalanceMinor: opening,
  closingBalanceMinor: null,
  status: status,
  notes: null,
  createdAt: DateTime(2026, 1, 5),
  closedAt: null,
);

void main() {
  group('resolvePeriodForDate', () {
    final periods = <FinancialPeriod>[
      period(
        id: 1,
        start: DateTime(2026, 1, 5),
        end: DateTime(2026, 2, 11),
        status: PeriodStatus.closed,
      ),
      period(id: 2, start: DateTime(2026, 2, 12)),
    ];

    test('finds the period containing the date, both ends inclusive', () {
      expect(PeriodRules.resolvePeriodForDate(DateTime(2026, 1, 5), periods)?.id, 1);
      expect(PeriodRules.resolvePeriodForDate(DateTime(2026, 2, 11), periods)?.id, 1);
      expect(PeriodRules.resolvePeriodForDate(DateTime(2026, 2, 12), periods)?.id, 2);
      expect(PeriodRules.resolvePeriodForDate(DateTime(2027, 6, 1), periods)?.id, 2);
    });

    test('returns null before the first period and inside a gap', () {
      expect(PeriodRules.resolvePeriodForDate(DateTime(2026, 1, 4), periods), isNull);
      final gapped = <FinancialPeriod>[
        period(id: 1, start: DateTime(2026, 1, 5), end: DateTime(2026, 1, 31)),
        period(id: 2, start: DateTime(2026, 2, 10)),
      ];
      expect(PeriodRules.resolvePeriodForDate(DateTime(2026, 2, 5), gapped), isNull);
    });
  });

  group('rangesOverlap', () {
    test('adjacent ranges do not overlap', () {
      expect(
        PeriodRules.rangesOverlap(
          DateTime(2026, 1, 5),
          DateTime(2026, 2, 11),
          DateTime(2026, 2, 12),
          null,
        ),
        isFalse,
      );
    });

    test('sharing one day overlaps', () {
      expect(
        PeriodRules.rangesOverlap(
          DateTime(2026, 1, 5),
          DateTime(2026, 2, 11),
          DateTime(2026, 2, 11),
          null,
        ),
        isTrue,
      );
      expect(
        PeriodRules.rangesOverlap(
          DateTime(2026, 1, 5),
          null,
          DateTime(2026, 3, 1),
          DateTime(2026, 3, 31),
        ),
        isTrue,
      );
    });
  });

  group('validateNewPeriodDates', () {
    test('end before start throws', () {
      expect(
        () => PeriodRules.validateNewPeriodDates(
          startDate: DateTime(2026, 2, 12),
          endDate: DateTime(2026, 2, 11),
          existingPeriods: const <FinancialPeriod>[],
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_end_before_start',
          ),
        ),
      );
    });

    test('overlap with an existing period throws', () {
      expect(
        () => PeriodRules.validateNewPeriodDates(
          startDate: DateTime(2026, 2, 1),
          endDate: null,
          existingPeriods: <FinancialPeriod>[
            period(start: DateTime(2026, 1, 5), end: DateTime(2026, 2, 11)),
          ],
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_overlaps_existing',
          ),
        ),
      );
    });
  });

  group('validateResetStartDate', () {
    test('new start must be after the previous explicit end date', () {
      final active = period(
        start: DateTime(2026, 1, 5),
        end: DateTime(2026, 2, 11),
      );
      expect(
        () => PeriodRules.validateResetStartDate(
          newStartDate: DateTime(2026, 2, 11),
          activePeriod: active,
        ),
        throwsA(isA<ValidationFailure>()),
      );
      // The day after the end date is fine.
      PeriodRules.validateResetStartDate(
        newStartDate: DateTime(2026, 2, 12),
        activePeriod: active,
      );
    });

    test('with no end date, new start must be after the start date', () {
      final active = period(start: DateTime(2026, 1, 5));
      expect(
        () => PeriodRules.validateResetStartDate(
          newStartDate: DateTime(2026, 1, 5),
          activePeriod: active,
        ),
        throwsA(isA<ValidationFailure>()),
      );
      PeriodRules.validateResetStartDate(
        newStartDate: DateTime(2026, 1, 6),
        activePeriod: active,
      );
    });
  });

  test('closingEndDateFor keeps an explicit end, else day before new start', () {
    expect(
      PeriodRules.closingEndDateFor(
        activePeriod: period(
          start: DateTime(2026, 1, 5),
          end: DateTime(2026, 2, 11),
        ),
        newStartDate: DateTime(2026, 2, 12),
      ),
      DateTime(2026, 2, 11),
    );
    expect(
      PeriodRules.closingEndDateFor(
        activePeriod: period(start: DateTime(2026, 1, 5)),
        newStartDate: DateTime(2026, 2, 12),
      ),
      DateTime(2026, 2, 11),
    );
  });

  test('closing and opening balance math', () {
    expect(
      PeriodRules.closingBalance(
        openingBalanceMinor: 1000000,
        totalIncomeMinor: 500000,
        totalExpenseMinor: 300000,
      ),
      1200000,
    );
    expect(
      PeriodRules.openingBalanceAfterReset(
        previousClosingBalanceMinor: 600000,
        openingAdjustmentMinor: -5000,
      ),
      595000,
    );
  });

  test('defaultNameFor uses the start date', () {
    expect(
      PeriodRules.defaultNameFor(DateTime(2026, 1, 5)),
      '2026-01-05',
    );
  });

  group('monthly cycle dates', () {
    test('defaultEndDateFor handles non-first-of-month, month/year & leap boundaries', () {
      expect(PeriodRules.defaultEndDateFor(DateTime(2026, 1, 5)), DateTime(2026, 2, 4));
      expect(PeriodRules.defaultEndDateFor(DateTime(2026, 2, 5)), DateTime(2026, 3, 4));
      expect(PeriodRules.defaultEndDateFor(DateTime(2026, 3, 5)), DateTime(2026, 4, 4));
      expect(PeriodRules.defaultEndDateFor(DateTime(2026, 12, 5)), DateTime(2027, 1, 4));
      expect(PeriodRules.defaultEndDateFor(DateTime(2026, 1, 1)), DateTime(2026, 1, 31));
      expect(PeriodRules.defaultEndDateFor(DateTime(2026, 1, 31)), DateTime(2026, 2, 27));
      expect(PeriodRules.defaultEndDateFor(DateTime(2024, 1, 31)), DateTime(2024, 2, 28));
    });

    test('nextStartDateAfter advances by one calendar day across month/year', () {
      expect(PeriodRules.nextStartDateAfter(DateTime(2026, 2, 4)), DateTime(2026, 2, 5));
      expect(PeriodRules.nextStartDateAfter(DateTime(2026, 1, 31)), DateTime(2026, 2, 1));
      expect(PeriodRules.nextStartDateAfter(DateTime(2026, 12, 31)), DateTime(2027, 1, 1));
    });
  });

  group('early closing and auto-close triggers', () {
    final scheduled = period(
      id: 1,
      start: DateTime(2026, 1, 5),
      end: DateTime(2026, 2, 4),
    );
    final openEnded = period(id: 2, start: DateTime(2026, 1, 5));

    test('isEarlyClosing is true strictly before scheduled end date', () {
      expect(
        PeriodRules.isEarlyClosing(
          activePeriod: scheduled,
          today: DateTime(2026, 2, 2),
        ),
        isTrue,
      );
      expect(
        PeriodRules.isEarlyClosing(
          activePeriod: scheduled,
          today: DateTime(2026, 2, 4),
        ),
        isFalse,
      );
      expect(
        PeriodRules.isEarlyClosing(
          activePeriod: scheduled,
          today: DateTime(2026, 2, 5),
        ),
        isFalse,
      );
      expect(
        PeriodRules.isEarlyClosing(
          activePeriod: openEnded,
          today: DateTime(2026, 1, 10),
        ),
        isFalse,
      );
    });

    test('isOverdueForAutoClose triggers once the day after endDate begins', () {
      expect(
        PeriodRules.isOverdueForAutoClose(
          activePeriod: scheduled,
          today: DateTime(2026, 2, 4),
        ),
        isFalse,
      );
      expect(
        PeriodRules.isOverdueForAutoClose(
          activePeriod: scheduled,
          today: DateTime(2026, 2, 5),
        ),
        isTrue,
      );
      expect(
        PeriodRules.isOverdueForAutoClose(
          activePeriod: openEnded,
          today: DateTime(2026, 12, 31),
        ),
        isFalse,
      );
    });

    test('defaultClosingEndDate preselects today, clamped to active start', () {
      expect(
        PeriodRules.defaultClosingEndDate(
          activePeriod: scheduled,
          today: DateTime(2026, 2, 2, 14, 30),
        ),
        DateTime(2026, 2, 2),
      );
      expect(
        PeriodRules.defaultClosingEndDate(
          activePeriod: scheduled,
          today: DateTime(2026, 1, 1),
        ),
        DateTime(2026, 1, 5),
      );
    });
  });

  group('validateResetDates', () {
    final previous = period(
      id: 1,
      start: DateTime(2025, 12, 5),
      end: DateTime(2026, 1, 4),
      status: PeriodStatus.closed,
    );
    final active = period(
      id: 2,
      start: DateTime(2026, 1, 5),
      end: DateTime(2026, 2, 4),
    );
    final existing = <FinancialPeriod>[previous, active];

    test('accepts valid early closing and adjacent next period', () {
      PeriodRules.validateResetDates(
        activePeriod: active,
        closingEndDate: DateTime(2026, 2, 2),
        newStartDate: DateTime(2026, 2, 3),
        newEndDate: DateTime(2026, 3, 2),
        existingPeriods: existing,
        latestActiveTransactionDate: DateTime(2026, 2, 1),
      );
    });

    test('rejects closingEndDate before active startDate', () {
      expect(
        () => PeriodRules.validateResetDates(
          activePeriod: active,
          closingEndDate: DateTime(2026, 1, 4),
          newStartDate: DateTime(2026, 1, 5),
          existingPeriods: existing,
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_end_before_start',
          ),
        ),
      );
    });

    test('rejects closingEndDate before latest active transaction date', () {
      expect(
        () => PeriodRules.validateResetDates(
          activePeriod: active,
          closingEndDate: DateTime(2026, 1, 20),
          newStartDate: DateTime(2026, 1, 21),
          existingPeriods: existing,
          latestActiveTransactionDate: DateTime(2026, 1, 25),
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_close_before_last_transaction',
          ),
        ),
      );
    });

    test('rejects newStartDate on or before closingEndDate', () {
      expect(
        () => PeriodRules.validateResetDates(
          activePeriod: active,
          closingEndDate: DateTime(2026, 2, 2),
          newStartDate: DateTime(2026, 2, 2),
          existingPeriods: existing,
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_new_start_before_previous_end',
          ),
        ),
      );
    });

    test('rejects newEndDate before newStartDate', () {
      expect(
        () => PeriodRules.validateResetDates(
          activePeriod: active,
          closingEndDate: DateTime(2026, 2, 2),
          newStartDate: DateTime(2026, 2, 3),
          newEndDate: DateTime(2026, 2, 2),
          existingPeriods: existing,
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_end_before_start',
          ),
        ),
      );
    });

    test('rejects overlap with an unrelated existing period', () {
      final futurePeriod = period(
        id: 3,
        start: DateTime(2026, 3, 1),
        end: DateTime(2026, 3, 31),
        status: PeriodStatus.closed,
      );
      expect(
        () => PeriodRules.validateResetDates(
          activePeriod: active,
          closingEndDate: DateTime(2026, 2, 4),
          newStartDate: DateTime(2026, 2, 5),
          newEndDate: DateTime(2026, 3, 4),
          existingPeriods: <FinancialPeriod>[previous, active, futurePeriod],
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_overlaps_existing',
          ),
        ),
      );
    });
  });

  group('opening balance, savings, available balance and total funds formulas', () {
    test('available balance strictly uses opening balance + income - expense - savings and ignores budgetMinor', () {
      final p1 = period(
        id: 1,
        start: DateTime(2026, 1, 5),
        end: DateTime(2026, 2, 4),
        budget: 1000000, // Monthly salary/budget MUST NOT be added
        opening: 500000, // EGP 5,000 opening balance
      );
      final summary = PeriodSummary(
        period: p1,
        totalIncomeMinor: 300000, // +3,000
        totalExpenseMinor: 400000, // -4,000
        totalSavingsMinor: 100000, // -1,000
        transactionCount: 3,
      );
      // 5,000 + 3,000 - 4,000 - 1,000 = 3,000 (not 13,000)
      expect(summary.availableBalanceMinor, 300000);
      expect(summary.remainingBudgetMinor, 300000);
      expect(summary.closingBalanceMinor, 300000);
    });

    test('savings transfers from available balance to accumulated savings without changing total funds', () {
      final p1 = period(
        id: 1,
        start: DateTime(2026, 1, 5),
        end: DateTime(2026, 2, 4),
        budget: 1000000, // ignored in available balance
        opening: 1000000, // EGP 10,000 opening balance
      );
      // Before savings: 8,000 expense, 0 savings
      final beforeSavings = PeriodSummary(
        period: p1,
        totalIncomeMinor: 0,
        totalExpenseMinor: 800000,
        totalSavingsMinor: 0,
        transactionCount: 1,
      );
      final overviewBefore = PeriodsOverview(
        activePeriod: p1,
        activeSummary: beforeSavings,
        previousPeriodsSavingsMinor: 0,
        allSummaries: <PeriodSummary>[beforeSavings],
      );
      expect(overviewBefore.availableBalanceMinor, 200000);
      expect(overviewBefore.accumulatedSavingsMinor, 0);
      expect(overviewBefore.totalFundsMinor, 200000);

      // After recording 2,000 savings: available drops to 0, total funds stays 2,000
      final afterSavings = PeriodSummary(
        period: p1,
        totalIncomeMinor: 0,
        totalExpenseMinor: 800000,
        totalSavingsMinor: 200000,
        transactionCount: 2,
      );
      final overviewAfter = PeriodsOverview(
        activePeriod: p1,
        activeSummary: afterSavings,
        previousPeriodsSavingsMinor: 0,
        allSummaries: <PeriodSummary>[afterSavings],
      );
      expect(overviewAfter.availableBalanceMinor, 0);
      expect(overviewAfter.currentPeriodSavingsMinor, 200000);
      expect(overviewAfter.accumulatedSavingsMinor, 200000);
      expect(overviewAfter.totalFundsMinor, 200000);

      // Next period starts with 10,000 opening balance, preserving 2,000 accumulated savings
      final p2 = period(
        id: 2,
        start: DateTime(2026, 2, 5),
        end: DateTime(2026, 3, 4),
        opening: 1000000,
      );
      final p2Summary = PeriodSummary(
        period: p2,
        totalIncomeMinor: 0,
        totalExpenseMinor: 0,
        totalSavingsMinor: 0,
        transactionCount: 0,
      );
      final overviewP2 = PeriodsOverview(
        activePeriod: p2,
        activeSummary: p2Summary,
        previousPeriodsSavingsMinor: 200000,
        allSummaries: <PeriodSummary>[p2Summary, afterSavings],
      );
      expect(overviewP2.availableBalanceMinor, 1000000);
      expect(overviewP2.currentPeriodSavingsMinor, 0);
      expect(overviewP2.previousPeriodsSavingsMinor, 200000);
      expect(overviewP2.accumulatedSavingsMinor, 200000);
      expect(overviewP2.totalFundsMinor, 1200000);
    });

    test('autoSavingsOnCloseMinor and PeriodSummary.effectiveSavingsMinor compute automatic close savings accurately', () {
      expect(PeriodRules.autoSavingsOnCloseMinor(350000), 350000);
      expect(PeriodRules.autoSavingsOnCloseMinor(0), 0);
      expect(PeriodRules.autoSavingsOnCloseMinor(-50000), 0);

      // Active period: positive available balance stays spendable (autoSavingsMinor == 0).
      final activePeriod = period(
        id: 1,
        start: DateTime(2026, 1, 5),
        end: DateTime(2026, 2, 4),
        opening: 1000000,
        status: PeriodStatus.active,
      );
      final activeSummary = PeriodSummary(
        period: activePeriod,
        totalIncomeMinor: 50000,
        totalExpenseMinor: 700000,
        transactionCount: 2,
      );
      expect(activeSummary.availableBalanceMinor, 350000);
      expect(activeSummary.autoSavingsMinor, 0);
      expect(activeSummary.effectiveSavingsMinor, 0);

      // Closed period with positive leftover: automatically transferred to savings.
      final closedPositive = PeriodSummary(
        period: period(
          id: 2,
          start: DateTime(2026, 1, 5),
          end: DateTime(2026, 2, 4),
          opening: 1000000,
          status: PeriodStatus.closed,
        ),
        totalIncomeMinor: 50000,
        totalExpenseMinor: 700000,
        transactionCount: 2,
      );
      expect(closedPositive.autoSavingsMinor, 350000);
      expect(closedPositive.effectiveSavingsMinor, 350000);

      // Closed overspent period: negative balance contributes 0 savings.
      final closedNegative = PeriodSummary(
        period: period(
          id: 3,
          start: DateTime(2026, 1, 5),
          end: DateTime(2026, 2, 4),
          opening: 500000,
          status: PeriodStatus.closed,
        ),
        totalIncomeMinor: 0,
        totalExpenseMinor: 650000,
        transactionCount: 1,
      );
      expect(closedNegative.availableBalanceMinor, -150000);
      expect(closedNegative.autoSavingsMinor, 0);
      expect(closedNegative.effectiveSavingsMinor, 0);
    });

    test('validateOpeningBalanceMinor rejects negative and overflowing values', () {
      PeriodRules.validateOpeningBalanceMinor(0);
      PeriodRules.validateOpeningBalanceMinor(1000000);
      expect(
        () => PeriodRules.validateOpeningBalanceMinor(-1),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_opening_balance_negative',
          ),
        ),
      );
      expect(
        () => PeriodRules.validateOpeningBalanceMinor(100000000000000),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'amount_too_large',
          ),
        ),
      );
    });

    test('validateBudgetMinor rejects negative values', () {
      PeriodRules.validateBudgetMinor(0);
      PeriodRules.validateBudgetMinor(1000000);
      expect(
        () => PeriodRules.validateBudgetMinor(-1),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_budget_negative',
          ),
        ),
      );
    });
  });

  group('End-of-cycle detection & extension rules', () {
    test('isAtOrPastScheduledEnd triggers on end day and after, never before or open-ended', () {
      final p = period(
        id: 1,
        start: DateTime(2026, 1, 1),
        end: DateTime(2026, 1, 31),
      );
      expect(
        PeriodRules.isAtOrPastScheduledEnd(
          activePeriod: p,
          today: DateTime(2026, 1, 30),
        ),
        isFalse,
      );
      expect(
        PeriodRules.isAtOrPastScheduledEnd(
          activePeriod: p,
          today: DateTime(2026, 1, 31),
        ),
        isTrue,
      );
      expect(
        PeriodRules.isAtOrPastScheduledEnd(
          activePeriod: p,
          today: DateTime(2026, 2, 3),
        ),
        isTrue,
      );
      expect(
        PeriodRules.daysPastScheduledEnd(
          activePeriod: p,
          today: DateTime(2026, 2, 3),
        ),
        3,
      );
      expect(
        PeriodRules.isAtOrPastScheduledEnd(
          activePeriod: period(id: 2, start: DateTime(2026, 1, 1)),
          today: DateTime(2026, 12, 31),
        ),
        isFalse,
      );
    });

    test('suggestedExtendedEndDate anchors to max(today, endDate)', () {
      final p = period(
        id: 1,
        start: DateTime(2026, 1, 1),
        end: DateTime(2026, 1, 31),
      );
      // Before end: extends from endDate
      expect(
        PeriodRules.suggestedExtendedEndDate(
          activePeriod: p,
          today: DateTime(2026, 1, 20),
          addDays: 7,
        ),
        DateTime(2026, 2, 7),
      );
      // Overdue by 5 days: extends from today so new date is in the future
      expect(
        PeriodRules.suggestedExtendedEndDate(
          activePeriod: p,
          today: DateTime(2026, 2, 5),
          addDays: 7,
        ),
        DateTime(2026, 2, 12),
      );
      expect(
        PeriodRules.suggestedExtendedEndDate(
          activePeriod: p,
          today: DateTime(2026, 1, 31),
          addMonths: 1,
        ),
        DateTime(2026, 2, 28),
      );
    });

    test('validateExtendEndDate enforces active status, later date, and non-overlap', () {
      final active = period(
        id: 1,
        start: DateTime(2026, 1, 1),
        end: DateTime(2026, 1, 31),
      );
      final closed = period(
        id: 2,
        start: DateTime(2025, 12, 1),
        end: DateTime(2025, 12, 31),
        status: PeriodStatus.closed,
      );

      // Valid later date and open-ended conversion
      PeriodRules.validateExtendEndDate(
        activePeriod: active,
        newEndDate: DateTime(2026, 2, 15),
        existingPeriods: <FinancialPeriod>[closed, active],
      );
      PeriodRules.validateExtendEndDate(
        activePeriod: active,
        newEndDate: null,
        existingPeriods: <FinancialPeriod>[closed, active],
      );

      // Rejects closed period
      expect(
        () => PeriodRules.validateExtendEndDate(
          activePeriod: closed,
          newEndDate: DateTime(2026, 1, 5),
          existingPeriods: <FinancialPeriod>[closed, active],
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_closed_immutable',
          ),
        ),
      );

      // Rejects same or earlier date
      expect(
        () => PeriodRules.validateExtendEndDate(
          activePeriod: active,
          newEndDate: DateTime(2026, 1, 31),
          existingPeriods: <FinancialPeriod>[active],
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_extend_not_later',
          ),
        ),
      );
    });
  });
}
