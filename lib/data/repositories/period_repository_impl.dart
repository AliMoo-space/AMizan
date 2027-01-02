import 'package:drift/drift.dart';

import '../../core/errors/failures.dart';
import '../../core/utils/app_dates.dart';
import '../../domain/entities/financial_period.dart' as domain;
import '../../domain/entities/period_summary.dart';
import '../../domain/repositories/period_repository.dart';
import '../../domain/services/period_rules.dart';
import '../database/app_database.dart';
import '../database/tables.dart';

/// Drift implementation of [PeriodRepository].
///
/// The manual reset runs inside a single database transaction: either
/// the old period is closed AND the new one is opened, or nothing
/// changes at all. A second active period is also blocked at the
/// database level by the partial unique index.
class PeriodRepositoryImpl implements PeriodRepository {
  PeriodRepositoryImpl(this._db);

  final AppDatabase _db;

  /// In-memory lock so concurrent launch + resume auto-close checks cannot
  /// race or double-create periods.
  Future<List<domain.FinancialPeriod>>? _overdueProcessingFuture;

  @override
  Future<domain.FinancialPeriod?> getActivePeriod() async {
    final row = await (_db.select(_db.financialPeriods)
          ..where((p) => p.status.equals('active')))
        .getSingleOrNull();
    return row == null ? null : _toEntity(row);
  }

  @override
  Future<List<domain.FinancialPeriod>> getAllPeriods() async {
    final rows = await (_db.select(_db.financialPeriods)
          ..orderBy([
            (FinancialPeriods p) => OrderingTerm.desc(p.startDate),
          ]))
        .get();
    return rows.map(_toEntity).toList();
  }

  @override
  Future<domain.FinancialPeriod?> getPeriodById(int id) async {
    final row = await (_db.select(_db.financialPeriods)
          ..where((p) => p.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _toEntity(row);
  }

  @override
  Future<domain.FinancialPeriod?> findPeriodForDate(DateTime date) async {
    final periods = await getAllPeriods();
    return PeriodRules.resolvePeriodForDate(date, periods);
  }

  @override
  Future<PeriodSummary> getSummary(int periodId) async {
    final period = await getPeriodById(periodId);
    if (period == null) {
      throw const NotFoundFailure('period_not_found');
    }
    return _summaryFor(period);
  }

  @override
  Future<List<PeriodSummary>> getAllSummaries() async {
    final periods = await getAllPeriods();
    final summaries = <PeriodSummary>[];
    for (final period in periods) {
      summaries.add(await _summaryFor(period));
    }
    return summaries;
  }

  @override
  Future<int> getAvailableBalanceMinor() async {
    final active = await getActivePeriod();
    if (active == null) return 0;
    final summary = await _summaryFor(active);
    return summary.availableBalanceMinor;
  }

  @override
  Future<int> getProjectSavingsTransfersMinor() async {
    final rows = await (_db.select(_db.projectEntries)
          ..where((e) => e.type.equals('transfer_to_savings')))
        .get();
    return rows.fold<int>(0, (int sum, ProjectEntry e) => sum + e.amountMinor);
  }

  @override
  Future<int> getAccumulatedSavingsMinor() async {
    final summaries = await getAllSummaries();
    final periodSavings = summaries.fold<int>(
      0,
      (int sum, PeriodSummary summary) => sum + summary.effectiveSavingsMinor,
    );
    final projectSavings = await getProjectSavingsTransfersMinor();
    return periodSavings + projectSavings;
  }

  @override
  Future<int> getTotalFundsMinor() async {
    // Total Funds = Active period's Available Balance + Accumulated Savings
    // across all periods.
    // Recording a savings transaction transfers funds from Available Balance
    // to Accumulated Savings without changing Total Funds.
    final availableBalance = await getAvailableBalanceMinor();
    final accumulatedSavings = await getAccumulatedSavingsMinor();
    return availableBalance + accumulatedSavings;
  }

  @override
  Future<domain.FinancialPeriod> createFirstPeriod({
    required String name,
    required DateTime startDate,
    DateTime? endDate,
    int budgetMinor = 0,
    int openingBalanceMinor = 0,
    String? notes,
  }) async {
    PeriodRules.validateBudgetMinor(budgetMinor);
    PeriodRules.validateOpeningBalanceMinor(openingBalanceMinor);
    final existing = await _db.select(_db.financialPeriods).get();
    if (existing.isNotEmpty) {
      throw const ValidationFailure('period_already_exists');
    }
    final startDay = AppDates.startOfDay(startDate);
    final endDay = endDate == null ? null : AppDates.startOfDay(endDate);
    PeriodRules.validateNewPeriodDates(
      startDate: startDay,
      endDate: endDay,
      existingPeriods: const <domain.FinancialPeriod>[],
    );
    final id = await _db.into(_db.financialPeriods).insert(
      FinancialPeriodsCompanion.insert(
        name: name,
        startDate: startDay,
        endDate: endDay == null
            ? const Value<DateTime?>(null)
            : Value<DateTime>(endDay),
        budgetMinor: Value<int>(budgetMinor),
        openingBalance: Value<int>(openingBalanceMinor),
        notes: notes == null
            ? const Value<String?>(null)
            : Value<String?>(notes),
      ),
    );
    final created = await getPeriodById(id);
    return created!;
  }

  @override
  Future<domain.FinancialPeriod> resetPeriod({
    required String name,
    DateTime? closingEndDate,
    required DateTime newStartDate,
    DateTime? newEndDate,
    int? newBudgetMinor,
    int? newOpeningBalanceMinor,
    int openingAdjustmentMinor = 0,
    String? notes,
  }) async {
    final newStart = AppDates.startOfDay(newStartDate);
    final newEnd = newEndDate == null
        ? null
        : AppDates.startOfDay(newEndDate);
    return _db.transaction(() async {
      final activeRow = await (_db.select(_db.financialPeriods)
            ..where((p) => p.status.equals('active')))
          .getSingleOrNull();
      if (activeRow == null) {
        throw const NotFoundFailure('period_no_active');
      }
      final active = _toEntity(activeRow);
      final allRows = await _db.select(_db.financialPeriods).get();
      final allPeriods = allRows.map(_toEntity).toList();
      if (closingEndDate == null) {
        PeriodRules.validateResetStartDate(
          newStartDate: newStart,
          activePeriod: active,
        );
      }
      final effectiveClosingEnd = PeriodRules.closingEndDateFor(
        activePeriod: active,
        newStartDate: newStart,
        explicitClosingEndDate: closingEndDate,
      );
      final activeTxs = await (_db.select(_db.transactions)
            ..where((t) => t.periodId.equals(active.id))
            ..orderBy([(Transactions t) => OrderingTerm.desc(t.date)])
            ..limit(1))
          .get();
      final latestTxDate = activeTxs.isEmpty ? null : activeTxs.first.date;
      PeriodRules.validateResetDates(
        activePeriod: active,
        closingEndDate: effectiveClosingEnd,
        newStartDate: newStart,
        newEndDate: newEnd,
        existingPeriods: allPeriods,
        latestActiveTransactionDate: latestTxDate,
      );

      final budget = newBudgetMinor ?? active.budgetMinor;
      PeriodRules.validateBudgetMinor(budget);
      final openingBalance = newOpeningBalanceMinor ?? 0;
      PeriodRules.validateOpeningBalanceMinor(openingBalance);

      final summary = await _summaryFor(active);
      final closingBalance = summary.availableBalanceMinor;

      await (_db.update(_db.financialPeriods)
            ..where((p) => p.id.equals(active.id)))
          .write(
            FinancialPeriodsCompanion(
              status: const Value<String>('closed'),
              endDate: Value<DateTime>(effectiveClosingEnd),
              closingBalance: Value<int?>(closingBalance),
              closedAt: Value<DateTime?>(DateTime.now()),
            ),
          );

      // New periods start with their explicit/default opening balance and
      // never automatically carry over the previous period's remaining balance.
      final trimmedNotes = (notes ?? '').trim();
      final storedNotes = trimmedNotes.isEmpty ? null : trimmedNotes;
      final newId = await _db.into(_db.financialPeriods).insert(
        FinancialPeriodsCompanion.insert(
          name: name,
          startDate: newStart,
          endDate: newEnd == null
              ? const Value<DateTime?>(null)
              : Value<DateTime>(newEnd),
          budgetMinor: Value<int>(budget),
          openingBalance: Value<int>(openingBalance),
          notes: storedNotes == null
              ? const Value<String?>(null)
              : Value<String?>(storedNotes),
        ),
      );
      final created = await (_db.select(_db.financialPeriods)
            ..where((p) => p.id.equals(newId)))
          .getSingle();
      return _toEntity(created);
    });
  }

  @override
  Future<domain.FinancialPeriod> updatePeriodBudget({
    required int id,
    required int budgetMinor,
  }) async {
    PeriodRules.validateBudgetMinor(budgetMinor);
    return _db.transaction(() async {
      final row = await (_db.select(_db.financialPeriods)
            ..where((p) => p.id.equals(id)))
          .getSingleOrNull();
      if (row == null) {
        throw const NotFoundFailure('period_not_found');
      }
      if (row.status != 'active') {
        throw const ValidationFailure('period_closed_budget_immutable');
      }
      await (_db.update(_db.financialPeriods)
            ..where((p) => p.id.equals(id)))
          .write(FinancialPeriodsCompanion(budgetMinor: Value<int>(budgetMinor)));
      final fresh = await (_db.select(_db.financialPeriods)
            ..where((p) => p.id.equals(id)))
          .getSingle();
      return _toEntity(fresh);
    });
  }

  @override
  Future<domain.FinancialPeriod> updatePeriodOpeningBalance({
    required int id,
    required int openingBalanceMinor,
  }) async {
    PeriodRules.validateOpeningBalanceMinor(openingBalanceMinor);
    return _db.transaction(() async {
      final row = await (_db.select(_db.financialPeriods)
            ..where((p) => p.id.equals(id)))
          .getSingleOrNull();
      if (row == null) {
        throw const NotFoundFailure('period_not_found');
      }
      if (row.status != 'active') {
        throw const ValidationFailure(
          'period_closed_opening_balance_immutable',
        );
      }
      await (_db.update(_db.financialPeriods)
            ..where((p) => p.id.equals(id)))
          .write(
            FinancialPeriodsCompanion(
              openingBalance: Value<int>(openingBalanceMinor),
            ),
          );
      final fresh = await (_db.select(_db.financialPeriods)
            ..where((p) => p.id.equals(id)))
          .getSingle();
      return _toEntity(fresh);
    });
  }

  @override
  Future<List<domain.FinancialPeriod>> processOverduePeriods({
    int defaultBudgetMinor = 0,
    int defaultOpeningBalanceMinor = 0,
    DateTime? now,
  }) {
    PeriodRules.validateBudgetMinor(defaultBudgetMinor);
    PeriodRules.validateOpeningBalanceMinor(defaultOpeningBalanceMinor);
    final inFlight = _overdueProcessingFuture;
    if (inFlight != null) return inFlight;

    final future = _runOverdueProcessing(
      defaultBudgetMinor: defaultBudgetMinor,
      defaultOpeningBalanceMinor: defaultOpeningBalanceMinor,
      now: now,
    );
    _overdueProcessingFuture = future;
    future.whenComplete(() {
      if (identical(_overdueProcessingFuture, future)) {
        _overdueProcessingFuture = null;
      }
    });
    return future;
  }

  Future<List<domain.FinancialPeriod>> _runOverdueProcessing({
    required int defaultBudgetMinor,
    required int defaultOpeningBalanceMinor,
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    final today = AppDates.startOfDay(timestamp);
    return _db.transaction(() async {
      final created = <domain.FinancialPeriod>[];
      while (true) {
        final activeRow = await (_db.select(_db.financialPeriods)
              ..where((p) => p.status.equals('active')))
            .getSingleOrNull();
        if (activeRow == null) break;
        final active = _toEntity(activeRow);
        if (!PeriodRules.isOverdueForAutoClose(
          activePeriod: active,
          today: today,
        )) {
          break;
        }
        final scheduledEnd = AppDates.startOfDay(active.endDate!);
        final nextStart = PeriodRules.nextStartDateAfter(scheduledEnd);
        final nextEnd = PeriodRules.defaultEndDateFor(nextStart);

        // Guard against any existing overlapping period so duplicates can
        // never be created.
        final allRows = await _db.select(_db.financialPeriods).get();
        final otherPeriods = allRows
            .map(_toEntity)
            .where((p) => p.id != active.id)
            .toList();
        final overlaps = otherPeriods.any(
          (other) => PeriodRules.rangesOverlap(
            nextStart,
            nextEnd,
            other.startDate,
            other.endDate,
          ),
        );
        if (overlaps) break;

        final summary = await _summaryFor(active);
        await (_db.update(_db.financialPeriods)
              ..where((p) => p.id.equals(active.id)))
            .write(
              FinancialPeriodsCompanion(
                status: const Value<String>('closed'),
                endDate: Value<DateTime>(scheduledEnd),
                closingBalance: Value<int?>(summary.availableBalanceMinor),
                closedAt: Value<DateTime?>(timestamp),
              ),
            );

        final newId = await _db.into(_db.financialPeriods).insert(
          FinancialPeriodsCompanion.insert(
            name: PeriodRules.defaultNameFor(nextStart),
            startDate: nextStart,
            endDate: Value<DateTime?>(nextEnd),
            budgetMinor: Value<int>(defaultBudgetMinor),
            openingBalance: Value<int>(defaultOpeningBalanceMinor),
          ),
        );
        final newRow = await (_db.select(_db.financialPeriods)
              ..where((p) => p.id.equals(newId)))
            .getSingle();
        created.add(_toEntity(newRow));
      }
      return created;
    });
  }

  @override
  Future<void> deletePeriod(int id) async {
    await _db.transaction(() async {
      final row = await (_db.select(_db.financialPeriods)
            ..where((p) => p.id.equals(id)))
          .getSingleOrNull();
      if (row == null) {
        throw const NotFoundFailure('period_not_found');
      }
      // Transactions are never deleted with a period: refuse while
      // any transaction still belongs to it, so nothing is orphaned
      // (the FK would otherwise null their period link).
      final transactionCount = await (_db.selectOnly(_db.transactions)
            ..addColumns([_db.transactions.id.count()])
            ..where(_db.transactions.periodId.equals(id)))
          .map((row) => row.read(_db.transactions.id.count()) ?? 0)
          .getSingle();
      if (transactionCount > 0) {
        throw const ValidationFailure('period_has_transactions');
      }
      // Budgets cascade at the database level (FK onDelete cascade),
      // so deleting the row removes the period and its budgets in
      // the same transaction.
      await (_db.delete(_db.financialPeriods)
            ..where((p) => p.id.equals(id)))
          .go();
    });
  }

  @override
  Future<domain.FinancialPeriod> extendPeriodEndDate({
    required int id,
    required DateTime? newEndDate,
  }) async {
    final normalizedEnd =
        newEndDate == null ? null : AppDates.startOfDay(newEndDate);
    return _db.transaction(() async {
      final row = await (_db.select(_db.financialPeriods)
            ..where((p) => p.id.equals(id)))
          .getSingleOrNull();
      if (row == null) {
        throw const NotFoundFailure('period_not_found');
      }
      final active = _toEntity(row);
      final allRows = await _db.select(_db.financialPeriods).get();
      final allPeriods = allRows.map(_toEntity).toList();
      PeriodRules.validateExtendEndDate(
        activePeriod: active,
        newEndDate: normalizedEnd,
        existingPeriods: allPeriods,
      );
      await (_db.update(_db.financialPeriods)
            ..where((p) => p.id.equals(id)))
          .write(
            FinancialPeriodsCompanion(
              endDate: Value<DateTime?>(normalizedEnd),
            ),
          );
      final fresh = await (_db.select(_db.financialPeriods)
            ..where((p) => p.id.equals(id)))
          .getSingle();
      return _toEntity(fresh);
    });
  }

  @override
  Future<domain.FinancialPeriod> renamePeriod({
    required int id,
    required String name,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationFailure('period_name_required');
    }
    if (trimmed.length > 120) {
      throw const ValidationFailure('period_name_too_long');
    }
    final updated = await _db.transaction(() async {
      final row = await (_db.select(_db.financialPeriods)
            ..where((p) => p.id.equals(id)))
          .getSingleOrNull();
      if (row == null) {
        throw const NotFoundFailure('period_not_found');
      }
      await (_db.update(_db.financialPeriods)
            ..where((p) => p.id.equals(id)))
          .write(FinancialPeriodsCompanion(name: Value<String>(trimmed)));
      final fresh = await (_db.select(_db.financialPeriods)
            ..where((p) => p.id.equals(id)))
          .getSingle();
      return _toEntity(fresh);
    });
    return updated;
  }

  Future<PeriodSummary> _summaryFor(domain.FinancialPeriod period) async {
    final rows = await (_db.select(_db.transactions)
          ..where((t) => t.periodId.equals(period.id)))
        .get();
    var income = 0;
    var expense = 0;
    var savings = 0;
    for (final row in rows) {
      if (row.type == 'income') {
        income += row.amountMinor;
      } else if (row.type == 'expense') {
        expense += row.amountMinor;
      } else if (row.type == 'savings') {
        savings += row.amountMinor;
      }
    }
    return PeriodSummary(
      period: period,
      totalIncomeMinor: income,
      totalExpenseMinor: expense,
      totalSavingsMinor: savings,
      transactionCount: rows.length,
    );
  }

  domain.FinancialPeriod _toEntity(FinancialPeriod row) =>
      domain.FinancialPeriod(
        id: row.id,
        name: row.name,
        startDate: row.startDate,
        endDate: row.endDate,
        budgetMinor: row.budgetMinor,
        openingBalanceMinor: row.openingBalance,
        closingBalanceMinor: row.closingBalance,
        status: row.status == 'active'
            ? domain.PeriodStatus.active
            : domain.PeriodStatus.closed,
        notes: row.notes,
        createdAt: row.createdAt,
        closedAt: row.closedAt,
      );
}
