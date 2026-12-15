import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/core/errors/failures.dart';
import 'package:personal_expense_tracker/domain/services/backup_codec.dart';

/// A minimal but complete valid backup document, as plain JSON maps.
Map<String, dynamic> sampleBackupJson() => <String, dynamic>{
  'app': 'personal_expense_tracker',
  'schemaVersion': 1,
  'exportedAt': '2026-12-09T10:00:00.000',
  'settings': <String, dynamic>{
    'currencyCode': 'EGP',
    'languageCode': 'ar',
    'themeMode': 'system',
    'biometricLockEnabled': false,
  },
  'periods': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 1,
      'name': 'Jan',
      'startDate': '2026-01-05T00:00:00.000',
      'endDate': '2026-02-11T00:00:00.000',
      'openingBalanceMinor': 1000000,
      'closingBalanceMinor': 1600000,
      'status': 'closed',
      'notes': null,
      'createdAt': '2026-01-05T00:00:00.000',
      'closedAt': '2026-02-11T00:00:00.000',
    },
    <String, dynamic>{
      'id': 2,
      'name': 'Feb',
      'startDate': '2026-02-12T00:00:00.000',
      'endDate': null,
      'openingBalanceMinor': 1600000,
      'closingBalanceMinor': null,
      'status': 'active',
      'notes': null,
      'createdAt': '2026-02-12T00:00:00.000',
      'closedAt': null,
    },
  ],
  'transactions': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 1,
      'type': 'income',
      'amountMinor': 1000000,
      'categoryId': 11,
      'periodId': 1,
      'title': 'Salary',
      'description': null,
      'date': '2026-01-06T00:00:00.000',
      'time': null,
      'paymentMethodId': 1,
      'notes': null,
      'createdAt': '2026-01-06T00:00:00.000',
      'updatedAt': '2026-01-06T00:00:00.000',
    },
    <String, dynamic>{
      'id': 2,
      'type': 'expense',
      'amountMinor': 400000,
      'categoryId': 1,
      'periodId': 1,
      'title': 'Groceries',
      'description': 'Weekly shop',
      'date': '2026-01-07T00:00:00.000',
      'time': '18:30',
      'paymentMethodId': null,
      'notes': null,
      'createdAt': '2026-01-07T00:00:00.000',
      'updatedAt': '2026-01-07T00:00:00.000',
    },
  ],
  'categories': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 1,
      'name': 'Food',
      'type': 'expense',
      'icon': 'food',
      'color': 123,
      'isDefault': true,
      'createdAt': '2026-01-05T00:00:00.000',
    },
    <String, dynamic>{
      'id': 11,
      'name': 'Salary',
      'type': 'income',
      'icon': 'work',
      'color': 456,
      'isDefault': true,
      'createdAt': '2026-01-05T00:00:00.000',
    },
  ],
  'projects': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 1,
      'name': 'Client App',
      'clientName': 'Acme',
      'targetAmountMinor': 2500000,
      'startDate': '2026-01-05T00:00:00.000',
      'endDate': null,
      'status': 'active',
      'notes': null,
      'createdAt': '2026-01-05T00:00:00.000',
      'closedAt': null,
    },
  ],
  'projectMembers': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 1,
      'projectId': 1,
      'name': 'Ahmed',
      'role': 'Designer',
      'agreedAmountMinor': 500000,
      'createdAt': '2026-01-05T00:00:00.000',
    },
  ],
  'projectEntries': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 1,
      'projectId': 1,
      'type': 'income',
      'amountMinor': 1000000,
      'title': 'Deposit',
      'memberId': null,
      'linkedTransactionId': null,
      'date': '2026-01-06T00:00:00.000',
      'notes': null,
      'createdAt': '2026-01-06T00:00:00.000',
    },
  ],
  'savingsGoals': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 1,
      'name': 'Phone',
      'targetMinor': 2000000,
      'savedMinor': 500000,
      'targetDate': null,
      'icon': null,
      'createdAt': '2026-01-05T00:00:00.000',
    },
  ],
  'goalMovements': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 1,
      'goalId': 1,
      'type': 'deposit',
      'amountMinor': 500000,
      'note': null,
      'createdAt': '2026-01-06T00:00:00.000',
    },
  ],
  'recurringTransactions': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 1,
      'type': 'expense',
      'title': 'Rent',
      'amountMinor': 300000,
      'categoryId': 1,
      'paymentMethodId': null,
      'frequency': 'monthly',
      'startDate': '2026-01-05T00:00:00.000',
      'endDate': null,
      'isActive': true,
      'lastGeneratedDate': '2026-01-05T00:00:00.000',
      'createdAt': '2026-01-05T00:00:00.000',
    },
  ],
  'recurringOccurrences': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 1,
      'recurringId': 1,
      'dueDate': '2026-01-05T00:00:00.000',
      'transactionId': null,
    },
  ],
  'paymentMethods': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 1,
      'name': 'Cash',
      'type': 'cash',
      'isActive': true,
      'createdAt': '2026-01-05T00:00:00.000',
    },
  ],
  'appSettings': <Map<String, dynamic>>[],
};

void main() {
  test('round trip preserves every section and value', () {
    final decoded = BackupCodec.decode(jsonEncode(sampleBackupJson()));
    expect(decoded.schemaVersion, 1);
    expect(decoded.periods.length, 2);
    expect(decoded.transactions.length, 2);
    expect(decoded.categories.length, 2);
    expect(decoded.projects.length, 1);
    expect(decoded.projectMembers.length, 1);
    expect(decoded.projectEntries.length, 1);
    expect(decoded.savingsGoals.length, 1);
    expect(decoded.goalMovements.length, 1);
    expect(decoded.recurringTransactions.length, 1);
    expect(decoded.recurringOccurrences.length, 1);
    expect(decoded.paymentMethods.length, 1);
    expect(decoded.settings['currencyCode'], 'EGP');
    expect(decoded.periods.first['openingBalanceMinor'], 1000000);
    expect(decoded.transactions[1]['title'], 'Groceries');
    // Re-encoding the decoded document is stable.
    final again = BackupCodec.decode(BackupCodec.encode(decoded));
    expect(again.transactions.length, 2);
    expect(again.periods.first['status'], 'closed');
  });

  test('not JSON is rejected', () {
    expect(
      () => BackupCodec.decode('this is not json'),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'backup_invalid',
        ),
      ),
    );
  });

  test('a newer schema version is rejected', () {
    final json = sampleBackupJson()..['schemaVersion'] = 2;
    expect(
      () => BackupCodec.decode(jsonEncode(json)),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'backup_unsupported_version',
        ),
      ),
    );
  });

  test('a missing section is rejected', () {
    final json = sampleBackupJson()..remove('categories');
    expect(
      () => BackupCodec.decode(jsonEncode(json)),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'backup_invalid',
        ),
      ),
    );
  });

  test('a transaction pointing at a missing category is rejected', () {
    final json = sampleBackupJson();
    (json['transactions'] as List)[0]['categoryId'] = 999;
    expect(
      () => BackupCodec.decode(jsonEncode(json)),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'backup_broken_reference',
        ),
      ),
    );
  });

  test('a zero amount is rejected', () {
    final json = sampleBackupJson();
    (json['transactions'] as List)[0]['amountMinor'] = 0;
    expect(
      () => BackupCodec.decode(jsonEncode(json)),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'backup_invalid',
        ),
      ),
    );
  });

  test('an unknown transaction type is rejected', () {
    final json = sampleBackupJson();
    (json['transactions'] as List)[0]['type'] = 'gift';
    expect(
      () => BackupCodec.decode(jsonEncode(json)),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'backup_invalid',
        ),
      ),
    );
  });

  test('two active periods are rejected', () {
    final json = sampleBackupJson();
    (json['periods'] as List)[0]['status'] = 'active';
    expect(
      () => BackupCodec.decode(jsonEncode(json)),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'backup_invalid',
        ),
      ),
    );
  });

  test('a bad date is rejected', () {
    final json = sampleBackupJson();
    (json['periods'] as List)[0]['startDate'] = 'not-a-date';
    expect(
      () => BackupCodec.decode(jsonEncode(json)),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'backup_invalid',
        ),
      ),
    );
  });

  test('duplicate ids are rejected', () {
    final json = sampleBackupJson();
    (json['categories'] as List).add(
      Map<String, dynamic>.from(
        (json['categories'] as List)[0] as Map<String, dynamic>,
      ),
    );
    expect(
      () => BackupCodec.decode(jsonEncode(json)),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'backup_invalid',
        ),
      ),
    );
  });

  test('accepts savings transactions/categories, period budgetMinor, defaultMonthlyBudgetMinor, and negative closingBalanceMinor', () {
    final json = sampleBackupJson();
    (json['settings'] as Map<String, dynamic>)['defaultMonthlyBudgetMinor'] =
        1000000;
    final periods = json['periods'] as List<Map<String, dynamic>>;
    periods[0]['budgetMinor'] = 1000000;
    periods[0]['closingBalanceMinor'] = -50000;
    (json['categories'] as List<Map<String, dynamic>>).add(<String, dynamic>{
      'id': 20,
      'name': 'Savings',
      'type': 'savings',
      'icon': 'savings',
      'color': 789,
      'isDefault': false,
      'createdAt': '2026-01-05T00:00:00.000',
    });
    (json['transactions'] as List<Map<String, dynamic>>).add(<String, dynamic>{
      'id': 3,
      'type': 'savings',
      'amountMinor': 200000,
      'categoryId': 20,
      'periodId': 1,
      'title': 'Monthly savings',
      'description': null,
      'date': '2026-01-25T00:00:00.000',
      'time': null,
      'paymentMethodId': null,
      'notes': null,
      'createdAt': '2026-01-25T00:00:00.000',
      'updatedAt': '2026-01-25T00:00:00.000',
    });

    final decoded = BackupCodec.decode(jsonEncode(json));
    expect(decoded.settings['defaultMonthlyBudgetMinor'], 1000000);
    expect(decoded.periods.first['budgetMinor'], 1000000);
    expect(decoded.periods.first['closingBalanceMinor'], -50000);
    expect(decoded.transactions.last['type'], 'savings');
    expect(decoded.categories.last['type'], 'savings');
  });

  test('rejects negative budgetMinor or defaultMonthlyBudgetMinor', () {
    final badPeriodBudget = sampleBackupJson();
    (badPeriodBudget['periods'] as List)[0]['budgetMinor'] = -1;
    expect(
      () => BackupCodec.decode(jsonEncode(badPeriodBudget)),
      throwsA(isA<ValidationFailure>()),
    );

    final badDefaultBudget = sampleBackupJson();
    (badDefaultBudget['settings']
            as Map<String, dynamic>)['defaultMonthlyBudgetMinor'] =
        -100;
    expect(
      () => BackupCodec.decode(jsonEncode(badDefaultBudget)),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('supports defaultOpeningBalanceMinor, hideBalance, and backward-compatible older backups', () {
    final modern = sampleBackupJson();
    (modern['settings'] as Map<String, dynamic>)['defaultOpeningBalanceMinor'] =
        750000;
    (modern['settings'] as Map<String, dynamic>)['hideBalance'] = true;
    final decodedModern = BackupCodec.decode(jsonEncode(modern));
    expect(decodedModern.settings['defaultOpeningBalanceMinor'], 750000);
    expect(decodedModern.settings['hideBalance'], isTrue);

    // Older backup without defaultOpeningBalanceMinor, hideBalance, or openingBalanceMinor
    final legacy = sampleBackupJson();
    (legacy['settings'] as Map<String, dynamic>)
      ..remove('defaultOpeningBalanceMinor')
      ..remove('defaultMonthlyBudgetMinor')
      ..remove('hideBalance');
    (legacy['periods'] as List<Map<String, dynamic>>)[0].remove(
      'openingBalanceMinor',
    );
    final decodedLegacy = BackupCodec.decode(jsonEncode(legacy));
    expect(decodedLegacy.settings['defaultOpeningBalanceMinor'], 0);
    expect(decodedLegacy.settings['defaultMonthlyBudgetMinor'], 0);
    expect(decodedLegacy.settings['hideBalance'], isFalse);

    // Reject negative defaultOpeningBalanceMinor and openingBalanceMinor
    final badDefaultOpening = sampleBackupJson();
    (badDefaultOpening['settings']
            as Map<String, dynamic>)['defaultOpeningBalanceMinor'] =
        -5;
    expect(
      () => BackupCodec.decode(jsonEncode(badDefaultOpening)),
      throwsA(isA<ValidationFailure>()),
    );

    final badPeriodOpening = sampleBackupJson();
    (badPeriodOpening['periods'] as List)[0]['openingBalanceMinor'] = -1;
    expect(
      () => BackupCodec.decode(jsonEncode(badPeriodOpening)),
      throwsA(isA<ValidationFailure>()),
    );
  });
}
