import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/data/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('schema creates tables and enforces a single active period', () async {
    final categoryId = await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            name: 'Food',
            type: 'expense',
            icon: 'restaurant',
            color: 0xFF0F766E,
          ),
        );
    expect(categoryId, greaterThan(0));

    final periodId = await db
        .into(db.financialPeriods)
        .insert(
          FinancialPeriodsCompanion.insert(
            name: 'Period 1',
            startDate: DateTime(2026, 1, 5),
            budgetMinor: const Value<int>(1000000),
            openingBalance: const Value<int>(0),
          ),
        );
    expect(periodId, greaterThan(0));

    // A second active period must fail (partial unique index).
    await expectLater(
      () => db
          .into(db.financialPeriods)
          .insert(
            FinancialPeriodsCompanion.insert(
              name: 'Period 2',
              startDate: DateTime(2026, 2, 12),
              openingBalance: const Value<int>(0),
            ),
          ),
      throwsA(isA<SqliteException>()),
    );

    final periods = await db.select(db.financialPeriods).get();
    expect(periods, hasLength(1));
    expect(periods.first.name, 'Period 1');
    expect(periods.first.budgetMinor, 1000000);

    // A transaction linked to the category and period can be stored.
    final transactionId = await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            type: 'expense',
            amountMinor: 400000,
            categoryId: categoryId,
            periodId: Value<int?>(periodId),
            title: 'Groceries',
            date: DateTime(2026, 1, 10),
          ),
        );
    expect(transactionId, greaterThan(0));
  });

  test('v1 to v2 migration adds budget_minor column and preserves existing rows', () async {
    // Close the setUp database before opening a separate in-memory migrated DB.
    await db.close();
    // Open a raw v1 schema database with an existing period row, then open
    // it through AppDatabase (schema v2) and verify non-destructive upgrade.
    final executor = NativeDatabase.memory(
      setup: (rawDb) {
        rawDb.execute('PRAGMA user_version = 1;');
        rawDb.execute('''
          CREATE TABLE financial_periods (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            start_date INTEGER NOT NULL,
            end_date INTEGER NULL,
            opening_balance INTEGER NOT NULL DEFAULT 0,
            closing_balance INTEGER NULL,
            status TEXT NOT NULL DEFAULT 'active',
            notes TEXT NULL,
            created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
            closed_at INTEGER NULL
          );
        ''');
        rawDb.execute(
          "INSERT INTO financial_periods (name, start_date, opening_balance, status) "
          "VALUES ('Legacy P1', 1767571200, 50000, 'active');",
        );
      },
    );
    db = AppDatabase.forTesting(executor);

    final rows = await db.select(db.financialPeriods).get();
    expect(rows, hasLength(1));
    expect(rows.first.name, 'Legacy P1');
    expect(rows.first.openingBalance, 50000);
    expect(rows.first.budgetMinor, 0);

    // Schema v3 tables are created cleanly during v1 -> v3 upgrade.
    final projectId = await db
        .into(db.projects)
        .insert(
          ProjectsCompanion.insert(
            name: 'Migrated Project',
            startDate: DateTime(2026, 2, 1),
          ),
        );
    expect(projectId, greaterThan(0));
  });
}
