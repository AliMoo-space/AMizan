import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/data/repositories/category_repository_impl.dart';
import 'package:amizan/data/repositories/payment_method_repository_impl.dart';
import 'package:amizan/data/repositories/period_repository_impl.dart';
import 'package:amizan/data/repositories/transaction_repository_impl.dart';
import 'package:amizan/domain/entities/category.dart';
import 'package:amizan/domain/entities/payment_method.dart';
import 'package:amizan/domain/entities/transaction.dart';
import 'package:amizan/domain/entities/transaction_filter.dart';
import 'package:amizan/features/transactions/presentation/cubit/transactions_cubit.dart';

void main() {
  late AppDatabase db;
  late TransactionsCubit cubit;
  late int foodId;
  late int salaryId;
  late int periodId;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final periods = PeriodRepositoryImpl(db);
    final period = await periods.createFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    periodId = period.id;
    cubit = TransactionsCubit(
      TransactionRepositoryImpl(db),
      periods,
    );
    await CategoryRepositoryImpl(db).addCategory(
      name: 'Food',
      type: CategoryType.expense,
      icon: 'restaurant',
      color: 0xFFEF6C00,
    );
    await CategoryRepositoryImpl(db).addCategory(
      name: 'Salary',
      type: CategoryType.income,
      icon: 'work',
      color: 0xFF1B5E20,
    );
    await PaymentMethodRepositoryImpl(db).addPaymentMethod(
      name: 'Cash',
      type: PaymentMethodType.cash,
    );
    await cubit.load();
    final categories = await CategoryRepositoryImpl(db).getAllCategories();
    foodId = categories.firstWhere((c) => c.name == 'Food').id;
    salaryId = categories.firstWhere((c) => c.name == 'Salary').id;
  });

  tearDown(() async {
    await cubit.close();
    await db.close();
  });

  Future<void> addSampleData() async {
    await cubit.addTransaction(
      type: TransactionType.expense,
      amountMinor: 10000,
      categoryId: foodId,
      title: 'Lunch',
      date: DateTime(2026, 1, 10),
    );
    await cubit.addTransaction(
      type: TransactionType.income,
      amountMinor: 1000000,
      categoryId: salaryId,
      title: 'Salary',
      date: DateTime(2026, 1, 5),
    );
    await cubit.addTransaction(
      type: TransactionType.expense,
      amountMinor: 20000,
      categoryId: foodId,
      title: 'Dinner',
      date: DateTime(2026, 1, 20),
    );
  }

  test('load starts from an empty store and defaults the filter '
      'to the active period', () async {
    expect(cubit.state.isLoading, isFalse);
    expect(cubit.state.transactions, isEmpty);
    expect(cubit.state.filter.periodId, periodId);
    // Nothing is seeded: only the categories and methods this test
    // created exist.
    final categories = await CategoryRepositoryImpl(db).getAllCategories();
    expect(
      categories.map((c) => c.name),
      <String>['Salary', 'Food'],
    );
    final methods = await PaymentMethodRepositoryImpl(db)
        .getActivePaymentMethods();
    expect(methods.map((m) => m.name), <String>['Cash']);
  });

  test('add reloads the list and exposes it filtered', () async {
    await addSampleData();
    expect(cubit.state.transactions, hasLength(3));
    expect(cubit.state.filteredTransactions, hasLength(3));
    cubit.setTypeFilter(TransactionType.income);
    expect(cubit.state.filteredTransactions, hasLength(1));
    expect(cubit.state.filteredTransactions.first.title, 'Salary');
    cubit.setTypeFilter(null);
    cubit.setQuery('dinner');
    expect(cubit.state.filteredTransactions, hasLength(1));
    await cubit.clearFilters();
    expect(cubit.state.filteredTransactions, hasLength(3));
  });

  test('add with an invalid amount fails and sets the error code',
      () async {
    final result = await cubit.addTransaction(
      type: TransactionType.expense,
      amountMinor: 0,
      categoryId: foodId,
      title: 'Zero',
      date: DateTime(2026, 1, 10),
    );
    expect(result, isNull);
    expect(cubit.state.errorCode, 'transaction_amount_invalid');
    expect(cubit.state.transactions, isEmpty);
  });

  test('add with no covering period fails', () async {
    final result = await cubit.addTransaction(
      type: TransactionType.expense,
      amountMinor: 10000,
      categoryId: foodId,
      title: 'Too early',
      date: DateTime(2026, 1, 4),
    );
    expect(result, isNull);
    expect(cubit.state.errorCode, 'transaction_no_period_for_date');
  });

  test('recent, by-category and chart data come from real data', () async {
    await addSampleData();
    final recent = cubit.recentForPeriod(periodId);
    expect(
      recent.map((t) => t.title),
      <String>['Dinner', 'Lunch', 'Salary'],
    );
    // recentForPeriod defaults to 5; the third is the oldest.
    expect(cubit.recentForPeriod(periodId, limit: 2), hasLength(2));
    // Chart bars cover Jan 5..today; the two expense days hold values.
    final bars = cubit.expenseBarsForPeriod(
      periodId,
      DateTime(2026, 1, 5),
      DateTime(2026, 1, 20),
    );
    expect(bars, hasLength(16));
    expect(bars[5].totalMinor, 10000); // Jan 10
    expect(bars[15].totalMinor, 20000); // Jan 20
    expect(bars[0].totalMinor, 0); // Jan 5 (income only)
  });

  test('update and delete reload the list', () async {
    await addSampleData();
    final lunch = cubit.state.transactions.firstWhere(
      (t) => t.title == 'Lunch',
    );
    final updated = await cubit.updateTransaction(
      id: lunch.id,
      type: TransactionType.expense,
      amountMinor: 12000,
      categoryId: foodId,
      title: 'Lunch (edited)',
      date: DateTime(2026, 1, 10),
    );
    expect(updated, isNotNull);
    expect(
      cubit.state.transactions
          .firstWhere((t) => t.id == lunch.id)
          .amountMinor,
      12000,
    );
    final deleted = await cubit.deleteTransaction(lunch.id);
    expect(deleted, isTrue);
    expect(cubit.state.transactions, hasLength(2));
    expect(
      cubit.state.transactions.map((t) => t.title),
      isNot(contains('Lunch (edited)')),
    );
  });

  test('period filter switches the visible list', () async {
    await addSampleData();
    cubit.setPeriodFilter(null);
    expect(cubit.state.filteredTransactions, hasLength(3));
    cubit.setPeriodFilter(999);
    expect(cubit.state.filteredTransactions, isEmpty);
    expect(cubit.state.filter.sort, TransactionSort.dateDesc);
    cubit.setSort(TransactionSort.amountDesc);
    cubit.setPeriodFilter(periodId);
    expect(
      cubit.state.filteredTransactions.map((t) => t.title),
      <String>['Salary', 'Dinner', 'Lunch'],
    );
  });

  test('ignores concurrent addTransaction calls while already saving', () async {
    final first = cubit.addTransaction(
      type: TransactionType.expense,
      amountMinor: 1000,
      categoryId: foodId,
      title: 'Coffee',
      date: DateTime(2026, 1, 10),
    );
    final second = cubit.addTransaction(
      type: TransactionType.expense,
      amountMinor: 1000,
      categoryId: foodId,
      title: 'Coffee',
      date: DateTime(2026, 1, 10),
    );
    final results = await Future.wait([first, second]);
    expect(results[0], isNotNull);
    expect(results[1], isNull);
    expect(cubit.state.transactions, hasLength(1));
  });
}
