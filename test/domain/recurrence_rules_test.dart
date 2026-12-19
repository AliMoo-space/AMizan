import 'package:flutter_test/flutter_test.dart';
import 'package:amizan/domain/entities/recurring_transaction.dart';
import 'package:amizan/domain/services/recurrence_rules.dart';

void main() {
  group('RecurrenceRules.nextDueDate', () {
    test('daily adds one day', () {
      expect(
        RecurrenceRules.nextDueDate(
          DateTime(2026, 1, 10),
          RecurrenceFrequency.daily,
          DateTime(2026, 1, 10),
        ),
        DateTime(2026, 1, 11),
      );
    });

    test('weekly adds seven days', () {
      expect(
        RecurrenceRules.nextDueDate(
          DateTime(2026, 1, 10),
          RecurrenceFrequency.weekly,
          DateTime(2026, 1, 10),
        ),
        DateTime(2026, 1, 17),
      );
    });

    test('monthly clamps Jan 31 to Feb 28 and back to Mar 31', () {
      final anchor = DateTime(2026, 1, 31);
      final feb = RecurrenceRules.nextDueDate(
        anchor,
        RecurrenceFrequency.monthly,
        anchor,
      );
      expect(feb, DateTime(2026, 2, 28));
      final mar = RecurrenceRules.nextDueDate(
        feb,
        RecurrenceFrequency.monthly,
        anchor,
      );
      expect(mar, DateTime(2026, 3, 31));
      final apr = RecurrenceRules.nextDueDate(
        mar,
        RecurrenceFrequency.monthly,
        anchor,
      );
      expect(apr, DateTime(2026, 4, 30));
    });

    test('yearly clamps Feb 29 to Feb 28', () {
      final anchor = DateTime(2024, 2, 29);
      expect(
        RecurrenceRules.nextDueDate(
          anchor,
          RecurrenceFrequency.yearly,
          anchor,
        ),
        DateTime(2025, 2, 28),
      );
    });
  });

  group('RecurrenceRules.dueDatesBetween', () {
    test('monthly dues include the start date and stop at to', () {
      final dues = RecurrenceRules.dueDatesBetween(
        startDate: DateTime(2026, 1, 10),
        frequency: RecurrenceFrequency.monthly,
        from: DateTime(2026, 1, 1),
        to: DateTime(2026, 3, 15),
      );
      expect(dues, <DateTime>[
        DateTime(2026, 1, 10),
        DateTime(2026, 2, 10),
        DateTime(2026, 3, 10),
      ]);
    });

    test('respects the end date (inclusive)', () {
      final dues = RecurrenceRules.dueDatesBetween(
        startDate: DateTime(2026, 1, 10),
        frequency: RecurrenceFrequency.monthly,
        from: DateTime(2026, 1, 1),
        to: DateTime(2026, 3, 15),
        endDate: DateTime(2026, 2, 10),
      );
      expect(dues, <DateTime>[
        DateTime(2026, 1, 10),
        DateTime(2026, 2, 10),
      ]);
    });

    test('empty when to is before the start date', () {
      final dues = RecurrenceRules.dueDatesBetween(
        startDate: DateTime(2026, 2, 1),
        frequency: RecurrenceFrequency.monthly,
        from: DateTime(2026, 1, 1),
        to: DateTime(2026, 1, 20),
      );
      expect(dues, isEmpty);
    });

    test('weekly dues from the from date', () {
      final dues = RecurrenceRules.dueDatesBetween(
        startDate: DateTime(2026, 1, 5),
        frequency: RecurrenceFrequency.weekly,
        from: DateTime(2026, 1, 12),
        to: DateTime(2026, 1, 31),
      );
      expect(dues, <DateTime>[
        DateTime(2026, 1, 12),
        DateTime(2026, 1, 19),
        DateTime(2026, 1, 26),
      ]);
    });
  });

  group('RecurrenceRules.nextDueAfter', () {
    test('returns the start date when nothing was generated yet', () {
      expect(
        RecurrenceRules.nextDueAfter(
          startDate: DateTime(2026, 2, 10),
          frequency: RecurrenceFrequency.monthly,
          from: DateTime(2026, 2, 9),
        ),
        DateTime(2026, 2, 10),
      );
    });

    test('returns the next due after the last generated date', () {
      expect(
        RecurrenceRules.nextDueAfter(
          startDate: DateTime(2026, 1, 10),
          frequency: RecurrenceFrequency.monthly,
          from: DateTime(2026, 2, 10),
        ),
        DateTime(2026, 3, 10),
      );
    });

    test('null when the rule ended', () {
      expect(
        RecurrenceRules.nextDueAfter(
          startDate: DateTime(2026, 1, 10),
          frequency: RecurrenceFrequency.monthly,
          from: DateTime(2026, 2, 10),
          endDate: DateTime(2026, 2, 10),
        ),
        isNull,
      );
    });
  });
}
