import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:amizan/core/errors/failures.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/data/repositories/category_repository_impl.dart';
import 'package:amizan/data/repositories/period_repository_impl.dart';
import 'package:amizan/data/repositories/recurring_repository_impl.dart';
import 'package:amizan/data/repositories/transaction_repository_impl.dart';
import 'package:amizan/domain/entities/category.dart'
    as category_domain;
import 'package:amizan/domain/entities/recurring_transaction.dart'
    as recurring_domain;
import 'package:amizan/domain/repositories/recurring_repository.dart';

void main() {
  late AppDatabase db;
  late RecurringRepository rules;
  late PeriodRepositoryImpl periods;
  late TransactionRepositoryImpl transactions;
  late CategoryRepositoryImpl categories;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    rules = RecurringRepositoryImpl(db);
    periods = PeriodRepositoryImpl(db);
    transactions = TransactionRepositoryImpl(db);
    categories = CategoryRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> seedPeriod() async {
    await periods.createFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
  }

  Future<int> categoryId(String name) async {
    // No categories are seeded: create the one this test needs,
    // reusing it when the same test asks for it again.
    final existing = await categories.getAllCategories();
    final found = existing.where((c) => c.name == name).firstOrNull;
    if (found != null) return found.id;
    final created = await categories.addCategory(
      name: name,
      type: category_domain.CategoryType.expense,
      icon: 'circle',
      color: 0xFF0F766E,
    );
    return created.id;
  }

  Future<recurring_domain.RecurringTransaction> createRent({
    DateTime? startDate,
    DateTime? endDate,
    int amountMinor = 300000,
    recurring_domain.RecurrenceFrequency frequency =
        recurring_domain.RecurrenceFrequency.monthly,
  }) async {
    final foodId = await categoryId('Food');
    return rules.createRecurring(
      title: 'Rent',
      type: 'expense',
      amountMinor: amountMinor,
      categoryId: foodId,
      frequency: frequency,
      startDate: startDate ?? DateTime(2026, 1, 10),
      endDate: endDate,
    );
  }

  test('create and read back a rule', () async {
    await seedPeriod();
    final rule = await createRent();
    expect(rule.id, greaterThan(0));
    expect(rule.isActive, isTrue);
    expect(rule.lastGeneratedDate, isNull);
    final all = await rules.getAllRecurring();
    expect(all, hasLength(1));
    expect(all.first.title, 'Rent');
  });

  test('create rejects an empty title, bad amount or end before start',
      () async {
    await seedPeriod();
    final foodId = await categoryId('Food');
    await expectLater(
      () => rules.createRecurring(
        title: ' ',
        type: 'expense',
        amountMinor: 1000,
        categoryId: foodId,
        frequency: recurring_domain.RecurrenceFrequency.monthly,
        startDate: DateTime(2026, 1, 10),
      ),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      () => rules.createRecurring(
        title: 'Rent',
        type: 'expense',
        amountMinor: 0,
        categoryId: foodId,
        frequency: recurring_domain.RecurrenceFrequency.monthly,
        startDate: DateTime(2026, 1, 10),
      ),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      () => rules.createRecurring(
        title: 'Rent',
        type: 'expense',
        amountMinor: 1000,
        categoryId: foodId,
        frequency: recurring_domain.RecurrenceFrequency.monthly,
        startDate: DateTime(2026, 1, 10),
        endDate: DateTime(2026, 1, 9),
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('generation creates one transaction per due date', () async {
    await seedPeriod();
    await createRent();
    final result = await rules.generateDueOccurrences(
      upTo: DateTime(2026, 3, 15),
    );
    expect(result.generated, 3);
    expect(result.skipped, 0);
    final tx = await transactions.getAllTransactions();
    expect(tx, hasLength(3));
    final dates = tx.map((t) => t.date).toList()..sort();
    expect(dates, <DateTime>[
      DateTime(2026, 1, 10),
      DateTime(2026, 2, 10),
      DateTime(2026, 3, 10),
    ]);
    expect(tx.every((t) => t.amountMinor == 300000), isTrue);
    expect(tx.every((t) => t.title == 'Rent'), isTrue);
  });

  test('generation is idempotent: a second run creates nothing', () async {
    await seedPeriod();
    await createRent();
    await rules.generateDueOccurrences(upTo: DateTime(2026, 3, 15));
    final second = await rules.generateDueOccurrences(
      upTo: DateTime(2026, 3, 15),
    );
    expect(second.generated, 0);
    expect(second.skipped, 0);
    expect(await transactions.getAllTransactions(), hasLength(3));
    // A third run with a later horizon only adds the new dues.
    final third = await rules.generateDueOccurrences(
      upTo: DateTime(2026, 5, 15),
    );
    expect(third.generated, 2);
    expect(await transactions.getAllTransactions(), hasLength(5));
  });

  test('nothing is generated before the first due date', () async {
    await seedPeriod();
    await createRent(startDate: DateTime(2026, 2, 1));
    final result = await rules.generateDueOccurrences(
      upTo: DateTime(2026, 1, 20),
    );
    expect(result.generated, 0);
    expect(await transactions.getAllTransactions(), isEmpty);
  });

  test('generation stops at the end date', () async {
    await seedPeriod();
    await createRent(
      startDate: DateTime(2026, 1, 10),
      endDate: DateTime(2026, 2, 10),
    );
    final result = await rules.generateDueOccurrences(
      upTo: DateTime(2026, 3, 15),
    );
    expect(result.generated, 2);
    expect(await transactions.getAllTransactions(), hasLength(2));
  });

  test('monthly rule starting Jan 31 clamps to Feb 28 then Mar 31',
      () async {
    await seedPeriod();
    await createRent(startDate: DateTime(2026, 1, 31));
    final result = await rules.generateDueOccurrences(
      upTo: DateTime(2026, 3, 31),
    );
    expect(result.generated, 3);
    final tx = await transactions.getAllTransactions();
    final dates = tx.map((t) => t.date).toList()..sort();
    expect(dates, <DateTime>[
      DateTime(2026, 1, 31),
      DateTime(2026, 2, 28),
      DateTime(2026, 3, 31),
    ]);
  });

  test('due dates with no covering period are skipped, never retried',
      () async {
    await seedPeriod();
    // The period starts Jan 5 2026; dues before that have no period.
    await createRent(startDate: DateTime(2025, 12, 1));
    final result = await rules.generateDueOccurrences(
      upTo: DateTime(2026, 1, 20),
    );
    expect(result.generated, 0);
    expect(result.skipped, 2);
    expect(await transactions.getAllTransactions(), isEmpty);
    // Second run: the cursor advanced past the skipped dues.
    final second = await rules.generateDueOccurrences(
      upTo: DateTime(2026, 1, 20),
    );
    expect(second.generated, 0);
    expect(second.skipped, 0);
  });

  test('a new period never regenerates old occurrences', () async {
    await seedPeriod();
    await createRent();
    await rules.generateDueOccurrences(upTo: DateTime(2026, 3, 15));
    await periods.resetPeriod(
      name: 'P2',
      newStartDate: DateTime(2026, 3, 12),
    );
    final result = await rules.generateDueOccurrences(
      upTo: DateTime(2026, 3, 15),
    );
    expect(result.generated, 0);
    expect(await transactions.getAllTransactions(), hasLength(3));
  });

  test('a paused rule generates nothing; resuming continues', () async {
    await seedPeriod();
    final rule = await createRent();
    await rules.setActive(rule.id, false);
    final paused = await rules.generateDueOccurrences(
      upTo: DateTime(2026, 3, 15),
    );
    expect(paused.generated, 0);
    await rules.setActive(rule.id, true);
    final resumed = await rules.generateDueOccurrences(
      upTo: DateTime(2026, 3, 15),
    );
    expect(resumed.generated, 3);
  });

  test('updating a rule keeps the cursor: only new dues use new settings',
      () async {
    await seedPeriod();
    final rule = await createRent();
    await rules.generateDueOccurrences(upTo: DateTime(2026, 2, 15));
    final foodId = await categoryId('Food');
    await rules.updateRecurring(
      id: rule.id,
      title: 'Rent',
      type: 'expense',
      amountMinor: 400000,
      categoryId: foodId,
      frequency: recurring_domain.RecurrenceFrequency.monthly,
      startDate: DateTime(2026, 1, 10),
    );
    final result = await rules.generateDueOccurrences(
      upTo: DateTime(2026, 3, 15),
    );
    expect(result.generated, 1);
    final tx = await transactions.getAllTransactions();
    expect(tx, hasLength(3));
    final march = tx.firstWhere(
      (t) => t.date == DateTime(2026, 3, 10),
    );
    expect(march.amountMinor, 400000);
    final january = tx.firstWhere(
      (t) => t.date == DateTime(2026, 1, 10),
    );
    expect(january.amountMinor, 300000);
  });

  test('delete removes the rule but keeps generated transactions',
      () async {
    await seedPeriod();
    final rule = await createRent();
    await rules.generateDueOccurrences(upTo: DateTime(2026, 3, 15));
    await rules.deleteRecurring(rule.id);
    expect(await rules.getAllRecurring(), isEmpty);
    expect(await transactions.getAllTransactions(), hasLength(3));
    await expectLater(
      () => rules.deleteRecurring(rule.id),
      throwsA(isA<NotFoundFailure>()),
    );
  });
}
