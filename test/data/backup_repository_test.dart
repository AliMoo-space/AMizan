import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/data/database/app_database.dart';
import 'package:personal_expense_tracker/data/repositories/backup_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/period_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/savings_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/settings_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/transaction_repository_impl.dart';
import 'package:personal_expense_tracker/domain/entities/backup.dart';
import 'package:personal_expense_tracker/domain/entities/transaction.dart';
import 'package:personal_expense_tracker/domain/services/backup_codec.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // This test intentionally opens two in-memory databases in one
  // test (export from one, import into another); silence Drift's
  // multiple-database warning, which is only a debug-build notice.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late BackupRepositoryImpl backup;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currency', 'USD');
    await prefs.setInt('default_opening_balance_minor', 1250000);
    await prefs.setInt('default_monthly_budget_minor', 999000);
    await prefs.setBool('hide_balance', true);
    db = AppDatabase.forTesting(NativeDatabase.memory());
    backup = BackupRepositoryImpl(db, SettingsRepositoryImpl(prefs));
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

  Future<int> addPaymentMethod(String name, String type) => db
      .into(db.paymentMethods)
      .insert(PaymentMethodsCompanion.insert(name: name, type: type));

  /// Seeds two periods, transactions in both, a budget, a savings
  /// goal with a deposit, a recurring rule with one occurrence, and
  /// a payment method. Returns the ids needed by later assertions.
  Future<Map<String, int>> seed() async {
    final periods = PeriodRepositoryImpl(db);
    final transactions = TransactionRepositoryImpl(db);
    final savings = SavingsRepositoryImpl(db);
    final first = await periods.createFirstPeriod(
      name: 'Jan',
      startDate: DateTime(2026, 1, 5),
      endDate: DateTime(2026, 2, 4),
      budgetMinor: 700000,
      openingBalanceMinor: 900000,
    );
    final foodId = await addCategory('Food', 'expense');
    final salaryId = await addCategory('Salary', 'income');
    final savingsCatId = await addCategory('Savings', 'savings');
    final cashId = await addPaymentMethod('Cash', 'cash');
    await transactions.addTransaction(
      type: TransactionType.income,
      amountMinor: 200000,
      categoryId: salaryId,
      title: 'Bonus',
      date: DateTime(2026, 1, 6),
      paymentMethodId: cashId,
    );
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 400000,
      categoryId: foodId,
      title: 'Groceries',
      date: DateTime(2026, 1, 7),
    );
    await transactions.addTransaction(
      type: TransactionType.savings,
      amountMinor: 200000,
      categoryId: savingsCatId,
      title: 'Monthly savings',
      date: DateTime(2026, 1, 20),
    );
    final second = await periods.resetPeriod(
      name: 'Feb',
      newStartDate: DateTime(2026, 2, 5),
      newEndDate: DateTime(2026, 3, 4),
      newBudgetMinor: 800000,
      newOpeningBalanceMinor: 1150000,
    );
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 50000,
      categoryId: foodId,
      title: 'Bus',
      date: DateTime(2026, 2, 15),
    );
    final projectId = await db
        .into(db.projects)
        .insert(
          ProjectsCompanion.insert(
            name: 'Client App',
            clientName: const Value<String?>('Acme'),
            targetAmountMinor: const Value<int?>(1000000),
            startDate: DateTime(2026, 1, 10),
          ),
        );
    final memberId = await db
        .into(db.projectMembers)
        .insert(
          ProjectMembersCompanion.insert(
            projectId: projectId,
            name: 'Ahmed',
            role: const Value<String?>('Designer'),
            agreedAmountMinor: const Value<int?>(200000),
          ),
        );
    await db
        .into(db.projectEntries)
        .insert(
          ProjectEntriesCompanion.insert(
            projectId: projectId,
            type: 'income',
            amountMinor: 500000,
            title: 'Deposit',
            date: DateTime(2026, 1, 12),
          ),
        );
    await db
        .into(db.projectEntries)
        .insert(
          ProjectEntriesCompanion.insert(
            projectId: projectId,
            type: 'member_payout',
            amountMinor: 100000,
            title: 'First payout',
            memberId: Value<int?>(memberId),
            date: DateTime(2026, 1, 15),
          ),
        );
    final goal = await savings.createGoal(
      name: 'Phone',
      targetMinor: 2000000,
    );
    await savings.deposit(goalId: goal.id, amountMinor: 500000);
    final recurringId = await db
        .into(db.recurringTransactions)
        .insert(
          RecurringTransactionsCompanion.insert(
            type: 'expense',
            title: 'Rent',
            amountMinor: 300000,
            categoryId: foodId,
            frequency: 'monthly',
            startDate: DateTime(2026, 1, 5),
          ),
        );
    await db
        .into(db.recurringOccurrences)
        .insert(
          RecurringOccurrencesCompanion.insert(
            recurringId: recurringId,
            dueDate: DateTime(2026, 1, 5),
          ),
        );
    return <String, int>{
      'firstPeriod': first.id,
      'secondPeriod': second.id,
      'food': foodId,
      'salary': salaryId,
      'cash': cashId,
      'goal': goal.id,
      'recurring': recurringId,
    };
  }

  Future<int> count(TableInfo<Table, dynamic> table) async =>
      (await db.select(table).get()).length;

  test('export then import restores every table and the settings',
      () async {
    final ids = await seed();
    final document = await backup.exportBackup();
    expect(document.periods.length, 2);
    expect(document.transactions.length, 4);
    expect(document.settings['currencyCode'], 'USD');
    expect(document.settings['defaultOpeningBalanceMinor'], 1250000);
    expect(document.settings['defaultMonthlyBudgetMinor'], 999000);
    expect(document.settings['hideBalance'], isTrue);

    // Import into a fresh, empty database with different settings.
    SharedPreferences.setMockInitialValues(<String, Object>{
      'currency': 'EGP',
    });
    final prefs2 = await SharedPreferences.getInstance();
    final db2 = AppDatabase.forTesting(NativeDatabase.memory());
    final backup2 = BackupRepositoryImpl(db2, SettingsRepositoryImpl(prefs2));
    addTearDown(() async => db2.close());
    await backup2.importBackup(
      BackupCodec.decode(BackupCodec.encode(document)),
    );

    expect(await count(db2.financialPeriods), 2);
    expect(await count(db2.transactions), 4);
    expect(await count(db2.categories), 3);
    expect(await count(db2.projects), 1);
    expect(await count(db2.projectMembers), 1);
    expect(await count(db2.projectEntries), 2);
    expect(await count(db2.savingsGoals), 1);
    expect(await count(db2.goalMovements), 1);
    expect(await count(db2.recurringTransactions), 1);
    expect(await count(db2.recurringOccurrences), 1);
    expect(await count(db2.paymentMethods), 1);
    // Relationships survived with the original ids.
    final txs = await db2.select(db2.transactions).get();
    final bonus = txs.firstWhere((t) => t.title == 'Bonus');
    expect(bonus.amountMinor, 200000);
    expect(bonus.categoryId, ids['salary']);
    expect(bonus.periodId, ids['firstPeriod']);
    final savedTx = txs.firstWhere((t) => t.title == 'Monthly savings');
    expect(savedTx.type, 'savings');
    expect(savedTx.periodId, ids['firstPeriod']);
    final bus = txs.firstWhere((t) => t.title == 'Bus');
    expect(bus.periodId, ids['secondPeriod']);
    // The second period is still the single active one with preserved budget.
    final periods = await db2.select(db2.financialPeriods).get();
    expect(
      periods.where((p) => p.status == 'active').length,
      1,
    );
    expect(
      periods.firstWhere((p) => p.status == 'active').id,
      ids['secondPeriod'],
    );
    // Archived P1 (900k opening), active P2 (1,150k opening), and default
    // starting balance (1,250k) remain distinct and preserved across restore.
    expect(
      periods.firstWhere((p) => p.id == ids['firstPeriod']).openingBalance,
      900000,
    );
    expect(
      periods.firstWhere((p) => p.id == ids['secondPeriod']).openingBalance,
      1150000,
    );
    expect(
      periods.firstWhere((p) => p.id == ids['firstPeriod']).budgetMinor,
      700000,
    );
    expect(
      periods.firstWhere((p) => p.id == ids['secondPeriod']).budgetMinor,
      800000,
    );
    // Archived P1 (opening 900k + bonus 200k - groceries 400k - legacy savings 200k
    // = 500k leftover auto-saved + 200k legacy savings = 700k total savings).
    // Active P2: Available = 1,150,000 - 50,000 = 1,100,000 (budgetMinor is NOT added);
    // Accumulated Savings = 700,000; Total Funds = 1,800,000.
    final periodsRepo = PeriodRepositoryImpl(db2);
    expect(await periodsRepo.getAvailableBalanceMinor(), 1100000);
    expect(await periodsRepo.getAccumulatedSavingsMinor(), 700000);
    expect(await periodsRepo.getTotalFundsMinor(), 1800000);
    // Settings were restored from the backup, not the fresh prefs.
    expect(prefs2.getString('currency'), 'USD');
    expect(prefs2.getInt('default_opening_balance_minor'), 1250000);
    expect(prefs2.getInt('default_monthly_budget_minor'), 999000);
    expect(prefs2.getBool('hide_balance'), isTrue);
  });

  test('importing an older backup without defaultOpeningBalanceMinor defaults it to 0 and preserves historical periods', () async {
    final ids = await seed();
    final exported = await backup.exportBackup();
    final legacySettings = Map<String, dynamic>.from(exported.settings)
      ..remove('defaultOpeningBalanceMinor')
      ..remove('hideBalance');
    final legacyDoc = BackupDocument(
      schemaVersion: exported.schemaVersion,
      appId: exported.appId,
      exportedAt: exported.exportedAt,
      settings: legacySettings,
      periods: exported.periods,
      transactions: exported.transactions,
      categories: exported.categories,
      projects: exported.projects,
      projectMembers: exported.projectMembers,
      projectEntries: exported.projectEntries,
      savingsGoals: exported.savingsGoals,
      goalMovements: exported.goalMovements,
      recurringTransactions: exported.recurringTransactions,
      recurringOccurrences: exported.recurringOccurrences,
      paymentMethods: exported.paymentMethods,
      appSettings: exported.appSettings,
    );

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefsLegacy = await SharedPreferences.getInstance();
    final dbLegacy = AppDatabase.forTesting(NativeDatabase.memory());
    final backupLegacy = BackupRepositoryImpl(
      dbLegacy,
      SettingsRepositoryImpl(prefsLegacy),
    );
    addTearDown(() async => dbLegacy.close());

    await backupLegacy.importBackup(
      BackupCodec.decode(BackupCodec.encode(legacyDoc)),
    );
    expect(prefsLegacy.getInt('default_opening_balance_minor'), 0);
    expect(prefsLegacy.getBool('hide_balance'), isFalse);
    final restoredPeriods = await dbLegacy.select(dbLegacy.financialPeriods).get();
    expect(
      restoredPeriods
          .firstWhere((p) => p.id == ids['firstPeriod'])
          .openingBalance,
      900000,
    );
    expect(
      restoredPeriods
          .firstWhere((p) => p.id == ids['secondPeriod'])
          .openingBalance,
      1150000,
    );
  });

  test('a failed import leaves the current data untouched', () async {
    await seed();
    final document = await backup.exportBackup();
    // Two categories with the same (name, type) pass the codec
    // (it only checks duplicate ids) but violate the database's
    // unique index — the restore must roll back completely.
    final tampered = BackupDocument(
      schemaVersion: document.schemaVersion,
      appId: document.appId,
      exportedAt: document.exportedAt,
      settings: document.settings,
      periods: document.periods,
      transactions: document.transactions,
      categories: <Map<String, dynamic>>[
        ...document.categories,
        <String, dynamic>{
          'id': 99,
          'name': 'Food',
          'type': 'expense',
          'icon': 'circle',
          'color': 1,
          'isDefault': false,
          'createdAt': '2026-01-05T00:00:00.000',
        },
      ],
      projects: document.projects,
      projectMembers: document.projectMembers,
      projectEntries: document.projectEntries,
      savingsGoals: document.savingsGoals,
      goalMovements: document.goalMovements,
      recurringTransactions: document.recurringTransactions,
      recurringOccurrences: document.recurringOccurrences,
      paymentMethods: document.paymentMethods,
      appSettings: document.appSettings,
    );
    await expectLater(
      () => backup.importBackup(tampered),
      throwsA(anything),
    );
    expect(await count(db.transactions), 4);
    expect(await count(db.categories), 3);
    expect(await count(db.financialPeriods), 2);
    final periodsRepo = PeriodRepositoryImpl(db);
    expect(await periodsRepo.getAvailableBalanceMinor(), 1100000);
    expect(await periodsRepo.getAccumulatedSavingsMinor(), 700000);
    expect(await periodsRepo.getTotalFundsMinor(), 1800000);
  });

  test('CSV exports contain headers and resolved names', () async {
    await seed();
    final txCsv = await backup.exportTransactionsCsv();
    expect(
      txCsv.split('\n').first,
      'id,date,time,type,title,description,category,payment_method,period,amount_minor,amount,currency,notes',
    );
    expect(txCsv, contains('Bonus'));
    expect(txCsv, contains('Monthly savings'));
    expect(txCsv, contains('Food'));
    expect(txCsv, contains('Cash'));
    expect(txCsv, contains('Jan'));
    expect(txCsv, contains('2000.00'));
    final periodsCsv = await backup.exportPeriodsCsv();
    expect(
      periodsCsv.split('\n').first,
      'id,name,start_date,end_date,status,budget_minor,opening_balance_minor,income_minor,expense_minor,savings_minor,net_minor,available_balance_minor,transaction_count',
    );
    expect(periodsCsv, contains('Jan'));
    expect(periodsCsv, contains('Feb'));
  });

  test('clearAllData empties every data table but keeps the settings',
      () async {
    await seed();
    expect(await count(db.financialPeriods), 2);
    expect(await count(db.transactions), 4);
    expect(await count(db.categories), 3);
    expect(await count(db.projects), 1);
    expect(await count(db.projectMembers), 1);
    expect(await count(db.projectEntries), 2);
    expect(await count(db.savingsGoals), 1);
    expect(await count(db.goalMovements), 1);
    expect(await count(db.recurringTransactions), 1);
    expect(await count(db.recurringOccurrences), 1);
    expect(await count(db.paymentMethods), 1);

    await backup.clearAllData();

    expect(await count(db.financialPeriods), 0);
    expect(await count(db.transactions), 0);
    expect(await count(db.categories), 0);
    expect(await count(db.projects), 0);
    expect(await count(db.projectMembers), 0);
    expect(await count(db.projectEntries), 0);
    expect(await count(db.savingsGoals), 0);
    expect(await count(db.goalMovements), 0);
    expect(await count(db.recurringTransactions), 0);
    expect(await count(db.recurringOccurrences), 0);
    expect(await count(db.paymentMethods), 0);
    // Settings survive the wipe: currency is still USD.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('currency'), 'USD');
    expect(await PeriodRepositoryImpl(db).getAvailableBalanceMinor(), 0);
    expect(await PeriodRepositoryImpl(db).getAccumulatedSavingsMinor(), 0);
    expect(await PeriodRepositoryImpl(db).getTotalFundsMinor(), 0);
  });
}
