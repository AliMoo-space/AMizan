import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/domain/entities/category.dart';
import 'package:personal_expense_tracker/domain/entities/transaction.dart';
import 'package:personal_expense_tracker/domain/entities/transaction_filter.dart';
import 'package:personal_expense_tracker/domain/services/transaction_stats.dart';

Transaction _tx({
  int id = 1,
  TransactionType type = TransactionType.expense,
  int amountMinor = 10000,
  int categoryId = 1,
  int periodId = 1,
  String title = 'Item',
  String? description,
  DateTime? date,
  int? paymentMethodId,
}) => Transaction(
  id: id,
  type: type,
  amountMinor: amountMinor,
  categoryId: categoryId,
  periodId: periodId,
  title: title,
  description: description,
  date: date ?? DateTime(2026, 1, 10),
  time: null,
  paymentMethodId: paymentMethodId,
  notes: null,
  createdAt: DateTime(2026, 1, 10),
  updatedAt: DateTime(2026, 1, 10),
);

Category _cat(int id, String name) => Category(
  id: id,
  name: name,
  type: CategoryType.expense,
  icon: 'circle',
  color: 0xFF000000,
  isDefault: false,
  createdAt: DateTime(2026, 1, 1),
);

void main() {
  group('applyFilter', () {
    final all = <Transaction>[
      _tx(id: 1, title: 'Lunch', amountMinor: 10000, date: DateTime(2026, 1, 10)),
      _tx(id: 2, title: 'Salary', type: TransactionType.income, amountMinor: 1000000, categoryId: 2, date: DateTime(2026, 1, 5)),
      _tx(id: 3, title: 'Bus ticket', amountMinor: 5000, date: DateTime(2026, 1, 20), paymentMethodId: 3),
      _tx(id: 4, title: 'Dinner', amountMinor: 20000, date: DateTime(2026, 1, 10), periodId: 2),
    ];

    test('no filter returns all, newest first', () {
      final result = TransactionStats.applyFilter(
        all,
        const TransactionFilter(),
      );
      // Same-day ties break by id, newest first.
      expect(result.map((t) => t.id), <int>[3, 4, 1, 2]);
    });

    test('filters by type', () {
      final result = TransactionStats.applyFilter(
        all,
        const TransactionFilter(type: TransactionType.income),
      );
      expect(result.map((t) => t.id), <int>[2]);
    });

    test('filters by period', () {
      final result = TransactionStats.applyFilter(
        all,
        const TransactionFilter(periodId: 2),
      );
      expect(result.map((t) => t.id), <int>[4]);
    });

    test('filters by category and payment method', () {
      final byCategory = TransactionStats.applyFilter(
        all,
        const TransactionFilter(categoryId: 2),
      );
      expect(byCategory.map((t) => t.id), <int>[2]);
      final byMethod = TransactionStats.applyFilter(
        all,
        const TransactionFilter(paymentMethodId: 3),
      );
      expect(byMethod.map((t) => t.id), <int>[3]);
    });

    test('filters by date range, inclusive', () {
      final result = TransactionStats.applyFilter(
        all,
        TransactionFilter(
          from: DateTime(2026, 1, 10),
          to: DateTime(2026, 1, 10),
        ),
      );
      expect(result.map((t) => t.id), <int>[4, 1]);
    });

    test('searches title and description, case-insensitive', () {
      final withDesc = <Transaction>[
        ...all,
        _tx(id: 5, title: 'Other', description: 'LUNCH with friends'),
      ];
      final result = TransactionStats.applyFilter(
        withDesc,
        const TransactionFilter(query: 'lunch'),
      );
      expect(result.map((t) => t.id), <int>[5, 1]);
    });

    test('sorts by amount', () {
      final desc = TransactionStats.applyFilter(
        all,
        const TransactionFilter(sort: TransactionSort.amountDesc),
      );
      expect(desc.map((t) => t.id), <int>[2, 4, 1, 3]);
      final asc = TransactionStats.applyFilter(
        all,
        const TransactionFilter(sort: TransactionSort.amountAsc),
      );
      expect(asc.map((t) => t.id), <int>[3, 1, 4, 2]);
    });

    test('sorts by date ascending', () {
      final result = TransactionStats.applyFilter(
        all,
        const TransactionFilter(sort: TransactionSort.dateAsc),
      );
      expect(result.map((t) => t.id), <int>[2, 1, 4, 3]);
    });
  });

  group('groupByDay', () {
    test('groups by calendar day, newest day first', () {
      final all = <Transaction>[
        _tx(id: 1, date: DateTime(2026, 1, 10)),
        _tx(id: 2, date: DateTime(2026, 1, 5)),
        _tx(id: 3, date: DateTime(2026, 1, 10)),
      ];
      final groups = TransactionStats.groupByDay(all);
      expect(groups, hasLength(2));
      expect(groups.first.day, DateTime(2026, 1, 10));
      expect(groups.first.transactions, hasLength(2));
      expect(groups.first.netMinor, -20000);
      expect(groups.last.day, DateTime(2026, 1, 5));
    });
  });

  group('expenseByCategory', () {
    test('sums per category with shares, highest first', () {
      final categories = <Category>[_cat(1, 'Food'), _cat(2, 'Transport')];
      final all = <Transaction>[
        _tx(id: 1, categoryId: 1, amountMinor: 30000),
        _tx(id: 2, categoryId: 1, amountMinor: 10000),
        _tx(id: 3, categoryId: 2, amountMinor: 20000),
        _tx(id: 4, type: TransactionType.income, amountMinor: 999999),
      ];
      final result = TransactionStats.expenseByCategory(all, categories);
      expect(result, hasLength(2));
      expect(result.first.category.name, 'Food');
      expect(result.first.totalMinor, 40000);
      expect(result.first.share, closeTo(40000 / 60000, 0.001));
      expect(result.last.totalMinor, 20000);
    });

    test('returns empty when there are no expenses', () {
      final result = TransactionStats.expenseByCategory(
        <Transaction>[_tx(type: TransactionType.income)],
        <Category>[_cat(1, 'Food')],
      );
      expect(result, isEmpty);
    });
  });

  group('dailyExpenseBars', () {
    test('one bar per day including zero days', () {
      final all = <Transaction>[
        _tx(id: 1, date: DateTime(2026, 1, 5), amountMinor: 10000),
        _tx(id: 2, date: DateTime(2026, 1, 7), amountMinor: 5000),
        _tx(id: 3, type: TransactionType.income, date: DateTime(2026, 1, 6)),
      ];
      final bars = TransactionStats.dailyExpenseBars(
        transactions: all,
        start: DateTime(2026, 1, 5),
        end: DateTime(2026, 1, 7),
      );
      expect(bars.map((b) => b.totalMinor), <int>[10000, 0, 5000]);
      expect(bars.map((b) => b.label), <String>['5', '6', '7']);
    });

    test('buckets by week for long ranges', () {
      final all = <Transaction>[
        _tx(id: 1, date: DateTime(2026, 1, 1), amountMinor: 10000),
        _tx(id: 2, date: DateTime(2026, 2, 15), amountMinor: 7000),
      ];
      final bars = TransactionStats.dailyExpenseBars(
        transactions: all,
        start: DateTime(2026, 1, 1),
        end: DateTime(2026, 2, 15),
      );
      // 46 days -> 7 weekly buckets; first holds Jan 1, last holds Feb 15.
      expect(bars, hasLength(7));
      expect(bars.first.totalMinor, 10000);
      expect(bars.last.totalMinor, 7000);
      expect(bars[1].totalMinor, 0);
    });

    test('ignores expenses outside the range', () {
      final bars = TransactionStats.dailyExpenseBars(
        transactions: <Transaction>[
          _tx(date: DateTime(2026, 1, 1), amountMinor: 10000),
        ],
        start: DateTime(2026, 1, 5),
        end: DateTime(2026, 1, 6),
      );
      expect(bars.map((b) => b.totalMinor), <int>[0, 0]);
    });

    test('excludes savings transactions from expenses, bars, and day net', () {
      final categories = <Category>[_cat(1, 'Food')];
      final all = <Transaction>[
        _tx(id: 1, type: TransactionType.expense, amountMinor: 30000, date: DateTime(2026, 1, 5)),
        _tx(id: 2, type: TransactionType.savings, amountMinor: 200000, date: DateTime(2026, 1, 5)),
      ];
      final byCat = TransactionStats.expenseByCategory(all, categories);
      expect(byCat, hasLength(1));
      expect(byCat.first.totalMinor, 30000);

      final bars = TransactionStats.dailyExpenseBars(
        transactions: all,
        start: DateTime(2026, 1, 5),
        end: DateTime(2026, 1, 5),
      );
      expect(bars.single.totalMinor, 30000);

      final groups = TransactionStats.groupByDay(all);
      expect(groups.single.netMinor, -30000);

      final savingsOnly = TransactionStats.applyFilter(
        all,
        const TransactionFilter(type: TransactionType.savings),
      );
      expect(savingsOnly.map((t) => t.id), <int>[2]);
    });
  });

  group('expenseTotalForDay', () {
    test('sums only expenses on the target calendar day and respects excludeIds', () {
      final today = DateTime(2026, 5, 10, 14, 30);
      final all = <Transaction>[
        _tx(id: 1, type: TransactionType.expense, amountMinor: 12000, date: DateTime(2026, 5, 10)),
        _tx(id: 2, type: TransactionType.expense, amountMinor: 8000, date: DateTime(2026, 5, 10)),
        _tx(id: 3, type: TransactionType.income, amountMinor: 500000, date: DateTime(2026, 5, 10)),
        _tx(id: 4, type: TransactionType.savings, amountMinor: 100000, date: DateTime(2026, 5, 10)),
        _tx(id: 5, type: TransactionType.expense, amountMinor: 30000, date: DateTime(2026, 5, 9)),
      ];

      expect(TransactionStats.expenseTotalForDay(all, today), 20000);
      expect(
        TransactionStats.expenseTotalForDay(
          all,
          today,
          excludeIds: const <int>{2},
        ),
        12000,
      );
      expect(
        TransactionStats.expenseTotalForDay(all, DateTime(2026, 5, 11)),
        0,
      );
    });
  });
}
