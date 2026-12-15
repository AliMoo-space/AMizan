import 'package:equatable/equatable.dart';

/// A complete, versioned snapshot of the user's data, as it appears in
/// a backup file.
///
/// The document is deliberately plain JSON data (`Map`s and `List`s of
/// primitives): it is the interchange format, not the database. Rows
/// keep their original ids so a restore preserves every relationship
/// exactly (a transaction keeps its period, category and payment
/// method). Money is always in minor units; dates are ISO 8601
/// strings. [BackupCodec] is the only place that validates the shape.
class BackupDocument extends Equatable {
  const BackupDocument({
    required this.schemaVersion,
    required this.appId,
    required this.exportedAt,
    required this.settings,
    required this.periods,
    required this.transactions,
    required this.categories,
    this.projects = const <Map<String, dynamic>>[],
    this.projectMembers = const <Map<String, dynamic>>[],
    this.projectEntries = const <Map<String, dynamic>>[],
    required this.savingsGoals,
    required this.goalMovements,
    required this.recurringTransactions,
    required this.recurringOccurrences,
    required this.paymentMethods,
    required this.appSettings,
  });

  final int schemaVersion;
  final String appId;
  final DateTime exportedAt;

  /// `{currencyCode, languageCode, themeMode, biometricLockEnabled}`.
  final Map<String, dynamic> settings;

  final List<Map<String, dynamic>> periods;
  final List<Map<String, dynamic>> transactions;
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> projects;
  final List<Map<String, dynamic>> projectMembers;
  final List<Map<String, dynamic>> projectEntries;
  final List<Map<String, dynamic>> savingsGoals;
  final List<Map<String, dynamic>> goalMovements;
  final List<Map<String, dynamic>> recurringTransactions;
  final List<Map<String, dynamic>> recurringOccurrences;
  final List<Map<String, dynamic>> paymentMethods;
  final List<Map<String, dynamic>> appSettings;

  int get transactionCount => transactions.length;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'app': appId,
    'schemaVersion': schemaVersion,
    'exportedAt': exportedAt.toIso8601String(),
    'settings': settings,
    'periods': periods,
    'transactions': transactions,
    'categories': categories,
    'projects': projects,
    'projectMembers': projectMembers,
    'projectEntries': projectEntries,
    'savingsGoals': savingsGoals,
    'goalMovements': goalMovements,
    'recurringTransactions': recurringTransactions,
    'recurringOccurrences': recurringOccurrences,
    'paymentMethods': paymentMethods,
    'appSettings': appSettings,
  };

  @override
  List<Object?> get props => <Object?>[
    schemaVersion,
    appId,
    exportedAt,
    settings,
    periods,
    transactions,
    categories,
    projects,
    projectMembers,
    projectEntries,
    savingsGoals,
    goalMovements,
    recurringTransactions,
    recurringOccurrences,
    paymentMethods,
    appSettings,
  ];
}
