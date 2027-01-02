import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:amizan/core/errors/failures.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/data/repositories/period_repository_impl.dart';
import 'package:amizan/data/repositories/transaction_repository_impl.dart';
import 'package:amizan/domain/entities/transaction.dart';
import 'package:amizan/domain/repositories/period_repository.dart';

void main() {
  late AppDatabase db;
  late PeriodRepository periods;
  late TransactionRepositoryImpl transactions;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    periods = PeriodRepositoryImpl(db);
    transactions = TransactionRepositoryImpl(db);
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

  test('createFirstPeriod then a second one fails', () async {
    final first = await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 100000,
    );
    expect(first.id, greaterThan(0));
    expect(first.openingBalanceMinor, 100000);
    expect(first.isActive, isTrue);

    await expectLater(
      () => periods.createFirstPeriod(
        name: 'Period 2',
        startDate: DateTime(2026, 2, 12),
        openingBalanceMinor: 0,
      ),
      throwsA(isA<ValidationFailure>()),
    );
    expect(await periods.getAvailableBalanceMinor(), 100000);
    expect(await periods.getTotalFundsMinor(), 100000);
  });

  test('reset closes the old period and opens a new one atomically without carryover', () async {
    final first = await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      endDate: DateTime(2026, 2, 4),
      budgetMinor: 500000, // Reference only — must NOT be added to available balance.
      openingBalanceMinor: 1000000,
    );
    final foodId = await addCategory('Food', 'expense');
    final savingsId = await addCategory('Savings', 'savings');
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 800000,
      categoryId: foodId,
      title: 'Expenses',
      date: DateTime(2026, 1, 10),
    );
    await transactions.addTransaction(
      type: TransactionType.savings,
      amountMinor: 200000,
      categoryId: savingsId,
      title: 'Monthly savings',
      date: DateTime(2026, 1, 20),
    );

    final second = await periods.resetPeriod(
      name: 'Period 2',
      newStartDate: DateTime(2026, 2, 5),
      newEndDate: DateTime(2026, 3, 4),
      newBudgetMinor: 777000, // Reference only — must NOT affect available balance.
      newOpeningBalanceMinor: 1000000,
    );
    expect(second.isActive, isTrue);
    expect(second.budgetMinor, 777000);
    // New period starts with its configured opening balance, with no carryover.
    expect(second.openingBalanceMinor, 1000000);

    final closed = await periods.getPeriodById(first.id);
    expect(closed!.isActive, isFalse);
    expect(closed.endDate, DateTime(2026, 2, 4));
    expect(closed.openingBalanceMinor, 1000000);
    expect(closed.closingBalanceMinor, 0);
    expect(closed.closedAt, isNotNull);

    // Exactly one active period.
    final all = await periods.getAllPeriods();
    expect(all.where((p) => p.isActive), hasLength(1));
    expect(await periods.getActivePeriod(), isNotNull);
    // Available = 10,000, Accumulated Savings = 2,000, Total Funds = 12,000.
    expect(await periods.getAvailableBalanceMinor(), 1000000);
    expect(await periods.getAccumulatedSavingsMinor(), 200000);
    expect(await periods.getTotalFundsMinor(), 1200000);
    // New period starts completely fresh.
    final summary = await periods.getSummary(second.id);
    expect(summary.totalIncomeMinor, 0);
    expect(summary.totalExpenseMinor, 0);
    expect(summary.totalSavingsMinor, 0);
    expect(summary.availableBalanceMinor, 1000000);
    expect(summary.remainingBudgetMinor, 1000000);
    expect(summary.transactionCount, 0);
  });

  test('reset with an explicit previous end date requires a later start unless closing early', () async {
    await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      budgetMinor: 1000000,
    );
    // Close it once with an explicit end via a first reset.
    final second = await periods.resetPeriod(
      name: 'Period 2',
      newStartDate: DateTime(2026, 2, 12),
      newEndDate: DateTime(2026, 3, 10),
      newBudgetMinor: 1000000,
    );
    expect(second.endDate, DateTime(2026, 3, 10));

    await expectLater(
      () => periods.resetPeriod(
        name: 'Period 3',
        newStartDate: DateTime(2026, 3, 10),
      ),
      throwsA(isA<ValidationFailure>()),
    );
    // Failed reset changed nothing: Period 2 is still active.
    expect((await periods.getActivePeriod())!.id, second.id);

    // Explicit early closing on March 2 succeeds and preserves exact selected date.
    final third = await periods.resetPeriod(
      name: 'Period 3',
      closingEndDate: DateTime(2026, 3, 2),
      newStartDate: DateTime(2026, 3, 3),
      newEndDate: DateTime(2026, 4, 2),
      newBudgetMinor: 1200000,
    );
    final closedSecond = await periods.getPeriodById(second.id);
    expect(closedSecond!.endDate, DateTime(2026, 3, 2));
    expect(closedSecond.budgetMinor, 1000000);
    expect(third.startDate, DateTime(2026, 3, 3));
    expect(third.endDate, DateTime(2026, 4, 2));
    expect(third.budgetMinor, 1200000);
    expect(third.openingBalanceMinor, 0);
  });

  test('early closing rejects closingEndDate before period startDate', () async {
    await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      endDate: DateTime(2026, 2, 4),
      budgetMinor: 1000000,
    );

    await expectLater(
      () => periods.resetPeriod(
        name: 'Period 2',
        closingEndDate: DateTime(2026, 1, 4),
        newStartDate: DateTime(2026, 1, 5),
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

  test('reset preserves notes and never carries unspent balance into next period', () async {
    await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 1000000,
    );
    final foodId = await addCategory('Food', 'expense');
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 400000,
      categoryId: foodId,
      title: 'Groceries',
      date: DateTime(2026, 1, 10),
    );
    // Period 1 has 600,000 remaining. On close, that leftover automatically
    // moves to accumulated savings (not into Period 2's opening balance).
    // Period 2 starts with its own configured opening balance (1,000,000).
    final second = await periods.resetPeriod(
      name: 'Period 2',
      newStartDate: DateTime(2026, 2, 12),
      newOpeningBalanceMinor: 1000000,
      notes: 'Fresh monthly cycle',
    );
    expect(second.openingBalanceMinor, 1000000);
    expect(second.notes, 'Fresh monthly cycle');
    expect(await periods.getAvailableBalanceMinor(), 1000000);
    expect(await periods.getAccumulatedSavingsMinor(), 600000);
    expect(await periods.getTotalFundsMinor(), 1600000);
  });

  test('reset without an active period fails', () async {
    await expectLater(
      () => periods.resetPeriod(
        name: 'Period 1',
        newStartDate: DateTime(2026, 1, 5),
      ),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test('summary math and total balance across periods', () async {
    await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 10000,
    );
    final incomeId = await addCategory('Salary', 'income');
    final expenseId = await addCategory('Food', 'expense');
    await transactions.addTransaction(
      type: TransactionType.income,
      amountMinor: 1000000,
      categoryId: incomeId,
      title: 'Salary',
      date: DateTime(2026, 1, 10),
    );
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 400000,
      categoryId: expenseId,
      title: 'Groceries',
      date: DateTime(2026, 1, 20),
    );
    final active = (await periods.getActivePeriod())!;
    final summary = await periods.getSummary(active.id);
    expect(summary.totalIncomeMinor, 1000000);
    expect(summary.totalExpenseMinor, 400000);
    expect(summary.netMinor, 600000);
    expect(summary.closingBalanceMinor, 610000);
    expect(summary.transactionCount, 2);
    expect(await periods.getAvailableBalanceMinor(), 610000);
    expect(await periods.getTotalFundsMinor(), 610000);
  });

  test('deleting an empty period removes it cleanly', () async {
    final first = await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 100000,
    );
    final second = await periods.resetPeriod(
      name: 'Period 2',
      newStartDate: DateTime(2026, 2, 12),
      newOpeningBalanceMinor: 100000,
    );

    await periods.deletePeriod(first.id);

    expect(await periods.getPeriodById(first.id), isNull);
    // The surviving period is untouched.
    expect((await periods.getActivePeriod())!.id, second.id);
    expect(await periods.getAvailableBalanceMinor(), 100000);
    expect(await periods.getTotalFundsMinor(), 100000);
  });

  test('deleting a period with transactions is refused, data intact',
      () async {
    final first = await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 100000,
    );
    final categoryId = await addCategory('Salary', 'income');
    await transactions.addTransaction(
      type: TransactionType.income,
      amountMinor: 500000,
      categoryId: categoryId,
      title: 'Salary',
      date: DateTime(2026, 1, 10),
    );

    await expectLater(
      () => periods.deletePeriod(first.id),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'period_has_transactions',
        ),
      ),
    );

    // Nothing was deleted: the period, its transaction and the
    // balance are all exactly as before.
    expect(await periods.getPeriodById(first.id), isNotNull);
    expect(
      (await periods.getSummary(first.id)).transactionCount,
      1,
    );
    expect(await periods.getAvailableBalanceMinor(), 600000);
    expect(await periods.getTotalFundsMinor(), 600000);
  });

  test('deleting the empty active period leaves no active period',
      () async {
    final first = await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 50000,
    );
    await periods.deletePeriod(first.id);

    expect(await periods.getActivePeriod(), isNull);
    expect(await periods.getAllPeriods(), isEmpty);
    expect(await periods.getAvailableBalanceMinor(), 0);
    expect(await periods.getTotalFundsMinor(), 0);
  });

  test('deleting a missing period fails with not found', () async {
    await expectLater(
      () => periods.deletePeriod(999),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test('total balance stays consistent after deleting an empty period',
      () async {
    await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 100000,
    );
    final second = await periods.resetPeriod(
      name: 'Period 2',
      newStartDate: DateTime(2026, 2, 12),
      newOpeningBalanceMinor: 100000,
    );
    final categoryId = await addCategory('Bonus', 'income');
    await transactions.addTransaction(
      type: TransactionType.income,
      amountMinor: 50000,
      categoryId: categoryId,
      title: 'Bonus',
      date: DateTime(2026, 2, 15),
    );
    // Period 1 closed with 100,000 unspent -> automatically counted in savings.
    expect(await periods.getAvailableBalanceMinor(), 150000);
    expect(await periods.getAccumulatedSavingsMinor(), 100000);
    expect(await periods.getTotalFundsMinor(), 250000);

    // Period 1 is empty, so it can go; Period 2's opening balance + income stay intact.
    final first = (await periods.getAllPeriods()).firstWhere(
      (p) => p.id != second.id,
    );
    await periods.deletePeriod(first.id);

    expect(await periods.getAvailableBalanceMinor(), 150000);
    expect(await periods.getAccumulatedSavingsMinor(), 0);
    expect(await periods.getTotalFundsMinor(), 150000);
    expect((await periods.getActivePeriod())!.id, second.id);
  });

  test('renaming changes only the name', () async {
    final first = await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 100000,
      notes: 'keep me',
    );
    final renamed = await periods.renamePeriod(
      id: first.id,
      name: '  January  ',
    );

    expect(renamed.name, 'January');
    expect(renamed.startDate, first.startDate);
    expect(renamed.endDate, first.endDate);
    expect(renamed.openingBalanceMinor, first.openingBalanceMinor);
    expect(renamed.closingBalanceMinor, first.closingBalanceMinor);
    expect(renamed.status, first.status);
    expect(renamed.notes, first.notes);
    expect((await periods.getPeriodById(first.id))!.name, 'January');
  });

  test('renaming with an empty or too-long name fails', () async {
    final first = await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    await expectLater(
      () => periods.renamePeriod(id: first.id, name: '   '),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'period_name_required',
        ),
      ),
    );
    await expectLater(
      () => periods.renamePeriod(id: first.id, name: 'x' * 121),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'period_name_too_long',
        ),
      ),
    );
    expect((await periods.getPeriodById(first.id))!.name, 'Period 1');
  });

  test('renaming a missing period fails with not found', () async {
    await expectLater(
      () => periods.renamePeriod(id: 999, name: 'Nope'),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  group('updatePeriodOpeningBalance (independent active-period opening balance editing)', () {
    test('updates active period opening balance without modifying archived periods or transactions', () async {
      final first = await periods.createFirstPeriod(
        name: 'Period 1',
        startDate: DateTime(2026, 1, 5),
        endDate: DateTime(2026, 2, 4),
        openingBalanceMinor: 1000000,
      );
      final savingsId = await addCategory('Savings', 'savings');
      await transactions.addTransaction(
        type: TransactionType.savings,
        amountMinor: 200000,
        categoryId: savingsId,
        title: 'Jan savings',
        date: DateTime(2026, 1, 20),
      );
      final second = await periods.resetPeriod(
        name: 'Period 2',
        newStartDate: DateTime(2026, 2, 5),
        newEndDate: DateTime(2026, 3, 4),
        newOpeningBalanceMinor: 500000,
      );

      final updated = await periods.updatePeriodOpeningBalance(
        id: second.id,
        openingBalanceMinor: 1250000,
      );
      expect(updated.openingBalanceMinor, 1250000);
      expect((await periods.getSummary(second.id)).availableBalanceMinor, 1250000);
      expect(await periods.getAvailableBalanceMinor(), 1250000);
      // Period 1 closed with 200k legacy savings + 800k leftover auto-saved = 1,000,000.
      expect(await periods.getAccumulatedSavingsMinor(), 1000000);
      expect(await periods.getTotalFundsMinor(), 2250000);
      // Archived first period retains its exact historical opening balance.
      expect((await periods.getPeriodById(first.id))!.openingBalanceMinor, 1000000);
      expect((await transactions.getAllTransactions()), hasLength(1));
    });

    test('rejects editing a closed period opening balance, negative, or overflowing values', () async {
      final first = await periods.createFirstPeriod(
        name: 'Period 1',
        startDate: DateTime(2026, 1, 5),
        endDate: DateTime(2026, 2, 4),
        openingBalanceMinor: 1000000,
      );
      final second = await periods.resetPeriod(
        name: 'Period 2',
        newStartDate: DateTime(2026, 2, 5),
        newOpeningBalanceMinor: 1000000,
      );

      await expectLater(
        () => periods.updatePeriodOpeningBalance(
          id: first.id,
          openingBalanceMinor: 900000,
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_closed_opening_balance_immutable',
          ),
        ),
      );
      await expectLater(
        () => periods.updatePeriodOpeningBalance(
          id: second.id,
          openingBalanceMinor: -100,
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_opening_balance_negative',
          ),
        ),
      );
      await expectLater(
        () => periods.updatePeriodOpeningBalance(
          id: second.id,
          openingBalanceMinor: 100000000000000,
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'amount_too_large',
          ),
        ),
      );
      expect((await periods.getPeriodById(first.id))!.openingBalanceMinor, 1000000);
    });
  });

  group('updatePeriodBudget (metadata only — never affects available balance)', () {
    test('updates active period budget without modifying archived periods or available balance', () async {
      final first = await periods.createFirstPeriod(
        name: 'Period 1',
        startDate: DateTime(2026, 1, 5),
        endDate: DateTime(2026, 2, 4),
        budgetMinor: 1000000,
        openingBalanceMinor: 300000,
      );
      final second = await periods.resetPeriod(
        name: 'Period 2',
        newStartDate: DateTime(2026, 2, 5),
        newEndDate: DateTime(2026, 3, 4),
        newBudgetMinor: 1000000,
        newOpeningBalanceMinor: 400000,
      );

      final updated = await periods.updatePeriodBudget(
        id: second.id,
        budgetMinor: 1250000,
      );
      expect(updated.budgetMinor, 1250000);
      // Available balance stays strictly equal to opening balance (400,000), not budgetMinor.
      expect((await periods.getSummary(second.id)).availableBalanceMinor, 400000);
      // Archived first period retains its original budget and opening balance.
      expect((await periods.getPeriodById(first.id))!.budgetMinor, 1000000);
      expect((await periods.getPeriodById(first.id))!.openingBalanceMinor, 300000);
    });

    test('rejects editing a closed period budget or negative budget', () async {
      final first = await periods.createFirstPeriod(
        name: 'Period 1',
        startDate: DateTime(2026, 1, 5),
        endDate: DateTime(2026, 2, 4),
        budgetMinor: 1000000,
      );
      final second = await periods.resetPeriod(
        name: 'Period 2',
        newStartDate: DateTime(2026, 2, 5),
        newBudgetMinor: 1000000,
      );

      await expectLater(
        () => periods.updatePeriodBudget(id: first.id, budgetMinor: 900000),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_closed_budget_immutable',
          ),
        ),
      );
      await expectLater(
        () => periods.updatePeriodBudget(id: second.id, budgetMinor: -100),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_budget_negative',
          ),
        ),
      );
      expect((await periods.getPeriodById(first.id))!.budgetMinor, 1000000);
    });
  });

  group('processOverduePeriods (automatic closing)', () {
    test('does not close on the scheduled end date, closes once the next day begins', () async {
      final first = await periods.createFirstPeriod(
        name: 'Jan Cycle',
        startDate: DateTime(2026, 1, 5),
        endDate: DateTime(2026, 2, 4),
        openingBalanceMinor: 1000000,
      );
      final foodId = await addCategory('Food', 'expense');
      final savingsId = await addCategory('Savings', 'savings');
      await transactions.addTransaction(
        type: TransactionType.expense,
        amountMinor: 800000,
        categoryId: foodId,
        title: 'Groceries',
        date: DateTime(2026, 1, 20),
      );
      await transactions.addTransaction(
        type: TransactionType.savings,
        amountMinor: 200000,
        categoryId: savingsId,
        title: 'Savings',
        date: DateTime(2026, 2, 4),
      );

      // On Feb 4 (the scheduled end date itself): must NOT auto-close yet.
      final onEndDate = await periods.processOverduePeriods(
        defaultOpeningBalanceMinor: 1000000,
        now: DateTime(2026, 2, 4, 23, 59),
      );
      expect(onEndDate, isEmpty);
      expect((await periods.getActivePeriod())!.id, first.id);

      // Once Feb 5 begins: Period 1 closes on Feb 4, Period 2 opens Feb 5 - Mar 4.
      final created = await periods.processOverduePeriods(
        defaultOpeningBalanceMinor: 1000000,
        defaultBudgetMinor: 999000, // Reference only — must NOT be added to available balance.
        now: DateTime(2026, 2, 5, 0, 1),
      );
      expect(created, hasLength(1));
      final closedFirst = (await periods.getPeriodById(first.id))!;
      expect(closedFirst.isActive, isFalse);
      expect(closedFirst.endDate, DateTime(2026, 2, 4));
      expect(closedFirst.openingBalanceMinor, 1000000);
      expect(closedFirst.closingBalanceMinor, 0);

      final second = created.single;
      expect(second.isActive, isTrue);
      expect(second.startDate, DateTime(2026, 2, 5));
      expect(second.endDate, DateTime(2026, 3, 4));
      expect(second.openingBalanceMinor, 1000000);

      // Historical transactions and accumulated savings are preserved.
      final firstSummary = await periods.getSummary(first.id);
      expect(firstSummary.totalExpenseMinor, 800000);
      expect(firstSummary.totalSavingsMinor, 200000);
      expect(firstSummary.transactionCount, 2);
      expect(await periods.getAvailableBalanceMinor(), 1000000);
      expect(await periods.getAccumulatedSavingsMinor(), 200000);
      expect(await periods.getTotalFundsMinor(), 1200000);
    });

    test('handles missed multi-period dates chronologically without duplicates', () async {
      await periods.createFirstPeriod(
        name: 'Jan Cycle',
        startDate: DateTime(2026, 1, 5),
        endDate: DateTime(2026, 2, 4),
        budgetMinor: 1000000,
      );

      // App stays closed until April 10: must transition Jan->Feb->Mar->Apr.
      final created = await periods.processOverduePeriods(
        defaultBudgetMinor: 1100000,
        now: DateTime(2026, 4, 10),
      );
      expect(created, hasLength(3));
      expect(created[0].startDate, DateTime(2026, 2, 5));
      expect(created[0].endDate, DateTime(2026, 3, 4));
      expect(created[1].startDate, DateTime(2026, 3, 5));
      expect(created[1].endDate, DateTime(2026, 4, 4));
      expect(created[2].startDate, DateTime(2026, 4, 5));
      expect(created[2].endDate, DateTime(2026, 5, 4));

      final all = await periods.getAllPeriods();
      expect(all, hasLength(4));
      expect(all.where((p) => p.isActive), hasLength(1));
      final active = (await periods.getActivePeriod())!;
      expect(active.startDate, DateTime(2026, 4, 5));
      expect(active.budgetMinor, 1100000);

      // Calling again (and concurrently) is idempotent: no duplicates created.
      final repeated = await Future.wait(<Future<List<dynamic>>>[
        periods.processOverduePeriods(
          defaultBudgetMinor: 1100000,
          now: DateTime(2026, 4, 10),
        ),
        periods.processOverduePeriods(
          defaultBudgetMinor: 1100000,
          now: DateTime(2026, 4, 10),
        ),
      ]);
      expect(repeated[0], isEmpty);
      expect(repeated[1], isEmpty);
      expect(await periods.getAllPeriods(), hasLength(4));
    });

    test('never automatically closes legacy periods with a null endDate', () async {
      final legacy = await periods.createFirstPeriod(
        name: 'Legacy Open Period',
        startDate: DateTime(2025, 1, 5),
        endDate: null,
        openingBalanceMinor: 500000,
      );

      final created = await periods.processOverduePeriods(
        defaultBudgetMinor: 1000000,
        now: DateTime(2026, 12, 10),
      );
      expect(created, isEmpty);
      expect((await periods.getActivePeriod())!.id, legacy.id);
      expect(await periods.getAllPeriods(), hasLength(1));
    });
  });

  group('extendPeriodEndDate', () {
    test('extends active period endDate and supports open-ended conversion', () async {
      final first = await periods.createFirstPeriod(
        name: 'Jan Cycle',
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 1, 31),
        openingBalanceMinor: 500000,
      );

      final extended = await periods.extendPeriodEndDate(
        id: first.id,
        newEndDate: DateTime(2026, 2, 15),
      );
      expect(extended.isActive, isTrue);
      expect(extended.endDate, DateTime(2026, 2, 15));
      expect(extended.openingBalanceMinor, 500000);

      final openEnded = await periods.extendPeriodEndDate(
        id: first.id,
        newEndDate: null,
      );
      expect(openEnded.endDate, isNull);
      expect((await periods.getActivePeriod())!.endDate, isNull);
    });

    test('rejects extending a closed period or picking a non-later date', () async {
      final first = await periods.createFirstPeriod(
        name: 'Jan Cycle',
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 1, 31),
      );

      await expectLater(
        () => periods.extendPeriodEndDate(
          id: first.id,
          newEndDate: DateTime(2026, 1, 31),
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_extend_not_later',
          ),
        ),
      );

      await periods.resetPeriod(
        name: 'Feb Cycle',
        closingEndDate: DateTime(2026, 1, 31),
        newStartDate: DateTime(2026, 2, 1),
        newEndDate: DateTime(2026, 2, 28),
      );
      await expectLater(
        () => periods.extendPeriodEndDate(
          id: first.id,
          newEndDate: DateTime(2026, 2, 10),
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'period_closed_immutable',
          ),
        ),
      );
    });
  });
}
