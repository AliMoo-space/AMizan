import 'dart:convert';

import '../../core/constants/app_constants.dart';
import '../../core/errors/failures.dart';
import '../entities/backup.dart';

/// Encodes and decodes backup files. This is the only place that knows
/// the backup file format, and the only place that trusts file content.
///
/// Decoding never trusts the file: every section, row and reference is
/// checked, and any problem throws a [ValidationFailure] with a stable
/// code the UI maps to a localized message:
///
/// * `backup_invalid` — not JSON, not an object, or a field has the
///   wrong shape.
/// * `backup_unsupported_version` — the file's schema version is not
///   the one this app writes.
/// * `backup_broken_reference` — a row points at an id that does not
///   exist in the same file.
abstract final class BackupCodec {
  static const int currentSchemaVersion = AppConstants.backupSchemaVersion;
  static const String appId = AppConstants.backupAppId;

  static const List<String> _requiredSections = <String>[
    'periods',
    'transactions',
    'categories',
    'savingsGoals',
    'goalMovements',
    'recurringTransactions',
    'recurringOccurrences',
    'paymentMethods',
    'appSettings',
  ];

  static const List<String> _optionalSections = <String>[
    'projects',
    'projectMembers',
    'projectEntries',
  ];

  static String encode(BackupDocument document) =>
      jsonEncode(document.toJson());

  static BackupDocument decode(String content) {
    final Object? decoded;
    try {
      decoded = jsonDecode(content);
    } on FormatException {
      throw const ValidationFailure('backup_invalid');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const ValidationFailure('backup_invalid');
    }
    final version = decoded['schemaVersion'];
    if (version is! int) {
      throw const ValidationFailure('backup_invalid');
    }
    if (version != currentSchemaVersion) {
      throw const ValidationFailure('backup_unsupported_version');
    }
    if (decoded['app'] != appId) {
      throw const ValidationFailure('backup_invalid');
    }
    final exportedAt = _date(decoded['exportedAt']);
    final settings = _settings(decoded['settings']);
    final sections = <String, List<Map<String, dynamic>>>{};
    for (final name in _requiredSections) {
      sections[name] = _rows(decoded[name]);
    }
    for (final name in _optionalSections) {
      final raw = decoded[name];
      sections[name] = raw == null
          ? <Map<String, dynamic>>[]
          : _rows(raw);
    }
    _validateRows(sections);
    return BackupDocument(
      schemaVersion: version,
      appId: appId,
      exportedAt: exportedAt,
      settings: settings,
      periods: sections['periods']!,
      transactions: sections['transactions']!,
      categories: sections['categories']!,
      projects: sections['projects']!,
      projectMembers: sections['projectMembers']!,
      projectEntries: sections['projectEntries']!,
      savingsGoals: sections['savingsGoals']!,
      goalMovements: sections['goalMovements']!,
      recurringTransactions: sections['recurringTransactions']!,
      recurringOccurrences: sections['recurringOccurrences']!,
      paymentMethods: sections['paymentMethods']!,
      appSettings: sections['appSettings']!,
    );
  }

  static Map<String, dynamic> _settings(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const ValidationFailure('backup_invalid');
    }
    final currency = value['currencyCode'];
    final language = value['languageCode'];
    final theme = value['themeMode'];
    final lock = value['biometricLockEnabled'];
    final hideBalance = value['hideBalance'];
    final defaultMonthlyBudget = value['defaultMonthlyBudgetMinor'];
    final defaultOpeningBalance = value['defaultOpeningBalanceMinor'];
    if (currency is! String ||
        !AppConstants.supportedCurrencyCodes.contains(currency)) {
      throw const ValidationFailure('backup_invalid');
    }
    if (language is! String ||
        !AppConstants.supportedLanguageCodes.contains(language)) {
      throw const ValidationFailure('backup_invalid');
    }
    if (theme is! String ||
        !<String>['light', 'dark', 'system'].contains(theme)) {
      throw const ValidationFailure('backup_invalid');
    }
    if (lock != null && lock is! bool) {
      throw const ValidationFailure('backup_invalid');
    }
    if (hideBalance != null && hideBalance is! bool) {
      throw const ValidationFailure('backup_invalid');
    }
    if (defaultMonthlyBudget != null &&
        (defaultMonthlyBudget is! int || defaultMonthlyBudget < 0)) {
      throw const ValidationFailure('backup_invalid');
    }
    if (defaultOpeningBalance != null &&
        (defaultOpeningBalance is! int || defaultOpeningBalance < 0)) {
      throw const ValidationFailure('backup_invalid');
    }
    return <String, dynamic>{
      'currencyCode': currency,
      'languageCode': language,
      'themeMode': theme,
      'biometricLockEnabled': lock ?? false,
      'hideBalance': hideBalance ?? false,
      'defaultMonthlyBudgetMinor': defaultMonthlyBudget ?? 0,
      'defaultOpeningBalanceMinor': defaultOpeningBalance ?? 0,
    };
  }

  static List<Map<String, dynamic>> _rows(Object? value) {
    if (value is! List) {
      throw const ValidationFailure('backup_invalid');
    }
    return value.map<Map<String, dynamic>>((Object? row) {
      if (row is! Map<String, dynamic>) {
        throw const ValidationFailure('backup_invalid');
      }
      return row;
    }).toList();
  }

  static void _validateRows(Map<String, List<Map<String, dynamic>>> s) {
    final periodIds = _ids(s['periods']!, (r) => _period(r));
    final categoryIds = _ids(s['categories']!, (r) => _category(r));
    final paymentIds = _ids(s['paymentMethods']!, (r) => _paymentMethod(r));
    final goalIds = _ids(s['savingsGoals']!, (r) => _savingsGoal(r));
    final transactionIds = _ids(s['transactions']!, (r) => _transaction(r));
    final recurringIds = _ids(
      s['recurringTransactions']!,
      (r) => _recurring(r),
    );
    final projectIds = _ids(s['projects']!, (r) => _project(r));
    final projectMemberIds = _ids(
      s['projectMembers']!,
      (r) => _projectMember(r),
    );
    for (final row in s['projectEntries']!) {
      _projectEntry(row);
    }
    for (final row in s['goalMovements']!) {
      _goalMovement(row);
    }
    for (final row in s['recurringOccurrences']!) {
      _occurrence(row);
    }
    for (final row in s['appSettings']!) {
      _appSetting(row);
    }
    // Referential integrity: every id a row points at must exist in
    // the same file. A file that fails this is rejected whole — the
    // restore never runs on half-valid data.
    for (final row in s['transactions']!) {
      _requireRef(categoryIds, row['categoryId'], 'categoryId');
      _optionalRef(periodIds, row['periodId'], 'periodId');
      _optionalRef(paymentIds, row['paymentMethodId'], 'paymentMethodId');
    }
    for (final row in s['projectMembers']!) {
      _requireRef(projectIds, row['projectId'], 'projectId');
    }
    for (final row in s['projectEntries']!) {
      _requireRef(projectIds, row['projectId'], 'projectId');
      _optionalRef(projectMemberIds, row['memberId'], 'memberId');
      _optionalRef(
        transactionIds,
        row['linkedTransactionId'],
        'linkedTransactionId',
      );
    }
    for (final row in s['goalMovements']!) {
      _requireRef(goalIds, row['goalId'], 'goalId');
    }
    for (final row in s['recurringTransactions']!) {
      _requireRef(categoryIds, row['categoryId'], 'categoryId');
      _optionalRef(
        paymentIds,
        row['paymentMethodId'],
        'paymentMethodId',
      );
    }
    for (final row in s['recurringOccurrences']!) {
      _requireRef(recurringIds, row['recurringId'], 'recurringId');
      _optionalRef(
        transactionIds,
        row['transactionId'],
        'transactionId',
      );
    }
    final activeCount = s['periods']!
        .where((row) => row['status'] == 'active')
        .length;
    if (activeCount > 1) {
      throw const ValidationFailure('backup_invalid');
    }
  }

  static Set<int> _ids(
    List<Map<String, dynamic>> rows,
    int Function(Map<String, dynamic>) check,
  ) {
    final ids = <int>{};
    for (final row in rows) {
      final id = check(row);
      if (!ids.add(id)) {
        throw const ValidationFailure('backup_invalid');
      }
    }
    return ids;
  }

  static void _requireRef(Set<int> ids, Object? value, String field) {
    if (value is! int || !ids.contains(value)) {
      throw const ValidationFailure('backup_broken_reference');
    }
    // `field` is only for debuggability; the failure code is stable.
    assert(field.isNotEmpty);
  }

  static void _optionalRef(Set<int> ids, Object? value, String field) {
    if (value == null) return;
    _requireRef(ids, value, field);
  }

  static int _period(Map<String, dynamic> r) {
    _reqString(r, 'name');
    _date(r['startDate']);
    _optionalDate(r['endDate']);
    _optionalIntMin(r, 'budgetMinor', 0);
    _optionalIntMin(r, 'openingBalanceMinor', 0);
    _optionalInt(r, 'closingBalanceMinor');
    if (r['status'] is! String ||
        !<String>['active', 'closed'].contains(r['status'])) {
      throw const ValidationFailure('backup_invalid');
    }
    _optionalString(r, 'notes');
    _date(r['createdAt']);
    _optionalDate(r['closedAt']);
    return _id(r);
  }

  static int _transaction(Map<String, dynamic> r) {
    if (r['type'] is! String ||
        !<String>['income', 'expense', 'savings'].contains(r['type'])) {
      throw const ValidationFailure('backup_invalid');
    }
    _intMin(r, 'amountMinor', 1);
    _reqString(r, 'title');
    _optionalString(r, 'description');
    _date(r['date']);
    _optionalString(r, 'time');
    _optionalString(r, 'notes');
    _date(r['createdAt']);
    _date(r['updatedAt']);
    return _id(r);
  }

  static int _category(Map<String, dynamic> r) {
    _reqString(r, 'name');
    if (r['type'] is! String ||
        !<String>['income', 'expense', 'savings'].contains(r['type'])) {
      throw const ValidationFailure('backup_invalid');
    }
    _reqString(r, 'icon');
    _int(r, 'color');
    _bool(r, 'isDefault');
    _date(r['createdAt']);
    return _id(r);
  }

  static int _project(Map<String, dynamic> r) {
    _reqString(r, 'name');
    _optionalString(r, 'clientName');
    _optionalIntMin(r, 'targetAmountMinor', 1);
    _date(r['startDate']);
    _optionalDate(r['endDate']);
    if (r['status'] is! String ||
        !<String>['active', 'closed'].contains(r['status'])) {
      throw const ValidationFailure('backup_invalid');
    }
    _optionalString(r, 'notes');
    _date(r['createdAt']);
    _optionalDate(r['closedAt']);
    return _id(r);
  }

  static int _projectMember(Map<String, dynamic> r) {
    _reqString(r, 'name');
    _optionalString(r, 'role');
    _optionalIntMin(r, 'agreedAmountMinor', 1);
    _date(r['createdAt']);
    return _id(r);
  }

  static void _projectEntry(Map<String, dynamic> r) {
    if (r['type'] is! String ||
        !<String>[
          'income',
          'expense',
          'member_payout',
          'transfer_to_monthly',
          'transfer_to_savings',
        ].contains(r['type'])) {
      throw const ValidationFailure('backup_invalid');
    }
    _intMin(r, 'amountMinor', 1);
    _reqString(r, 'title');
    _date(r['date']);
    _optionalString(r, 'notes');
    _date(r['createdAt']);
    _id(r);
  }

  static int _savingsGoal(Map<String, dynamic> r) {
    _reqString(r, 'name');
    _intMin(r, 'targetMinor', 1);
    _intMin(r, 'savedMinor', 0);
    _optionalDate(r['targetDate']);
    _optionalString(r, 'icon');
    _date(r['createdAt']);
    return _id(r);
  }

  static void _goalMovement(Map<String, dynamic> r) {
    if (r['type'] is! String ||
        !<String>['deposit', 'withdraw'].contains(r['type'])) {
      throw const ValidationFailure('backup_invalid');
    }
    _intMin(r, 'amountMinor', 1);
    _optionalString(r, 'note');
    _date(r['createdAt']);
    _id(r);
  }

  static int _recurring(Map<String, dynamic> r) {
    if (r['type'] is! String ||
        !<String>['income', 'expense'].contains(r['type'])) {
      throw const ValidationFailure('backup_invalid');
    }
    _reqString(r, 'title');
    _intMin(r, 'amountMinor', 1);
    if (r['frequency'] is! String ||
        !<String>['daily', 'weekly', 'monthly', 'yearly']
            .contains(r['frequency'])) {
      throw const ValidationFailure('backup_invalid');
    }
    _date(r['startDate']);
    _optionalDate(r['endDate']);
    _bool(r, 'isActive');
    _optionalDate(r['lastGeneratedDate']);
    _date(r['createdAt']);
    return _id(r);
  }

  static void _occurrence(Map<String, dynamic> r) {
    _date(r['dueDate']);
    _id(r);
  }

  static int _paymentMethod(Map<String, dynamic> r) {
    _reqString(r, 'name');
    if (r['type'] is! String ||
        !<String>['cash', 'bank', 'credit', 'debit', 'wallet', 'other']
            .contains(r['type'])) {
      throw const ValidationFailure('backup_invalid');
    }
    _bool(r, 'isActive');
    _date(r['createdAt']);
    return _id(r);
  }

  static void _appSetting(Map<String, dynamic> r) {
    _reqString(r, 'key');
    if (r['value'] is! String) {
      throw const ValidationFailure('backup_invalid');
    }
  }

  static int _id(Map<String, dynamic> r) {
    final id = r['id'];
    if (id is! int || id <= 0) {
      throw const ValidationFailure('backup_invalid');
    }
    return id;
  }

  static void _reqString(Map<String, dynamic> r, String field) {
    final value = r[field];
    if (value is! String || value.trim().isEmpty) {
      throw const ValidationFailure('backup_invalid');
    }
  }

  static void _optionalString(Map<String, dynamic> r, String field) {
    final value = r[field];
    if (value != null && value is! String) {
      throw const ValidationFailure('backup_invalid');
    }
  }

  static void _int(Map<String, dynamic> r, String field) {
    if (r[field] is! int) {
      throw const ValidationFailure('backup_invalid');
    }
  }

  static void _intMin(Map<String, dynamic> r, String field, int min) {
    final value = r[field];
    if (value is! int || value < min) {
      throw const ValidationFailure('backup_invalid');
    }
  }

  static void _optionalInt(Map<String, dynamic> r, String field) {
    final value = r[field];
    if (value == null) return;
    if (value is! int) {
      throw const ValidationFailure('backup_invalid');
    }
  }

  static void _optionalIntMin(Map<String, dynamic> r, String field, int min) {
    final value = r[field];
    if (value == null) return;
    if (value is! int || value < min) {
      throw const ValidationFailure('backup_invalid');
    }
  }

  static void _bool(Map<String, dynamic> r, String field) {
    if (r[field] is! bool) {
      throw const ValidationFailure('backup_invalid');
    }
  }

  static DateTime _date(Object? value) {
    if (value is! String) {
      throw const ValidationFailure('backup_invalid');
    }
    try {
      return DateTime.parse(value);
    } on FormatException {
      throw const ValidationFailure('backup_invalid');
    }
  }

  static void _optionalDate(Object? value) {
    if (value == null) return;
    _date(value);
  }
}
