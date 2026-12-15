import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/core/errors/failures.dart';
import 'package:personal_expense_tracker/data/database/app_database.dart';
import 'package:personal_expense_tracker/data/repositories/period_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/settings_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/transaction_repository_impl.dart';
import 'package:personal_expense_tracker/domain/entities/transaction.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/delete_financial_period.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/get_periods_overview.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/rename_financial_period.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/reset_financial_period.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/start_first_period.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/update_active_period_budget.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/update_active_period_opening_balance.dart';
import 'package:personal_expense_tracker/features/periods/presentation/cubit/periods_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  late SettingsRepositoryImpl settingsRepo;
  late PeriodsCubit cubit;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final repository = PeriodRepositoryImpl(db);
    settingsRepo = SettingsRepositoryImpl(prefs);
    cubit = PeriodsCubit(
      GetPeriodsOverview(repository),
      StartFirstPeriod(repository),
      ResetFinancialPeriod(repository, settingsRepo),
      DeleteFinancialPeriod(repository),
      RenameFinancialPeriod(repository),
      UpdateActivePeriodBudget(repository),
      UpdateActivePeriodOpeningBalance(repository, settingsRepo),
    );
  });

  tearDown(() async {
    await cubit.close();
    await db.close();
  });

  test('loads with no periods, then starts the first period', () async {
    await cubit.load();
    expect(cubit.state.overview.hasActivePeriod, isFalse);
    expect(cubit.state.isLoading, isFalse);

    final ok = await cubit.startFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 50000,
    );
    expect(ok, isTrue);
    expect(cubit.state.overview.activePeriod!.name, 'Period 1');
    expect(cubit.state.overview.availableBalanceMinor, 50000);
    expect(cubit.state.overview.totalFundsMinor, 50000);
    expect(cubit.state.errorCode, isNull);
  });

  test('startFirstPeriod with a negative opening balance fails', () async {
    final ok = await cubit.startFirstPeriod(
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: -1,
    );
    expect(ok, isFalse);
    expect(cubit.state.errorCode, 'period_opening_balance_negative');
    expect(cubit.state.overview.hasActivePeriod, isFalse);
  });

  test('reset succeeds and updates the overview', () async {
    await cubit.startFirstPeriod(
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 100000,
    );
    final ok = await cubit.resetPeriod(
      newStartDate: DateTime(2026, 2, 12),
    );
    expect(ok, isTrue);
    expect(cubit.state.justReset, isTrue);
    expect(cubit.state.overview.activePeriod!.startDate, DateTime(2026, 2, 12));
    // No carryover of previous period balance into the new period's opening balance;
    // positive leftover (100,000) automatically transfers into accumulated savings.
    expect(cubit.state.overview.activePeriod!.openingBalanceMinor, 0);
    expect(cubit.state.overview.allSummaries, hasLength(2));
    expect(cubit.state.overview.availableBalanceMinor, 0);
    expect(cubit.state.overview.accumulatedSavingsMinor, 100000);
    expect(cubit.state.overview.totalFundsMinor, 100000);
  });

  test('reset with an invalid start date fails and keeps the old period', () async {
    await cubit.startFirstPeriod(
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 100000,
    );
    final ok = await cubit.resetPeriod(
      newStartDate: DateTime(2026, 1, 5),
    );
    expect(ok, isFalse);
    expect(cubit.state.errorCode, 'period_new_start_before_previous_end');
    expect(cubit.state.overview.activePeriod!.startDate, DateTime(2026, 1, 5));
  });

  test('buildResetPreview shows live dates, savings, new opening balance, available balance, and total funds', () async {
    await cubit.startFirstPeriod(
      startDate: DateTime(2026, 1, 5),
      endDate: DateTime(2026, 2, 4),
      openingBalanceMinor: 1000000,
    );
    final foodId = await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            name: 'Food',
            type: 'expense',
            icon: 'circle',
            color: 0xFF0F766E,
          ),
        );
    final savingsId = await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            name: 'Savings',
            type: 'savings',
            icon: 'savings',
            color: 0xFF0F766E,
          ),
        );
    final txRepo = TransactionRepositoryImpl(db);
    await txRepo.addTransaction(
      type: TransactionType.expense,
      amountMinor: 800000,
      categoryId: foodId,
      title: 'Expenses',
      date: DateTime(2026, 1, 15),
    );
    await txRepo.addTransaction(
      type: TransactionType.savings,
      amountMinor: 200000,
      categoryId: savingsId,
      title: 'Monthly savings',
      date: DateTime(2026, 1, 20),
    );
    await cubit.load();

    expect(cubit.isEarlyClosing(today: DateTime(2026, 2, 2)), isTrue);
    expect(cubit.isEarlyClosing(today: DateTime(2026, 2, 4)), isFalse);

    final preview = cubit.buildResetPreview(
      closingEndDate: DateTime(2026, 2, 2),
      newStartDate: DateTime(2026, 2, 3),
      newEndDate: DateTime(2026, 3, 2),
      newOpeningBalanceMinor: 1100000,
    );
    expect(preview, isNotNull);
    expect(preview!.closingEndDate, DateTime(2026, 2, 2));
    expect(preview.nextStartDate, DateTime(2026, 2, 3));
    expect(preview.nextEndDate, DateTime(2026, 3, 2));
    expect(preview.currentOpeningBalanceMinor, 1000000);
    expect(preview.currentExpenseMinor, 800000);
    expect(preview.currentSavingsMinor, 200000);
    expect(preview.currentAvailableBalanceMinor, 0);
    expect(preview.currentTransactionCount, 2);
    expect(preview.newPeriodOpeningBalanceMinor, 1100000);
    expect(preview.accumulatedSavingsMinor, 200000);
    expect(preview.newAvailableBalanceMinor, 1100000);
    expect(preview.newTotalFundsMinor, 1300000);

    // Invalid closing date earlier than period start throws ValidationFailure.
    expect(
      () => cubit.buildResetPreview(
        closingEndDate: DateTime(2026, 1, 4),
        newStartDate: DateTime(2026, 1, 5),
        newOpeningBalanceMinor: 1000000,
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('buildResetPreview automatically projects remaining positive balance into savings on close', () async {
    await cubit.startFirstPeriod(
      startDate: DateTime(2026, 1, 5),
      endDate: DateTime(2026, 2, 4),
      openingBalanceMinor: 1000000,
    );
    final foodId = await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            name: 'Food',
            type: 'expense',
            icon: 'circle',
            color: 0xFF0F766E,
          ),
        );
    await TransactionRepositoryImpl(db).addTransaction(
      type: TransactionType.expense,
      amountMinor: 650000,
      categoryId: foodId,
      title: 'Expenses',
      date: DateTime(2026, 1, 15),
    );
    await cubit.load();

    // Remaining available balance is 350,000 -> auto-transfers to savings on close.
    final preview = cubit.buildResetPreview(
      closingEndDate: DateTime(2026, 2, 4),
      newStartDate: DateTime(2026, 2, 5),
      newEndDate: DateTime(2026, 3, 4),
      newOpeningBalanceMinor: 1000000,
    );
    expect(preview, isNotNull);
    expect(preview!.currentAvailableBalanceMinor, 350000);
    expect(preview.currentSavingsMinor, 350000);
    expect(preview.accumulatedSavingsMinor, 350000);
    expect(preview.newAvailableBalanceMinor, 1000000);
    expect(preview.newTotalFundsMinor, 1350000);
  });

  test('updateActivePeriodOpeningBalance updates active period and default starting balance, blocks closed periods', () async {
    await cubit.startFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 5),
      endDate: DateTime(2026, 2, 4),
      openingBalanceMinor: 1000000,
    );
    final p1Id = cubit.state.overview.activePeriod!.id;
    await cubit.resetPeriod(
      name: 'P2',
      closingEndDate: DateTime(2026, 2, 4),
      newStartDate: DateTime(2026, 2, 5),
      newEndDate: DateTime(2026, 3, 4),
      newOpeningBalanceMinor: 500000,
    );
    final p2Id = cubit.state.overview.activePeriod!.id;

    final ok = await cubit.updateActivePeriodOpeningBalance(
      periodId: p2Id,
      openingBalanceMinor: 1250000,
    );
    expect(ok, isTrue);
    expect(cubit.state.overview.activePeriod!.openingBalanceMinor, 1250000);
    expect(cubit.state.overview.availableBalanceMinor, 1250000);
    expect(
      (await settingsRepo.load()).defaultOpeningBalanceMinor,
      1250000,
    );
    // Archived P1 keeps its original opening balance.
    final p1Summary = cubit.state.overview.allSummaries.firstWhere(
      (s) => s.period.id == p1Id,
    );
    expect(p1Summary.openingBalanceMinor, 1000000);

    // Closed P1 opening balance cannot be modified.
    final closedAttempt = await cubit.updateActivePeriodOpeningBalance(
      periodId: p1Id,
      openingBalanceMinor: 900000,
    );
    expect(closedAttempt, isFalse);
    expect(cubit.state.errorCode, 'period_closed_opening_balance_immutable');

    // Subsequent reset without explicit override inherits saved default (1,250,000).
    final resetOk = await cubit.resetPeriod(
      name: 'P3',
      closingEndDate: DateTime(2026, 3, 4),
      newStartDate: DateTime(2026, 3, 5),
      newEndDate: DateTime(2026, 4, 4),
    );
    expect(resetOk, isTrue);
    expect(cubit.state.overview.activePeriod!.openingBalanceMinor, 1250000);
    expect(cubit.state.overview.availableBalanceMinor, 1250000);
  });

  test('updateActivePeriodBudget does not alter available balance and blocks closed periods', () async {
    await cubit.startFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 5),
      endDate: DateTime(2026, 2, 4),
      budgetMinor: 1000000,
      openingBalanceMinor: 200000,
    );
    final p1Id = cubit.state.overview.activePeriod!.id;
    await cubit.resetPeriod(
      name: 'P2',
      closingEndDate: DateTime(2026, 2, 4),
      newStartDate: DateTime(2026, 2, 5),
      newEndDate: DateTime(2026, 3, 4),
      newBudgetMinor: 1000000,
      newOpeningBalanceMinor: 300000,
    );
    final p2Id = cubit.state.overview.activePeriod!.id;

    final ok = await cubit.updateActivePeriodBudget(
      periodId: p2Id,
      budgetMinor: 1250000,
    );
    expect(ok, isTrue);
    expect(cubit.state.overview.activePeriod!.budgetMinor, 1250000);
    // Available balance remains strictly opening balance (300,000), never budgetMinor.
    expect(cubit.state.overview.availableBalanceMinor, 300000);

    // Closed P1 budget cannot be modified.
    final closedAttempt = await cubit.updateActivePeriodBudget(
      periodId: p1Id,
      budgetMinor: 900000,
    );
    expect(closedAttempt, isFalse);
    expect(cubit.state.errorCode, 'period_closed_budget_immutable');
  });

  test('deleting the empty active period returns to no active period',
      () async {
    await cubit.startFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 50000,
    );
    final activeId = cubit.state.overview.activePeriod!.id;

    final ok = await cubit.deletePeriod(activeId);
    expect(ok, isTrue);
    expect(cubit.state.overview.hasActivePeriod, isFalse);
    expect(cubit.state.overview.allSummaries, isEmpty);
    expect(cubit.state.overview.availableBalanceMinor, 0);
    expect(cubit.state.overview.totalFundsMinor, 0);
    expect(cubit.state.errorCode, isNull);
  });

  test('deleting a period with transactions fails and keeps the period',
      () async {
    await cubit.startFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 100000,
    );
    final categoryId = await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            name: 'Salary',
            type: 'income',
            icon: 'circle',
            color: 0xFF0F766E,
          ),
        );
    // Add the transaction through the repository so it lands in the
    // period the same way the app does it.
    final transactions = TransactionRepositoryImpl(db);
    await transactions.addTransaction(
      type: TransactionType.income,
      amountMinor: 100000,
      categoryId: categoryId,
      title: 'Salary',
      date: DateTime(2026, 1, 10),
    );
    await cubit.load();
    final activeId = cubit.state.overview.activePeriod!.id;

    final ok = await cubit.deletePeriod(activeId);
    expect(ok, isFalse);
    expect(cubit.state.errorCode, 'period_has_transactions');
    expect(cubit.state.overview.hasActivePeriod, isTrue);
    expect(cubit.state.overview.availableBalanceMinor, 200000);
    expect(cubit.state.overview.totalFundsMinor, 200000);
  });

  test('renaming updates the name and nothing else', () async {
    await cubit.startFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 100000,
    );
    final activeId = cubit.state.overview.activePeriod!.id;

    final ok = await cubit.renamePeriod(
      periodId: activeId,
      name: 'January',
    );
    expect(ok, isTrue);
    final renamed = cubit.state.overview.activePeriod!;
    expect(renamed.name, 'January');
    expect(renamed.startDate, DateTime(2026, 1, 5));
    expect(renamed.openingBalanceMinor, 100000);
  });

  test('renaming with an empty name fails and keeps the old name',
      () async {
    await cubit.startFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    final activeId = cubit.state.overview.activePeriod!.id;

    final ok = await cubit.renamePeriod(periodId: activeId, name: '  ');
    expect(ok, isFalse);
    expect(cubit.state.errorCode, 'period_name_required');
    expect(cubit.state.overview.activePeriod!.name, 'Period 1');
  });
}
