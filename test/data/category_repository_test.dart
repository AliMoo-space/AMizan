import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/core/errors/failures.dart';
import 'package:personal_expense_tracker/data/database/app_database.dart';
import 'package:personal_expense_tracker/data/repositories/category_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/period_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/recurring_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/transaction_repository_impl.dart';
import 'package:personal_expense_tracker/domain/entities/category.dart';
import 'package:personal_expense_tracker/domain/entities/recurring_transaction.dart';
import 'package:personal_expense_tracker/domain/entities/transaction.dart';

void main() {
  late AppDatabase db;
  late CategoryRepositoryImpl categories;
  late PeriodRepositoryImpl periods;
  late TransactionRepositoryImpl transactions;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    categories = CategoryRepositoryImpl(db);
    periods = PeriodRepositoryImpl(db);
    transactions = TransactionRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> addFood() async {
    final created = await categories.addCategory(
      name: 'Food',
      type: CategoryType.expense,
      icon: 'restaurant',
      color: 0xFFEF6C00,
    );
    return created.id;
  }

  Future<int> addSalary() async {
    final created = await categories.addCategory(
      name: 'Salary',
      type: CategoryType.income,
      icon: 'work',
      color: 0xFF1B5E20,
    );
    return created.id;
  }

  test('starts empty — no categories are seeded', () async {
    expect(await categories.getAllCategories(), isEmpty);
    expect(
      await categories.getCategoriesByType(CategoryType.expense),
      isEmpty,
    );
    expect(
      await categories.getCategoriesByType(CategoryType.income),
      isEmpty,
    );
  });

  test('added categories are listed income first, ordered by name',
      () async {
    await addFood();
    await addSalary();
    final all = await categories.getAllCategories();
    expect(all, hasLength(2));
    expect(all.first.name, 'Salary');
    expect(all.last.name, 'Food');
    // User-created categories are never flagged as defaults.
    expect(all.every((c) => !c.isDefault), isTrue);
  });

  test('duplicate names are rejected per type, case-insensitive', () async {
    await addFood();
    await expectLater(
      () => categories.addCategory(
        name: 'food',
        type: CategoryType.expense,
        icon: 'circle',
        color: 0xFF000000,
      ),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'category_already_exists',
        ),
      ),
    );
    // Same name for the other type is fine.
    final other = await categories.addCategory(
      name: 'Food',
      type: CategoryType.income,
      icon: 'circle',
      color: 0xFF000000,
    );
    expect(other.name, 'Food');
    final savingsCat = await categories.addCategory(
      name: 'Monthly Savings',
      type: CategoryType.savings,
      icon: 'savings',
      color: 0xFF0F766E,
    );
    expect(savingsCat.type, CategoryType.savings);
    final savingsList = await categories.getCategoriesByType(
      CategoryType.savings,
    );
    expect(savingsList.map((c) => c.id), <int>[savingsCat.id]);
  });

  test('empty names are rejected', () async {
    await expectLater(
      () => categories.addCategory(
        name: '   ',
        type: CategoryType.expense,
        icon: 'circle',
        color: 0xFF000000,
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('update renames a category', () async {
    final foodId = await addFood();
    final updated = await categories.updateCategory(
      id: foodId,
      name: 'Groceries',
      icon: 'shopping_bag',
      color: 0xFF0000FF,
    );
    expect(updated.name, 'Groceries');
    expect(updated.icon, 'shopping_bag');
    expect(updated.type, CategoryType.expense);
  });

  test('deleting an unused category just deletes it', () async {
    final foodId = await addFood();
    await categories.deleteCategory(foodId);
    expect(await categories.getCategoryById(foodId), isNull);
    expect(
      await categories.countTransactionsForCategory(foodId),
      0,
    );
  });

  test('deleting a used category without a move target fails', () async {
    final foodId = await addFood();
    await periods.createFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 10000,
      categoryId: foodId,
      title: 'Lunch',
      date: DateTime(2026, 1, 10),
    );
    await expectLater(
      () => categories.deleteCategory(foodId),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'category_has_transactions',
        ),
      ),
    );
    expect(await categories.getCategoryById(foodId), isNotNull);
  });

  test('deleting a used category moves its transactions first', () async {
    final foodId = await addFood();
    final other = await categories.addCategory(
      name: 'Other',
      type: CategoryType.expense,
      icon: 'more_horiz',
      color: 0xFF757575,
    );
    await periods.createFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 10000,
      categoryId: foodId,
      title: 'Lunch',
      date: DateTime(2026, 1, 10),
    );
    await categories.deleteCategory(foodId, moveTransactionsToId: other.id);
    expect(await categories.getCategoryById(foodId), isNull);
    final remaining = await transactions.getAllTransactions();
    expect(remaining, hasLength(1));
    expect(remaining.first.categoryId, other.id);
  });

  test('moving to a category of the other type fails', () async {
    final foodId = await addFood();
    final salaryId = await addSalary();
    await periods.createFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 10000,
      categoryId: foodId,
      title: 'Lunch',
      date: DateTime(2026, 1, 10),
    );
    await expectLater(
      () => categories.deleteCategory(
        foodId,
        moveTransactionsToId: salaryId,
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('deleting a category used by recurring rules requires replacement and moves them', () async {
    final recurring = RecurringRepositoryImpl(db);
    final foodId = await addFood();
    final other = await categories.addCategory(
      name: 'Other',
      type: CategoryType.expense,
      icon: 'more_horiz',
      color: 0xFF757575,
    );
    await recurring.createRecurring(
      title: 'Meal plan',
      type: 'expense',
      amountMinor: 50000,
      categoryId: foodId,
      frequency: RecurrenceFrequency.monthly,
      startDate: DateTime(2026, 1, 1),
    );

    expect(await categories.countRecurringForCategory(foodId), 1);
    await expectLater(
      () => categories.deleteCategory(foodId),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'category_has_transactions',
        ),
      ),
    );

    await categories.deleteCategory(foodId, moveTransactionsToId: other.id);
    expect(await categories.getCategoryById(foodId), isNull);
    final rules = await recurring.getAllRecurring();
    expect(rules, hasLength(1));
    expect(rules.first.categoryId, other.id);
  });
}
