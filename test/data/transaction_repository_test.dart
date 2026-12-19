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

  test('transaction is assigned to the period of its date', () async {
    final first = await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    final foodId = await addCategory('Food', 'expense');
    final result = await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 25000,
      categoryId: foodId,
      title: 'Lunch',
      date: DateTime(2026, 1, 20),
    );
    expect(result.transaction.periodId, first.id);
    expect(result.wasClosedPeriod, isFalse);
    expect(result.transaction.date, DateTime(2026, 1, 20));
  });

  test('transaction dated before any period fails', () async {
    await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    final foodId = await addCategory('Food', 'expense');
    await expectLater(
      () => transactions.addTransaction(
        type: TransactionType.expense,
        amountMinor: 25000,
        categoryId: foodId,
        title: 'Too early',
        date: DateTime(2026, 1, 4),
      ),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'transaction_no_period_for_date',
        ),
      ),
    );
  });

  test('transaction in a gap between periods fails', () async {
    await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    await periods.resetPeriod(
      name: 'Period 2',
      newStartDate: DateTime(2026, 2, 12),
      newEndDate: DateTime(2026, 3, 10),
    );
    // Period 1 was auto-closed on 2026-02-11 and Period 2 runs
    // 2026-02-12 to 2026-03-10, so 2026-03-11 belongs to no period.
    final foodId = await addCategory('Food', 'expense');
    await expectLater(
      () => transactions.addTransaction(
        type: TransactionType.expense,
        amountMinor: 25000,
        categoryId: foodId,
        title: 'Gap',
        date: DateTime(2026, 3, 11),
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('zero or negative amounts are rejected', () async {
    await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    final foodId = await addCategory('Food', 'expense');
    await expectLater(
      () => transactions.addTransaction(
        type: TransactionType.expense,
        amountMinor: 0,
        categoryId: foodId,
        title: 'Zero',
        date: DateTime(2026, 1, 10),
      ),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      () => transactions.addTransaction(
        type: TransactionType.expense,
        amountMinor: -100,
        categoryId: foodId,
        title: 'Negative',
        date: DateTime(2026, 1, 10),
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('transaction in a closed period is kept, flagged, period stays closed', () async {
    final first = await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    await periods.resetPeriod(
      name: 'Period 2',
      newStartDate: DateTime(2026, 2, 12),
    );
    final foodId = await addCategory('Food', 'expense');
    final result = await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 10000,
      categoryId: foodId,
      title: 'Late entry',
      date: DateTime(2026, 1, 25),
    );
    expect(result.wasClosedPeriod, isTrue);
    expect(result.transaction.periodId, first.id);
    expect(result.transaction.date, DateTime(2026, 1, 25));
    // The old period is still closed and was not reopened.
    final oldPeriod = await periods.getPeriodById(first.id);
    expect(oldPeriod!.isActive, isFalse);
    expect((await periods.getActivePeriod())!.name, 'Period 2');
    // The late entry counts in the old period's summary.
    final summary = await periods.getSummary(first.id);
    expect(summary.totalExpenseMinor, 10000);
    expect(summary.transactionCount, 1);
  });

  test('periodId snapshot never changes after a later reset', () async {
    final first = await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    final foodId = await addCategory('Food', 'expense');
    final result = await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 10000,
      categoryId: foodId,
      title: 'Groceries',
      date: DateTime(2026, 1, 10),
    );
    await periods.resetPeriod(
      name: 'Period 2',
      newStartDate: DateTime(2026, 2, 12),
    );
    final stored = await transactions.getTransactionsForPeriod(first.id);
    expect(stored, hasLength(1));
    expect(stored.first.id, result.transaction.id);
    expect(stored.first.periodId, first.id);
    expect(stored.first.date, DateTime(2026, 1, 10));
  });

  test('getTransactionsForPeriod returns newest first', () async {
    final first = await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    final foodId = await addCategory('Food', 'expense');
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 10000,
      categoryId: foodId,
      title: 'First',
      date: DateTime(2026, 1, 10),
    );
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 20000,
      categoryId: foodId,
      title: 'Second',
      date: DateTime(2026, 1, 20),
    );
    final stored = await transactions.getTransactionsForPeriod(first.id);
    expect(stored.map((t) => t.title), <String>['Second', 'First']);
  });

  test('payment method is stored and returned', () async {
    await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    final foodId = await addCategory('Food', 'expense');
    final methodId = await db.into(db.paymentMethods).insert(
      PaymentMethodsCompanion.insert(name: 'Cash', type: 'cash'),
    );
    final result = await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 10000,
      categoryId: foodId,
      title: 'Lunch',
      date: DateTime(2026, 1, 10),
      paymentMethodId: methodId,
    );
    expect(result.transaction.paymentMethodId, methodId);
    final fetched = await transactions.getTransactionById(
      result.transaction.id,
    );
    expect(fetched!.paymentMethodId, methodId);
  });

  test('update edits fields and moves the transaction on date change',
      () async {
    final first = await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    final second = await periods.resetPeriod(
      name: 'Period 2',
      newStartDate: DateTime(2026, 2, 12),
    );
    final foodId = await addCategory('Food', 'expense');
    final result = await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 10000,
      categoryId: foodId,
      title: 'Groceries',
      date: DateTime(2026, 1, 10),
    );
    final updated = await transactions.updateTransaction(
      id: result.transaction.id,
      type: TransactionType.expense,
      amountMinor: 15000,
      categoryId: foodId,
      title: 'Groceries (edited)',
      date: DateTime(2026, 2, 15),
    );
    expect(updated.transaction.amountMinor, 15000);
    expect(updated.transaction.title, 'Groceries (edited)');
    // The date moved into Period 2, so the snapshot moved with it.
    expect(updated.transaction.periodId, second.id);
    expect(updated.wasClosedPeriod, isFalse);
    expect(
      await transactions.getTransactionsForPeriod(first.id),
      isEmpty,
    );
    expect(
      (await transactions.getTransactionsForPeriod(second.id))
          .map((t) => t.id),
      <int>[result.transaction.id],
    );
  });

  test('update into a closed period keeps it there and flags it', () async {
    final first = await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    await periods.resetPeriod(
      name: 'Period 2',
      newStartDate: DateTime(2026, 2, 12),
    );
    final foodId = await addCategory('Food', 'expense');
    final result = await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 10000,
      categoryId: foodId,
      title: 'Groceries',
      date: DateTime(2026, 2, 15),
    );
    final updated = await transactions.updateTransaction(
      id: result.transaction.id,
      type: TransactionType.expense,
      amountMinor: 12000,
      categoryId: foodId,
      title: 'Groceries (late)',
      date: DateTime(2026, 1, 20),
    );
    expect(updated.wasClosedPeriod, isTrue);
    expect(updated.transaction.periodId, first.id);
    expect((await periods.getPeriodById(first.id))!.isActive, isFalse);
  });

  test('update with no covering period fails', () async {
    await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    final foodId = await addCategory('Food', 'expense');
    final result = await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 10000,
      categoryId: foodId,
      title: 'Groceries',
      date: DateTime(2026, 1, 10),
    );
    await expectLater(
      () => transactions.updateTransaction(
        id: result.transaction.id,
        type: TransactionType.expense,
        amountMinor: 10000,
        categoryId: foodId,
        title: 'Groceries',
        date: DateTime(2026, 1, 4),
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('delete removes the transaction; deleting twice fails', () async {
    await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    final foodId = await addCategory('Food', 'expense');
    final result = await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 10000,
      categoryId: foodId,
      title: 'Groceries',
      date: DateTime(2026, 1, 10),
    );
    await transactions.deleteTransaction(result.transaction.id);
    expect(
      await transactions.getTransactionById(result.transaction.id),
      isNull,
    );
    await expectLater(
      () => transactions.deleteTransaction(result.transaction.id),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test('getAllTransactions returns everything, newest first', () async {
    final first = await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    await periods.resetPeriod(
      name: 'Period 2',
      newStartDate: DateTime(2026, 2, 12),
    );
    final foodId = await addCategory('Food', 'expense');
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 10000,
      categoryId: foodId,
      title: 'First period',
      date: DateTime(2026, 1, 10),
    );
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 20000,
      categoryId: foodId,
      title: 'Second period',
      date: DateTime(2026, 2, 15),
    );
    final all = await transactions.getAllTransactions();
    expect(all, hasLength(2));
    expect(all.map((t) => t.title), <String>[
      'Second period',
      'First period',
    ]);
    expect(all.first.periodId, isNot(first.id));
  });

  test('savings transaction links to period and round-trips as TransactionType.savings', () async {
    final first = await periods.createFirstPeriod(
      name: 'Period 1',
      startDate: DateTime(2026, 1, 5),
      endDate: DateTime(2026, 2, 4),
      budgetMinor: 1000000,
    );
    final savingsCategoryId = await addCategory('Savings', 'savings');
    final result = await transactions.addTransaction(
      type: TransactionType.savings,
      amountMinor: 200000,
      categoryId: savingsCategoryId,
      title: 'Monthly savings',
      date: DateTime(2026, 1, 25),
    );
    expect(result.transaction.type, TransactionType.savings);
    expect(result.transaction.periodId, first.id);
    expect(result.wasClosedPeriod, isFalse);

    final loaded = await transactions.getTransactionById(result.transaction.id);
    expect(loaded!.type, TransactionType.savings);
    expect(loaded.amountMinor, 200000);
  });
}
