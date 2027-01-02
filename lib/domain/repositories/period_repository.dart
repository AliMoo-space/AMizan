import '../../core/errors/failures.dart';
import '../entities/financial_period.dart';
import '../entities/period_summary.dart';

/// Abstract store for financial periods. The Drift implementation
/// enforces every rule inside a single database transaction for resets.
abstract class PeriodRepository {
  /// The single active period, or null when no period exists yet.
  Future<FinancialPeriod?> getActivePeriod();

  /// All periods, newest first.
  Future<List<FinancialPeriod>> getAllPeriods();

  Future<FinancialPeriod?> getPeriodById(int id);

  /// The period whose date range contains [date], or null.
  Future<FinancialPeriod?> findPeriodForDate(DateTime date);

  /// Income, expenses and net movement of one period.
  Future<PeriodSummary> getSummary(int periodId);

  /// Summaries for all periods, newest first.
  Future<List<PeriodSummary>> getAllSummaries();

  /// Money currently available for spending in the active period, after
  /// expenses and savings (0 when there is no active period).
  Future<int> getAvailableBalanceMinor();

  /// Accumulated savings recorded across all periods (current + closed)
  /// plus direct savings transfers from open projects.
  Future<int> getAccumulatedSavingsMinor();

  /// Total direct transfers from projects into accumulated savings.
  Future<int> getProjectSavingsTransfersMinor();

  /// Total Funds = Available Balance + Accumulated Savings.
  Future<int> getTotalFundsMinor();

  /// Creates the very first period. Fails when any period already
  /// exists. [budgetMinor] is the period's monthly salary/budget (>= 0).
  /// [openingBalanceMinor] defaults to 0 (kept for legacy compatibility).
  Future<FinancialPeriod> createFirstPeriod({
    required String name,
    required DateTime startDate,
    DateTime? endDate,
    int budgetMinor = 0,
    int openingBalanceMinor = 0,
    String? notes,
  });

  /// Manual reset, in one atomic step: closes the active period at
  /// [closingEndDate] (or the period's scheduled end / day before
  /// [newStartDate] when omitted) and opens the new period starting on
  /// [newStartDate] with [newOpeningBalanceMinor] (no automatic carryover of
  /// the previous period's remaining balance). No transaction is deleted or
  /// moved and no date is rewritten. Fails when there is no active period or
  /// when dates/amounts violate [PeriodRules].
  Future<FinancialPeriod> resetPeriod({
    required String name,
    DateTime? closingEndDate,
    required DateTime newStartDate,
    DateTime? newEndDate,
    int? newBudgetMinor,
    int? newOpeningBalanceMinor,
    int openingAdjustmentMinor = 0,
    String? notes,
  });

  /// Updates the active period's monthly budget/salary independently.
  /// Never modifies archived/closed periods or the saved default monthly
  /// salary setting. Fails with [ValidationFailure] `period_budget_negative`
  /// when [budgetMinor] < 0, `period_closed_budget_immutable` when the
  /// period is already closed, or [NotFoundFailure] `period_not_found`.
  Future<FinancialPeriod> updatePeriodBudget({
    required int id,
    required int budgetMinor,
  });

  /// Updates the active period's opening balance independently.
  /// Never modifies archived/closed periods, transactions, or savings.
  /// Fails with [ValidationFailure] `period_opening_balance_negative` when
  /// [openingBalanceMinor] < 0, `amount_too_large` when out of bounds,
  /// `period_closed_opening_balance_immutable` when the period is already
  /// closed, or [NotFoundFailure] `period_not_found`.
  Future<FinancialPeriod> updatePeriodOpeningBalance({
    required int id,
    required int openingBalanceMinor,
  });

  /// Automatically closes any overdue active period whose scheduled
  /// [FinancialPeriod.endDate] is strictly before today (`today > endDate`)
  /// and opens subsequent periods chronologically initialized with
  /// [defaultOpeningBalanceMinor] (zero automatic carryover of previous
  /// remaining balance). Legacy open-ended periods (`endDate == null`) are
  /// never auto-closed. Idempotent and safe against duplicate execution.
  /// Returns the list of newly created periods (empty if none).
  Future<List<FinancialPeriod>> processOverduePeriods({
    int defaultBudgetMinor = 0,
    int defaultOpeningBalanceMinor = 0,
    DateTime? now,
  });

  /// Deletes a period that has no transactions. Its budgets are
  /// deleted with it (database cascade) because they are meaningless
  /// without the period. Fails with [ValidationFailure]
  /// `period_has_transactions` when the period has any transaction:
  /// transactions are never deleted as part of deleting a period.
  /// Fails with [NotFoundFailure] `period_not_found` when the period
  /// does not exist. Deleting the active period leaves the app with
  /// no active period; the next period's stored opening balance
  /// still carries the money forward, so the total balance only
  /// drops by the deleted period's own opening when it was the only
  /// period left.
  Future<void> deletePeriod(int id);

  /// Extends the active period's scheduled end date to [newEndDate] (or
  /// converts it to open-ended when [newEndDate] is `null`).
  /// Never modifies closed periods, transactions, or balances.
  /// Fails with [NotFoundFailure] `period_not_found`, or [ValidationFailure]
  /// (`period_closed_immutable`, `period_end_before_start`,
  /// `period_extend_not_later`, `period_overlaps_existing`).
  Future<FinancialPeriod> extendPeriodEndDate({
    required int id,
    required DateTime? newEndDate,
  });

  /// Renames a period. Only the name ever changes: dates, balances
  /// and status are never edited, because they are derived from the
  /// period's transactions and the reset chain. Fails with
  /// [ValidationFailure] `period_name_required` when the name is
  /// empty, and with [NotFoundFailure] `period_not_found` when the
  /// period does not exist.
  Future<FinancialPeriod> renamePeriod({
    required int id,
    required String name,
  });
}
