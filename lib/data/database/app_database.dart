import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../core/constants/app_constants.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// The app's local database (Drift + SQLite, schema v3).
///
/// All money is stored in minor units and all dates as [DateTime].
/// Migrations must preserve user data; never drop tables on upgrade.
@DriftDatabase(
  tables: <Type>[
    FinancialPeriods,
    Transactions,
    Categories,
    Projects,
    ProjectMembers,
    ProjectEntries,
    SavingsGoals,
    GoalMovements,
    RecurringTransactions,
    RecurringOccurrences,
    PaymentMethods,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Test constructor with an explicit executor (e.g. in-memory).
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => AppConstants.databaseSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      // Indexes (Drift tables have no `indexes` override in this version,
      // so they are created explicitly here and must be kept in sync with
      // the table definitions).
      await customStatement(
        'CREATE UNIQUE INDEX one_active_period_idx '
        "ON financial_periods (status) WHERE status = 'active'",
      );
      await customStatement(
        'CREATE INDEX transactions_date_idx ON transactions (date)',
      );
      await customStatement(
        'CREATE INDEX transactions_period_idx ON transactions (period_id)',
      );
      await customStatement(
        'CREATE INDEX transactions_category_idx '
        'ON transactions (category_id)',
      );
      await customStatement(
        'CREATE UNIQUE INDEX categories_name_type_unique '
        'ON categories (name, type)',
      );
      await customStatement(
        'CREATE UNIQUE INDEX recurring_occurrence_unique '
        'ON recurring_occurrences (recurring_id, due_date)',
      );
      await customStatement(
        'CREATE UNIQUE INDEX payment_methods_name_unique '
        'ON payment_methods (name)',
      );
      await customStatement(
        'CREATE INDEX project_members_project_idx '
        'ON project_members (project_id)',
      );
      await customStatement(
        'CREATE INDEX project_entries_project_idx '
        'ON project_entries (project_id)',
      );
      await customStatement(
        'CREATE INDEX project_entries_member_idx '
        'ON project_entries (member_id)',
      );
      await customStatement(
        'CREATE INDEX project_entries_date_idx '
        'ON project_entries (date)',
      );
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await m.addColumn(financialPeriods, financialPeriods.budgetMinor);
      }
      if (from < 3) {
        await m.createTable(projects);
        await m.createTable(projectMembers);
        await m.createTable(projectEntries);
        await customStatement(
          'CREATE INDEX IF NOT EXISTS project_members_project_idx '
          'ON project_members (project_id)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS project_entries_project_idx '
          'ON project_entries (project_id)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS project_entries_member_idx '
          'ON project_entries (member_id)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS project_entries_date_idx '
          'ON project_entries (date)',
        );
      }
    },
    beforeOpen: (OpeningDetails details) async {
      // Foreign keys are off by default in SQLite; enforce them.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  static QueryExecutor _openConnection() =>
      driftDatabase(name: AppConstants.databaseName);
}
