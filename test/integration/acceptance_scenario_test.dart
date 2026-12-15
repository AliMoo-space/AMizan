import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/core/errors/failures.dart';
import 'package:personal_expense_tracker/data/database/app_database.dart';
import 'package:personal_expense_tracker/data/repositories/period_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/settings_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/transaction_repository_impl.dart';
import 'package:personal_expense_tracker/domain/entities/transaction.dart';
import 'package:personal_expense_tracker/domain/repositories/period_repository.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/ensure_initial_period.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/get_periods_overview.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/process_overdue_periods.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/reset_financial_period.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/start_first_period.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/update_active_period_opening_balance.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// End-to-end acceptance scenarios for the simplified balance system:
/// - `Available Balance = Opening Balance + Income - Expenses - Savings`.
/// - First-time opening balance defaults to 0.
/// - Monthly salary / default budget is NEVER added to Available Balance.
/// - Editing active opening balance updates active period & saves default
///   starting balance for future periods without touching archived periods.
/// - Explicit savings transactions decrease Available Balance without being
///   counted as expenses, preserve Total Funds, and accumulate across periods.
/// - Manual and automatic period transitions initialize new periods from the
///   saved default opening balance without automatic balance carryover.
void main() {
  late AppDatabase db;
  late PeriodRepository periods;
  late TransactionRepositoryImpl transactions;
  late SettingsRepositoryImpl settingsRepo;
  late GetPeriodsOverview getOverview;
  late StartFirstPeriod startFirst;
  late ProcessOverduePeriods processOverdue;
  late UpdateActivePeriodOpeningBalance updateActiveOpeningBalance;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    periods = PeriodRepositoryImpl(db);
    transactions = TransactionRepositoryImpl(db);
    settingsRepo = SettingsRepositoryImpl(prefs);
    getOverview = GetPeriodsOverview(periods);
    startFirst = StartFirstPeriod(periods);
    processOverdue = ProcessOverduePeriods(periods, settingsRepo);
    updateActiveOpeningBalance = UpdateActivePeriodOpeningBalance(
      periods,
      settingsRepo,
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> addCategory(String name, String type) => db
      .into(db.categories)
      .insert(
        CategoriesCompanion.insert(
          name: name,
          type: type,
          icon: 'circle',
          color: 0xFF0F766E,
        ),
      );

  test(
    'first-time opening balance defaults to 0 and monthly salary/budget is never added to available balance',
    () async {
      // Fresh settings default to 0 opening balance.
      final initialSettings = await settingsRepo.load();
      expect(initialSettings.defaultOpeningBalanceMinor, 0);

      // Even if a legacy default monthly budget / period budget exists, it must
      // NOT be added to Available Balance.
      await settingsRepo.save(
        initialSettings.copyWith(defaultMonthlyBudgetMinor: 1000000),
      );
      final first = await startFirst(
        name: 'Period 1',
        startDate: DateTime(2026, 1, 5),
        endDate: DateTime(2026, 2, 4),
        budgetMinor: 1000000,
      );
      expect(first.openingBalanceMinor, 0);

      final overview = await getOverview();
      expect(overview.availableBalanceMinor, 0);
      expect(overview.accumulatedSavingsMinor, 0);
      expect(overview.totalFundsMinor, 0);
    },
  );

  test(
    'opening balance cycle: 10k opening, 8k expenses, 2k savings -> fresh 10k next period + 2k accumulated savings',
    () async {
      final first = await periods.createFirstPeriod(
        name: 'Period 1',
        startDate: DateTime(2026, 1, 5),
        endDate: DateTime(2026, 2, 4),
        openingBalanceMinor: 1000000,
      );

      final foodId = await addCategory('Food', 'expense');
      final freelanceId = await addCategory('Freelance', 'income');
      final savingsId = await addCategory('Savings', 'savings');

      // 1. Expenses of EGP 8,000 -> Available = 2,000, Savings = 0, Total = 2,000.
      await transactions.addTransaction(
        type: TransactionType.expense,
        amountMinor: 800000,
        categoryId: foodId,
        title: 'Monthly living',
        date: DateTime(2026, 1, 15),
      );
      final beforeSavings = await getOverview();
      expect(beforeSavings.availableBalanceMinor, 200000);
      expect(beforeSavings.accumulatedSavingsMinor, 0);
      expect(beforeSavings.totalFundsMinor, 200000);

      // 2. Explicit savings of EGP 2,000: transfers from Available to Savings;
      //    Total Funds stays EGP 2,000 and expenses stay EGP 8,000.
      await transactions.addTransaction(
        type: TransactionType.savings,
        amountMinor: 200000,
        categoryId: savingsId,
        title: 'Monthly savings',
        date: DateTime(2026, 1, 25),
      );
      final afterSavings = await getOverview();
      expect(afterSavings.activeSummary!.openingBalanceMinor, 1000000);
      expect(afterSavings.activeSummary!.totalIncomeMinor, 0);
      expect(afterSavings.activeSummary!.totalExpenseMinor, 800000);
      expect(afterSavings.activeSummary!.totalSavingsMinor, 200000);
      expect(afterSavings.availableBalanceMinor, 0);
      expect(afterSavings.currentPeriodSavingsMinor, 200000);
      expect(afterSavings.previousPeriodsSavingsMinor, 0);
      expect(afterSavings.accumulatedSavingsMinor, 200000);
      expect(afterSavings.totalFundsMinor, 200000);

      // 3. Close Period 1 on Feb 4 and start Period 2 (Feb 5 – Mar 4) with
      //    EGP 10,000 opening balance (no carryover).
      final second = await periods.resetPeriod(
        name: 'Period 2',
        closingEndDate: DateTime(2026, 2, 4),
        newStartDate: DateTime(2026, 2, 5),
        newEndDate: DateTime(2026, 3, 4),
        newOpeningBalanceMinor: 1000000,
      );
      final closedFirst = (await periods.getPeriodById(first.id))!;
      expect(closedFirst.isActive, isFalse);
      expect(closedFirst.endDate, DateTime(2026, 2, 4));
      expect(closedFirst.openingBalanceMinor, 1000000);
      expect(closedFirst.closingBalanceMinor, 0);

      final overviewP2 = await getOverview();
      expect(overviewP2.activePeriod!.id, second.id);
      expect(overviewP2.activeSummary!.openingBalanceMinor, 1000000);
      expect(overviewP2.activeSummary!.totalIncomeMinor, 0);
      expect(overviewP2.activeSummary!.totalExpenseMinor, 0);
      expect(overviewP2.activeSummary!.totalSavingsMinor, 0);
      expect(overviewP2.activeSummary!.transactionCount, 0);
      expect(overviewP2.availableBalanceMinor, 1000000);
      expect(overviewP2.currentPeriodSavingsMinor, 0);
      expect(overviewP2.previousPeriodsSavingsMinor, 200000);
      expect(overviewP2.accumulatedSavingsMinor, 200000);
      expect(overviewP2.totalFundsMinor, 1200000);

      // 4. Income increases available balance; expenses decrease it.
      await transactions.addTransaction(
        type: TransactionType.income,
        amountMinor: 500000,
        categoryId: freelanceId,
        title: 'Freelance',
        date: DateTime(2026, 2, 10),
      );
      await transactions.addTransaction(
        type: TransactionType.expense,
        amountMinor: 100000,
        categoryId: foodId,
        title: 'Market',
        date: DateTime(2026, 2, 12),
      );
      final afterP2Tx = await getOverview();
      expect(afterP2Tx.activeSummary!.totalIncomeMinor, 500000);
      expect(afterP2Tx.activeSummary!.totalExpenseMinor, 100000);
      expect(afterP2Tx.availableBalanceMinor, 1400000);
      expect(afterP2Tx.accumulatedSavingsMinor, 200000);
      expect(afterP2Tx.totalFundsMinor, 1600000);

      // 5. All Period 1 transactions & stats remain completely intact.
      final firstAgain = await periods.getSummary(first.id);
      expect(firstAgain.openingBalanceMinor, 1000000);
      expect(firstAgain.totalExpenseMinor, 800000);
      expect(firstAgain.totalSavingsMinor, 200000);
      expect(firstAgain.transactionCount, 2);
      final firstTxs = await transactions.getTransactionsForPeriod(first.id);
      expect(firstTxs, hasLength(2));
      expect(firstTxs.every((t) => t.periodId == first.id), isTrue);

      // 6. A late savings transaction dated inside closed Period 1 stays in
      //    Period 1 without reopening it, and updates accumulated savings.
      final late = await transactions.addTransaction(
        type: TransactionType.savings,
        amountMinor: 50000,
        categoryId: savingsId,
        title: 'Late savings receipt',
        date: DateTime(2026, 1, 28),
      );
      expect(late.wasClosedPeriod, isTrue);
      expect(late.transaction.periodId, first.id);
      expect((await periods.getPeriodById(first.id))!.isActive, isFalse);
      final afterLate = await getOverview();
      expect(afterLate.previousPeriodsSavingsMinor, 250000);
      expect(afterLate.accumulatedSavingsMinor, 250000);
      expect(afterLate.totalFundsMinor, 1650000);
    },
  );

  test(
    'automatic closing uses latest saved default opening balance without modifying archived periods',
    () async {
      // Period 1 starts Jan 5 – Feb 4 with opening balance 10,000.
      final p1 = await periods.createFirstPeriod(
        name: 'P1',
        startDate: DateTime(2026, 1, 5),
        endDate: DateTime(2026, 2, 4),
        openingBalanceMinor: 1000000,
      );

      // User edits active P1 opening balance to 10,500 (also persists 10,500 as default).
      await updateActiveOpeningBalance(
        periodId: p1.id,
        openingBalanceMinor: 1050000,
      );
      expect((await periods.getPeriodById(p1.id))!.openingBalanceMinor, 1050000);
      expect((await settingsRepo.load()).defaultOpeningBalanceMinor, 1050000);

      // User raises default starting balance in Settings to 12,000 mid-period.
      final currentSettings = await settingsRepo.load();
      await settingsRepo.save(
        currentSettings.copyWith(defaultOpeningBalanceMinor: 1200000),
      );
      // Active period P1 is NOT retroactively modified by changing Settings default.
      expect((await periods.getPeriodById(p1.id))!.openingBalanceMinor, 1050000);

      // App reopens on March 10 (missed Feb 5 and Mar 5 rollovers).
      final created = await processOverdue(now: DateTime(2026, 3, 10));
      expect(created, hasLength(2));

      // Archived P1 preserves its exact EGP 10,500 opening balance and Feb 4 end date.
      final archivedP1 = (await periods.getPeriodById(p1.id))!;
      expect(archivedP1.isActive, isFalse);
      expect(archivedP1.endDate, DateTime(2026, 2, 4));
      expect(archivedP1.openingBalanceMinor, 1050000);

      // Auto-created P2 (Feb 5 – Mar 4) and P3 (Mar 5 – Apr 4) initialize from
      // the saved default opening balance EGP 12,000 (no carryover).
      expect(created[0].startDate, DateTime(2026, 2, 5));
      expect(created[0].endDate, DateTime(2026, 3, 4));
      expect(created[0].openingBalanceMinor, 1200000);
      expect(created[1].startDate, DateTime(2026, 3, 5));
      expect(created[1].endDate, DateTime(2026, 4, 4));
      expect(created[1].openingBalanceMinor, 1200000);

      // Re-running on the same day is a no-op.
      expect(await processOverdue(now: DateTime(2026, 3, 10)), isEmpty);
      expect(await periods.getAllPeriods(), hasLength(3));
    },
  );

  test(
    'manual reset uses latest default opening balance, allows override, and isolates archived history',
    () async {
      final resetPeriod = ResetFinancialPeriod(periods, settingsRepo);
      final foodId = await addCategory('Food', 'expense');
      final savingsId = await addCategory('Savings', 'savings');

      final p1 = await periods.createFirstPeriod(
        name: 'P1',
        startDate: DateTime(2026, 1, 5),
        endDate: DateTime(2026, 2, 4),
        openingBalanceMinor: 1000000,
      );
      await transactions.addTransaction(
        type: TransactionType.expense,
        amountMinor: 300000,
        categoryId: foodId,
        title: 'Groceries',
        date: DateTime(2026, 1, 10),
      );
      await transactions.addTransaction(
        type: TransactionType.savings,
        amountMinor: 200000,
        categoryId: savingsId,
        title: 'Savings',
        date: DateTime(2026, 1, 15),
      );

      // 1. Negative default starting balance is rejected.
      final settings = await settingsRepo.load();
      await expectLater(
        () => settingsRepo.save(
          settings.copyWith(defaultOpeningBalanceMinor: -1),
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_opening_balance_negative',
          ),
        ),
      );

      // 2. Setting default starting balance to 13,000 leaves P1 unchanged.
      await settingsRepo.save(
        settings.copyWith(defaultOpeningBalanceMinor: 1300000),
      );
      final beforeReset = await getOverview();
      expect(beforeReset.activeSummary!.openingBalanceMinor, 1000000);
      expect(beforeReset.availableBalanceMinor, 500000);
      expect(beforeReset.accumulatedSavingsMinor, 200000);
      expect(beforeReset.totalFundsMinor, 700000);

      // 3. Manual reset without explicit override uses latest saved default (13,000).
      final p2 = await resetPeriod(
        name: 'P2',
        closingEndDate: DateTime(2026, 2, 4),
        newStartDate: DateTime(2026, 2, 5),
        newEndDate: DateTime(2026, 3, 4),
      );
      expect(p2.openingBalanceMinor, 1300000);
      expect((await periods.getPeriodById(p1.id))!.openingBalanceMinor, 1000000);

      // 4. Manual reset with explicit per-period override (15,000) does NOT
      //    mutate saved default unless explicitly requested.
      final p3 = await resetPeriod(
        name: 'P3',
        closingEndDate: DateTime(2026, 3, 4),
        newStartDate: DateTime(2026, 3, 5),
        newEndDate: DateTime(2026, 4, 4),
        newOpeningBalanceMinor: 1500000,
      );
      expect(p3.openingBalanceMinor, 1500000);
      expect((await settingsRepo.load()).defaultOpeningBalanceMinor, 1300000);

      // 5. Editing active P3 opening balance to 14,000 updates P3 and default
      //    starting balance to 14,000; archived P1/P2 and savings stay exact.
      await updateActiveOpeningBalance(
        periodId: p3.id,
        openingBalanceMinor: 1400000,
      );
      final finalOverview = await getOverview();
      expect(finalOverview.activeSummary!.openingBalanceMinor, 1400000);
      expect(finalOverview.availableBalanceMinor, 1400000);
      // Closed P1: 200k legacy savings + 500k leftover = 700k; Closed P2: 1,300k leftover -> 2,000k total.
      expect(finalOverview.previousPeriodsSavingsMinor, 2000000);
      expect(finalOverview.accumulatedSavingsMinor, 2000000);
      expect(finalOverview.totalFundsMinor, 3400000);
      expect((await periods.getPeriodById(p1.id))!.openingBalanceMinor, 1000000);
      expect((await periods.getPeriodById(p2.id))!.openingBalanceMinor, 1300000);
      expect((await settingsRepo.load()).defaultOpeningBalanceMinor, 1400000);
    },
  );

  test(
    'EnsureInitialPeriod creates a 0-balance period on first launch and is idempotent thereafter',
    () async {
      final ensureInitial = EnsureInitialPeriod(periods, settingsRepo);
      final created = await ensureInitial(now: DateTime(2026, 6, 10, 14, 30));
      expect(created, isNotNull);
      expect(created!.isActive, isTrue);
      expect(created.openingBalanceMinor, 0);
      expect(created.startDate, DateTime(2026, 6, 10));
      expect(created.endDate, DateTime(2026, 7, 9));

      // Calling again does not create duplicate periods or modify the existing one.
      final secondCall = await ensureInitial(now: DateTime(2026, 6, 11));
      expect(secondCall, isNull);
      expect(await periods.getAllPeriods(), hasLength(1));
    },
  );
}
