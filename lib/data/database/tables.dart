import 'package:drift/drift.dart';

/// Drift table definitions (schema v3).
///
/// Money is stored as integers in minor units (see core/utils/money.dart).
/// Dates are stored as [DateTime] (Drift persists them as epoch millis).
/// Foreign keys are enforced with `PRAGMA foreign_keys = ON` (see
/// [AppDatabase]).

class FinancialPeriods extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  IntColumn get budgetMinor => integer().withDefault(const Constant(0))();
  IntColumn get openingBalance =>
      integer().withDefault(const Constant(0))();
  IntColumn get closingBalance => integer().nullable()();
  // 'active' | 'closed'. Enforced to a single active row by the partial
  // unique index created in AppDatabase.onCreate; never two active periods
  // at once.
  TextColumn get status => text().withDefault(const Constant('active'))();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get closedAt => dateTime().nullable()();

}

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  // 'income' | 'expense' | 'savings'
  TextColumn get type => text()();
  IntColumn get amountMinor => integer()();
  IntColumn get categoryId =>
      integer().references(Categories, #id, onDelete: KeyAction.restrict)();
  // Snapshot of the period the transaction belonged to when created.
  // Nullable only until periods exist (Phase 2 makes it mandatory in logic).
  IntColumn get periodId => integer()
      .nullable()
      .references(FinancialPeriods, #id, onDelete: KeyAction.setNull)();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get description => text().nullable()();
  DateTimeColumn get date => dateTime()();
  // Optional time of day as 'HH:mm'.
  TextColumn get time => text().nullable()();
  IntColumn get paymentMethodId => integer()
      .nullable()
      .references(PaymentMethods, #id, onDelete: KeyAction.setNull)();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => <String>[
    'CHECK (amount_minor > 0)',
  ];

}

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  // 'income' | 'expense' | 'savings'
  TextColumn get type => text()();
  // Icon identifier (e.g. Material icon name) and ARGB color value.
  TextColumn get icon => text()();
  IntColumn get color => integer()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

}

class Projects extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get clientName => text().nullable()();
  IntColumn get targetAmountMinor => integer().nullable()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  // 'active' | 'closed' — multiple active projects are allowed simultaneously.
  TextColumn get status => text().withDefault(const Constant('active'))();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get closedAt => dateTime().nullable()();

  @override
  List<String> get customConstraints => <String>[
    'CHECK (target_amount_minor IS NULL OR target_amount_minor > 0)',
  ];
}

class ProjectMembers extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get projectId => integer().references(
    Projects,
    #id,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get role => text().nullable()();
  IntColumn get agreedAmountMinor => integer().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => <String>[
    'CHECK (agreed_amount_minor IS NULL OR agreed_amount_minor > 0)',
  ];
}

class ProjectEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get projectId => integer().references(
    Projects,
    #id,
    onDelete: KeyAction.cascade,
  )();
  // 'income' | 'expense' | 'member_payout' | 'transfer_to_monthly' |
  // 'transfer_to_savings'
  TextColumn get type => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  IntColumn get memberId => integer()
      .nullable()
      .references(ProjectMembers, #id, onDelete: KeyAction.setNull)();
  IntColumn get linkedTransactionId => integer()
      .nullable()
      .references(Transactions, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get date => dateTime()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => <String>[
    'CHECK (amount_minor > 0)',
  ];
}

class SavingsGoals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  IntColumn get targetMinor => integer()();
  IntColumn get savedMinor => integer().withDefault(const Constant(0))();
  DateTimeColumn get targetDate => dateTime().nullable()();
  TextColumn get icon => text().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => <String>[
    'CHECK (target_minor > 0)',
    'CHECK (saved_minor >= 0)',
  ];
}

class GoalMovements extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get goalId => integer().references(
        SavingsGoals,
        #id,
        onDelete: KeyAction.cascade,
      )();
  // 'deposit' | 'withdraw'
  TextColumn get type => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => <String>[
    'CHECK (amount_minor > 0)',
  ];
}

class RecurringTransactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  // 'income' | 'expense'
  TextColumn get type => text()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  IntColumn get amountMinor => integer()();
  IntColumn get categoryId =>
      integer().references(Categories, #id, onDelete: KeyAction.restrict)();
  IntColumn get paymentMethodId => integer()
      .nullable()
      .references(PaymentMethods, #id, onDelete: KeyAction.setNull)();
  // 'daily' | 'weekly' | 'monthly' | 'yearly'
  TextColumn get frequency => text()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get lastGeneratedDate => dateTime().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => <String>[
    'CHECK (amount_minor > 0)',
  ];
}

/// Generated occurrences of a recurring transaction. The unique index on
/// (recurring_id, due_date) is the mechanism that prevents the same
/// occurrence from ever being generated twice (e.g. on app restart).
class RecurringOccurrences extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get recurringId => integer().references(
        RecurringTransactions,
        #id,
        onDelete: KeyAction.cascade,
      )();
  DateTimeColumn get dueDate => dateTime()();
  IntColumn get transactionId => integer()
      .nullable()
      .references(Transactions, #id, onDelete: KeyAction.setNull)();

}

class PaymentMethods extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  // 'cash' | 'bank' | 'credit' | 'debit' | 'wallet' | 'other'
  TextColumn get type => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

}

class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}
