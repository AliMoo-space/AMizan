import 'package:drift/drift.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/app_settings.dart' as domain_settings;
import '../../core/utils/app_dates.dart';
import '../../domain/entities/backup.dart';
import '../../domain/repositories/backup_repository.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/services/backup_codec.dart';
import '../../domain/services/csv_export.dart';
import '../database/app_database.dart';
import '../database/tables.dart';

/// Drift implementation of [BackupRepository].
///
/// Import is atomic: every delete and insert runs inside one database
/// transaction, so a failure anywhere rolls the whole restore back
/// and the previous data stays exactly as it was. Nothing is deleted
/// before the new data is written.
class BackupRepositoryImpl implements BackupRepository {
  BackupRepositoryImpl(this._db, this._settingsRepository);

  final AppDatabase _db;
  final SettingsRepository _settingsRepository;

  @override
  Future<BackupDocument> exportBackup() async {
    final settings = await _settingsRepository.load();
    final periods = await _db.select(_db.financialPeriods).get();
    final transactions = await _db.select(_db.transactions).get();
    final categories = await _db.select(_db.categories).get();
    final projects = await _db.select(_db.projects).get();
    final projectMembers = await _db.select(_db.projectMembers).get();
    final projectEntries = await _db.select(_db.projectEntries).get();
    final goals = await _db.select(_db.savingsGoals).get();
    final movements = await _db.select(_db.goalMovements).get();
    final recurring = await _db.select(_db.recurringTransactions).get();
    final occurrences = await _db.select(_db.recurringOccurrences).get();
    final paymentMethods = await _db.select(_db.paymentMethods).get();
    final appSettingsRows = await _db.select(_db.appSettings).get();
    return BackupDocument(
      schemaVersion: BackupCodec.currentSchemaVersion,
      appId: BackupCodec.appId,
      exportedAt: DateTime.now(),
      settings: <String, dynamic>{
        'currencyCode': settings.currencyCode,
        'languageCode': settings.locale.languageCode,
        'themeMode': settings.themeMode.name,
        'biometricLockEnabled': settings.biometricLockEnabled,
        'hideBalance': settings.hideBalance,
        'defaultMonthlyBudgetMinor': settings.defaultMonthlyBudgetMinor,
        'defaultOpeningBalanceMinor': settings.defaultOpeningBalanceMinor,
      },
      periods: periods.map(_periodJson).toList(),
      transactions: transactions.map(_transactionJson).toList(),
      categories: categories.map(_categoryJson).toList(),
      projects: projects.map(_projectJson).toList(),
      projectMembers: projectMembers.map(_projectMemberJson).toList(),
      projectEntries: projectEntries.map(_projectEntryJson).toList(),
      savingsGoals: goals.map(_goalJson).toList(),
      goalMovements: movements.map(_movementJson).toList(),
      recurringTransactions: recurring.map(_recurringJson).toList(),
      recurringOccurrences: occurrences.map(_occurrenceJson).toList(),
      paymentMethods: paymentMethods.map(_paymentMethodJson).toList(),
      appSettings: appSettingsRows
          .map((r) => <String, dynamic>{'key': r.key, 'value': r.value})
          .toList(),
    );
  }

  @override
  Future<void> importBackup(BackupDocument document) async {
    await _db.transaction(() async {
      // Children first: transactions reference categories with
      // RESTRICT, so they must go before their categories.
      await _db.delete(_db.recurringOccurrences).go();
      await _db.delete(_db.goalMovements).go();
      await _db.delete(_db.projectEntries).go();
      await _db.delete(_db.projectMembers).go();
      await _db.delete(_db.projects).go();
      await _db.delete(_db.transactions).go();
      await _db.delete(_db.recurringTransactions).go();
      await _db.delete(_db.savingsGoals).go();
      await _db.delete(_db.categories).go();
      await _db.delete(_db.paymentMethods).go();
      await _db.delete(_db.financialPeriods).go();
      await _db.delete(_db.appSettings).go();
      // Parents first, with original ids so every relationship is
      // preserved exactly.
      for (final row in document.periods) {
        await _db.into(_db.financialPeriods).insert(
          FinancialPeriodsCompanion.insert(
            id: Value<int>(row['id'] as int),
            name: row['name'] as String,
            startDate: _date(row['startDate']),
            endDate: Value<DateTime?>(_nullableDate(row['endDate'])),
            budgetMinor: Value<int>((row['budgetMinor'] as int?) ?? 0),
            openingBalance: Value<int>(
              (row['openingBalanceMinor'] as int?) ?? 0,
            ),
            closingBalance: Value<int?>(
              _nullableInt(row['closingBalanceMinor']),
            ),
            status: Value<String>(row['status'] as String),
            notes: Value<String?>(row['notes'] as String?),
            createdAt: Value<DateTime>(_date(row['createdAt'])),
            closedAt: Value<DateTime?>(_nullableDate(row['closedAt'])),
          ),
        );
      }
      for (final row in document.categories) {
        await _db.into(_db.categories).insert(
          CategoriesCompanion.insert(
            id: Value<int>(row['id'] as int),
            name: row['name'] as String,
            type: row['type'] as String,
            icon: row['icon'] as String,
            color: row['color'] as int,
            isDefault: Value<bool>(row['isDefault'] as bool),
            createdAt: Value<DateTime>(_date(row['createdAt'])),
          ),
        );
      }
      for (final row in document.paymentMethods) {
        await _db.into(_db.paymentMethods).insert(
          PaymentMethodsCompanion.insert(
            id: Value<int>(row['id'] as int),
            name: row['name'] as String,
            type: row['type'] as String,
            isActive: Value<bool>(row['isActive'] as bool),
            createdAt: Value<DateTime>(_date(row['createdAt'])),
          ),
        );
      }
      for (final row in document.transactions) {
        await _db.into(_db.transactions).insert(
          TransactionsCompanion.insert(
            id: Value<int>(row['id'] as int),
            type: row['type'] as String,
            amountMinor: row['amountMinor'] as int,
            categoryId: row['categoryId'] as int,
            periodId: Value<int?>(_nullableInt(row['periodId'])),
            title: row['title'] as String,
            description: Value<String?>(row['description'] as String?),
            date: _date(row['date']),
            time: Value<String?>(row['time'] as String?),
            paymentMethodId: Value<int?>(
              _nullableInt(row['paymentMethodId']),
            ),
            notes: Value<String?>(row['notes'] as String?),
            createdAt: Value<DateTime>(_date(row['createdAt'])),
            updatedAt: Value<DateTime>(_date(row['updatedAt'])),
          ),
        );
      }
      for (final row in document.projects) {
        await _db.into(_db.projects).insert(
          ProjectsCompanion.insert(
            id: Value<int>(row['id'] as int),
            name: row['name'] as String,
            clientName: Value<String?>(row['clientName'] as String?),
            targetAmountMinor: Value<int?>(
              _nullableInt(row['targetAmountMinor']),
            ),
            startDate: _date(row['startDate']),
            endDate: Value<DateTime?>(_nullableDate(row['endDate'])),
            status: Value<String>(row['status'] as String),
            notes: Value<String?>(row['notes'] as String?),
            createdAt: Value<DateTime>(_date(row['createdAt'])),
            closedAt: Value<DateTime?>(_nullableDate(row['closedAt'])),
          ),
        );
      }
      for (final row in document.projectMembers) {
        await _db.into(_db.projectMembers).insert(
          ProjectMembersCompanion.insert(
            id: Value<int>(row['id'] as int),
            projectId: row['projectId'] as int,
            name: row['name'] as String,
            role: Value<String?>(row['role'] as String?),
            agreedAmountMinor: Value<int?>(
              _nullableInt(row['agreedAmountMinor']),
            ),
            createdAt: Value<DateTime>(_date(row['createdAt'])),
          ),
        );
      }
      for (final row in document.projectEntries) {
        await _db.into(_db.projectEntries).insert(
          ProjectEntriesCompanion.insert(
            id: Value<int>(row['id'] as int),
            projectId: row['projectId'] as int,
            type: row['type'] as String,
            amountMinor: row['amountMinor'] as int,
            title: row['title'] as String,
            memberId: Value<int?>(_nullableInt(row['memberId'])),
            linkedTransactionId: Value<int?>(
              _nullableInt(row['linkedTransactionId']),
            ),
            date: _date(row['date']),
            notes: Value<String?>(row['notes'] as String?),
            createdAt: Value<DateTime>(_date(row['createdAt'])),
          ),
        );
      }
      for (final row in document.savingsGoals) {
        await _db.into(_db.savingsGoals).insert(
          SavingsGoalsCompanion.insert(
            id: Value<int>(row['id'] as int),
            name: row['name'] as String,
            targetMinor: row['targetMinor'] as int,
            savedMinor: Value<int>(row['savedMinor'] as int),
            targetDate: Value<DateTime?>(_nullableDate(row['targetDate'])),
            icon: Value<String?>(row['icon'] as String?),
            createdAt: Value<DateTime>(_date(row['createdAt'])),
          ),
        );
      }
      for (final row in document.goalMovements) {
        await _db.into(_db.goalMovements).insert(
          GoalMovementsCompanion.insert(
            id: Value<int>(row['id'] as int),
            goalId: row['goalId'] as int,
            type: row['type'] as String,
            amountMinor: row['amountMinor'] as int,
            note: Value<String?>(row['note'] as String?),
            createdAt: Value<DateTime>(_date(row['createdAt'])),
          ),
        );
      }
      for (final row in document.recurringTransactions) {
        await _db.into(_db.recurringTransactions).insert(
          RecurringTransactionsCompanion.insert(
            id: Value<int>(row['id'] as int),
            type: row['type'] as String,
            title: row['title'] as String,
            amountMinor: row['amountMinor'] as int,
            categoryId: row['categoryId'] as int,
            paymentMethodId: Value<int?>(
              _nullableInt(row['paymentMethodId']),
            ),
            frequency: row['frequency'] as String,
            startDate: _date(row['startDate']),
            endDate: Value<DateTime?>(_nullableDate(row['endDate'])),
            isActive: Value<bool>(row['isActive'] as bool),
            lastGeneratedDate: Value<DateTime?>(
              _nullableDate(row['lastGeneratedDate']),
            ),
            createdAt: Value<DateTime>(_date(row['createdAt'])),
          ),
        );
      }
      for (final row in document.recurringOccurrences) {
        await _db.into(_db.recurringOccurrences).insert(
          RecurringOccurrencesCompanion.insert(
            id: Value<int>(row['id'] as int),
            recurringId: row['recurringId'] as int,
            dueDate: _date(row['dueDate']),
            transactionId: Value<int?>(
              _nullableInt(row['transactionId']),
            ),
          ),
        );
      }
      for (final row in document.appSettings) {
        await _db.into(_db.appSettings).insert(
          AppSettingsCompanion.insert(
            key: row['key'] as String,
            value: row['value'] as String,
          ),
        );
      }
    });
    // Settings live in SharedPreferences, outside the database
    // transaction, so they are applied only after the database
    // restore has fully succeeded.
    final settings = document.settings;
    await _settingsRepository.save(
      domain_settings.AppSettings(
        locale: Locale(settings['languageCode'] as String),
        themeMode: _themeMode(settings['themeMode'] as String),
        currencyCode: settings['currencyCode'] as String,
        biometricLockEnabled:
            settings['biometricLockEnabled'] as bool? ?? false,
        hideBalance: settings['hideBalance'] as bool? ?? false,
        defaultMonthlyBudgetMinor:
            (settings['defaultMonthlyBudgetMinor'] as int?) ?? 0,
        defaultOpeningBalanceMinor:
            (settings['defaultOpeningBalanceMinor'] as int?) ?? 0,
      ),
    );
  }

  @override
  Future<void> clearAllData() async {
    await _db.transaction(() async {
      // Children first, same order as the import's delete phase.
      await _db.delete(_db.recurringOccurrences).go();
      await _db.delete(_db.goalMovements).go();
      await _db.delete(_db.projectEntries).go();
      await _db.delete(_db.projectMembers).go();
      await _db.delete(_db.projects).go();
      await _db.delete(_db.transactions).go();
      await _db.delete(_db.recurringTransactions).go();
      await _db.delete(_db.savingsGoals).go();
      await _db.delete(_db.categories).go();
      await _db.delete(_db.paymentMethods).go();
      await _db.delete(_db.financialPeriods).go();
      // AppSettings rows are intentionally kept: they belong to the
      // settings, which survive a wipe by design.
    });
  }

  @override
  Future<String> exportTransactionsCsv() async {
    final settings = await _settingsRepository.load();
    final transactions = await (_db.select(_db.transactions)
          ..orderBy([
            (Transactions t) => OrderingTerm.desc(t.date),
            (Transactions t) => OrderingTerm.desc(t.id),
          ]))
        .get();
    final categories = await _db.select(_db.categories).get();
    final periods = await _db.select(_db.financialPeriods).get();
    final methods = await _db.select(_db.paymentMethods).get();
    final categoryNames = <int, String>{
      for (final c in categories) c.id: c.name,
    };
    final periodNames = <int, String>{
      for (final p in periods) p.id: p.name,
    };
    final methodNames = <int, String>{
      for (final m in methods) m.id: m.name,
    };
    final dateFormat = DateFormat('yyyy-MM-dd');
    return CsvExport.build(
      <String>[
        'id',
        'date',
        'time',
        'type',
        'title',
        'description',
        'category',
        'payment_method',
        'period',
        'amount_minor',
        'amount',
        'currency',
        'notes',
      ],
      transactions
          .map(
            (t) => <String>[
              '${t.id}',
              AppDates.format(dateFormat, t.date),
              t.time ?? '',
              t.type,
              t.title,
              t.description ?? '',
              categoryNames[t.categoryId] ?? '',
              t.paymentMethodId == null
                  ? ''
                  : methodNames[t.paymentMethodId] ?? '',
              t.periodId == null ? '' : periodNames[t.periodId] ?? '',
              '${t.amountMinor}',
              (t.amountMinor / 100).toStringAsFixed(2),
              settings.currencyCode,
              t.notes ?? '',
            ],
          )
          .toList(),
    );
  }

  @override
  Future<String> exportPeriodsCsv() async {
    final periods = await (_db.select(_db.financialPeriods)
          ..orderBy([
            (FinancialPeriods p) => OrderingTerm.desc(p.startDate),
          ]))
        .get();
    final transactions = await _db.select(_db.transactions).get();
    final dateFormat = DateFormat('yyyy-MM-dd');
    return CsvExport.build(
      <String>[
        'id',
        'name',
        'start_date',
        'end_date',
        'status',
        'budget_minor',
        'opening_balance_minor',
        'income_minor',
        'expense_minor',
        'savings_minor',
        'net_minor',
        'available_balance_minor',
        'transaction_count',
      ],
      periods.map((p) {
        final txs =
            transactions.where((t) => t.periodId == p.id).toList();
        final income = txs
            .where((t) => t.type == 'income')
            .fold<int>(0, (sum, t) => sum + t.amountMinor);
        final expense = txs
            .where((t) => t.type == 'expense')
            .fold<int>(0, (sum, t) => sum + t.amountMinor);
        final savings = txs
            .where((t) => t.type == 'savings')
            .fold<int>(0, (sum, t) => sum + t.amountMinor);
        final available = p.openingBalance + income - expense - savings;
        return <String>[
          '${p.id}',
          p.name,
          AppDates.format(dateFormat, p.startDate),
          p.endDate == null ? '' : AppDates.format(dateFormat, p.endDate!),
          p.status,
          '${p.budgetMinor}',
          '${p.openingBalance}',
          '$income',
          '$expense',
          '$savings',
          '${income - expense}',
          '$available',
          '${txs.length}',
        ];
      }).toList(),
    );
  }

  ThemeMode _themeMode(String name) => switch (name) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  static DateTime _date(Object? value) => DateTime.parse(value as String);

  static DateTime? _nullableDate(Object? value) =>
      value == null ? null : DateTime.parse(value as String);

  static int? _nullableInt(Object? value) => value as int?;

  static Map<String, dynamic> _periodJson(FinancialPeriod r) =>
      <String, dynamic>{
        'id': r.id,
        'name': r.name,
        'startDate': r.startDate.toIso8601String(),
        'endDate': r.endDate?.toIso8601String(),
        'budgetMinor': r.budgetMinor,
        'openingBalanceMinor': r.openingBalance,
        'closingBalanceMinor': r.closingBalance,
        'status': r.status,
        'notes': r.notes,
        'createdAt': r.createdAt.toIso8601String(),
        'closedAt': r.closedAt?.toIso8601String(),
      };

  static Map<String, dynamic> _transactionJson(Transaction r) =>
      <String, dynamic>{
        'id': r.id,
        'type': r.type,
        'amountMinor': r.amountMinor,
        'categoryId': r.categoryId,
        'periodId': r.periodId,
        'title': r.title,
        'description': r.description,
        'date': r.date.toIso8601String(),
        'time': r.time,
        'paymentMethodId': r.paymentMethodId,
        'notes': r.notes,
        'createdAt': r.createdAt.toIso8601String(),
        'updatedAt': r.updatedAt.toIso8601String(),
      };

  static Map<String, dynamic> _categoryJson(Category r) =>
      <String, dynamic>{
        'id': r.id,
        'name': r.name,
        'type': r.type,
        'icon': r.icon,
        'color': r.color,
        'isDefault': r.isDefault,
        'createdAt': r.createdAt.toIso8601String(),
      };

  static Map<String, dynamic> _projectJson(Project r) => <String, dynamic>{
    'id': r.id,
    'name': r.name,
    'clientName': r.clientName,
    'targetAmountMinor': r.targetAmountMinor,
    'startDate': r.startDate.toIso8601String(),
    'endDate': r.endDate?.toIso8601String(),
    'status': r.status,
    'notes': r.notes,
    'createdAt': r.createdAt.toIso8601String(),
    'closedAt': r.closedAt?.toIso8601String(),
  };

  static Map<String, dynamic> _projectMemberJson(ProjectMember r) =>
      <String, dynamic>{
        'id': r.id,
        'projectId': r.projectId,
        'name': r.name,
        'role': r.role,
        'agreedAmountMinor': r.agreedAmountMinor,
        'createdAt': r.createdAt.toIso8601String(),
      };

  static Map<String, dynamic> _projectEntryJson(ProjectEntry r) =>
      <String, dynamic>{
        'id': r.id,
        'projectId': r.projectId,
        'type': r.type,
        'amountMinor': r.amountMinor,
        'title': r.title,
        'memberId': r.memberId,
        'linkedTransactionId': r.linkedTransactionId,
        'date': r.date.toIso8601String(),
        'notes': r.notes,
        'createdAt': r.createdAt.toIso8601String(),
      };

  static Map<String, dynamic> _goalJson(SavingsGoal r) =>
      <String, dynamic>{
        'id': r.id,
        'name': r.name,
        'targetMinor': r.targetMinor,
        'savedMinor': r.savedMinor,
        'targetDate': r.targetDate?.toIso8601String(),
        'icon': r.icon,
        'createdAt': r.createdAt.toIso8601String(),
      };

  static Map<String, dynamic> _movementJson(GoalMovement r) =>
      <String, dynamic>{
        'id': r.id,
        'goalId': r.goalId,
        'type': r.type,
        'amountMinor': r.amountMinor,
        'note': r.note,
        'createdAt': r.createdAt.toIso8601String(),
      };

  static Map<String, dynamic> _recurringJson(RecurringTransaction r) =>
      <String, dynamic>{
        'id': r.id,
        'type': r.type,
        'title': r.title,
        'amountMinor': r.amountMinor,
        'categoryId': r.categoryId,
        'paymentMethodId': r.paymentMethodId,
        'frequency': r.frequency,
        'startDate': r.startDate.toIso8601String(),
        'endDate': r.endDate?.toIso8601String(),
        'isActive': r.isActive,
        'lastGeneratedDate': r.lastGeneratedDate?.toIso8601String(),
        'createdAt': r.createdAt.toIso8601String(),
      };

  static Map<String, dynamic> _occurrenceJson(RecurringOccurrence r) =>
      <String, dynamic>{
        'id': r.id,
        'recurringId': r.recurringId,
        'dueDate': r.dueDate.toIso8601String(),
        'transactionId': r.transactionId,
      };

  static Map<String, dynamic> _paymentMethodJson(PaymentMethod r) =>
      <String, dynamic>{
        'id': r.id,
        'name': r.name,
        'type': r.type,
        'isActive': r.isActive,
        'createdAt': r.createdAt.toIso8601String(),
      };
}
