import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:amizan/domain/entities/financial_period.dart';
import 'package:amizan/domain/entities/period_summary.dart';
import 'package:amizan/domain/entities/transaction.dart';
import 'package:amizan/domain/services/finance_statistics.dart';

Transaction _tx({
  int id = 1,
  TransactionType type = TransactionType.expense,
  int amountMinor = 10000,
  int categoryId = 1,
  int periodId = 1,
  DateTime? date,
}) => Transaction(
  id: id,
  type: type,
  amountMinor: amountMinor,
  categoryId: categoryId,
  periodId: periodId,
  title: 'Item',
  description: null,
  date: date ?? DateTime(2026, 1, 10),
  time: null,
  paymentMethodId: null,
  notes: null,
  createdAt: DateTime(2026, 1, 10),
  updatedAt: DateTime(2026, 1, 10),
);

FinancialPeriod _period(int id, DateTime start, DateTime? end) =>
    FinancialPeriod(
      id: id,
      name: 'P$id',
      startDate: start,
      endDate: end,
      openingBalanceMinor: 0,
      closingBalanceMinor: null,
      status: PeriodStatus.active,
      notes: null,
      createdAt: DateTime(2026, 1, 1),
      closedAt: null,
    );

PeriodSummary _summary(
  FinancialPeriod period,
  int income,
  int expense,
  int count,
) => PeriodSummary(
  period: period,
  totalIncomeMinor: income,
  totalExpenseMinor: expense,
  transactionCount: count,
);

void main() {
  // Month labels use DateFormat with a locale, which needs the
  // locale's date symbols loaded (the app gets them from
  // flutter_localizations; a pure unit test does not).
  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  final transactions = <Transaction>[
    _tx(id: 1, amountMinor: 10000, date: DateTime(2026, 1, 5)),
    _tx(id: 2, amountMinor: 20000, date: DateTime(2026, 1, 5)),
    _tx(
      id: 3,
      type: TransactionType.income,
      amountMinor: 100000,
      date: DateTime(2026, 1, 6),
    ),
    _tx(id: 4, amountMinor: 5000, date: DateTime(2026, 1, 12)),
  ];

  group('bucketTransactions', () {
    test('daily buckets include empty days with zero totals', () {
      final buckets = FinanceStatistics.bucketTransactions(
        transactions: transactions,
        start: DateTime(2026, 1, 5),
        end: DateTime(2026, 1, 7),
        granularity: TimeGranularity.daily,
        locale: 'en',
      );
      expect(buckets.map((b) => b.label), <String>['5', '6', '7']);
      expect(buckets[0].expenseMinor, 30000);
      expect(buckets[0].incomeMinor, 0);
      expect(buckets[1].incomeMinor, 100000);
      expect(buckets[1].expenseMinor, 0);
      expect(buckets[2].expenseMinor, 0);
    });

    test('weekly buckets start at the range start', () {
      final buckets = FinanceStatistics.bucketTransactions(
        transactions: transactions,
        start: DateTime(2026, 1, 5),
        end: DateTime(2026, 1, 12),
        granularity: TimeGranularity.weekly,
        locale: 'en',
      );
      expect(buckets, hasLength(2));
      expect(buckets[0].label, '5/1');
      expect(buckets[0].expenseMinor, 30000);
      expect(buckets[0].incomeMinor, 100000);
      expect(buckets[1].expenseMinor, 5000);
    });

    test('monthly buckets split calendar months', () {
      final buckets = FinanceStatistics.bucketTransactions(
        transactions: <Transaction>[
          _tx(id: 1, amountMinor: 10000, date: DateTime(2026, 1, 31)),
          _tx(id: 2, amountMinor: 20000, date: DateTime(2026, 2, 1)),
        ],
        start: DateTime(2026, 1, 15),
        end: DateTime(2026, 2, 10),
        granularity: TimeGranularity.monthly,
        locale: 'en',
      );
      expect(buckets, hasLength(2));
      expect(buckets[0].label, 'Jan');
      expect(buckets[0].expenseMinor, 10000);
      expect(buckets[1].label, 'Feb');
      expect(buckets[1].expenseMinor, 20000);
    });

    test('yearly buckets split calendar years', () {
      final buckets = FinanceStatistics.bucketTransactions(
        transactions: <Transaction>[
          _tx(id: 1, amountMinor: 10000, date: DateTime(2025, 12, 31)),
          _tx(id: 2, amountMinor: 20000, date: DateTime(2026, 1, 1)),
        ],
        start: DateTime(2025, 12, 1),
        end: DateTime(2026, 1, 31),
        granularity: TimeGranularity.yearly,
        locale: 'en',
      );
      expect(buckets.map((b) => b.label), <String>['2025', '2026']);
      expect(buckets[0].expenseMinor, 10000);
      expect(buckets[1].expenseMinor, 20000);
    });

    test('empty range returns no buckets', () {
      expect(
        FinanceStatistics.bucketTransactions(
          transactions: transactions,
          start: DateTime(2026, 1, 10),
          end: DateTime(2026, 1, 5),
          granularity: TimeGranularity.daily,
          locale: 'en',
        ),
        isEmpty,
      );
    });

    test('transactions outside the range are ignored', () {
      final buckets = FinanceStatistics.bucketTransactions(
        transactions: <Transaction>[
          _tx(id: 1, amountMinor: 99999, date: DateTime(2026, 2, 1)),
        ],
        start: DateTime(2026, 1, 5),
        end: DateTime(2026, 1, 7),
        granularity: TimeGranularity.daily,
        locale: 'en',
      );
      expect(buckets.every((b) => b.expenseMinor == 0), isTrue);
    });

    test('savings transactions are excluded from income/expense buckets and daily average', () {
      final txs = <Transaction>[
        _tx(id: 1, type: TransactionType.expense, amountMinor: 40000, date: DateTime(2026, 1, 5)),
        _tx(id: 2, type: TransactionType.savings, amountMinor: 200000, date: DateTime(2026, 1, 5)),
      ];
      final buckets = FinanceStatistics.bucketTransactions(
        transactions: txs,
        start: DateTime(2026, 1, 5),
        end: DateTime(2026, 1, 6),
        granularity: TimeGranularity.daily,
        locale: 'en',
      );
      expect(buckets[0].expenseMinor, 40000);
      expect(buckets[0].incomeMinor, 0);
      expect(
        FinanceStatistics.averageDailyExpense(
          transactions: txs,
          start: DateTime(2026, 1, 5),
          end: DateTime(2026, 1, 6),
        ),
        20000,
      );
    });
  });

  group('averageDailyExpense', () {
    test('total expenses divided by inclusive days', () {
      expect(
        FinanceStatistics.averageDailyExpense(
          transactions: transactions,
          start: DateTime(2026, 1, 5),
          end: DateTime(2026, 1, 12),
        ),
        35000 / 8,
      );
    });

    test('zero when there are no expenses', () {
      expect(
        FinanceStatistics.averageDailyExpense(
          transactions: <Transaction>[
            _tx(type: TransactionType.income, amountMinor: 100000),
          ],
          start: DateTime(2026, 1, 5),
          end: DateTime(2026, 1, 12),
        ),
        0,
      );
    });
  });

  group('compareWithPrevious', () {
    final current = _summary(
      _period(2, DateTime(2026, 2, 12), null),
      120000,
      60000,
      4,
    );
    final previous = _summary(
      _period(1, DateTime(2026, 1, 5), DateTime(2026, 2, 11)),
      100000,
      40000,
      3,
    );

    test('deltas and change ratios', () {
      final comparison = FinanceStatistics.compareWithPrevious(
        current: current,
        summaries: <PeriodSummary>[current, previous],
      )!;
      expect(comparison.incomeDeltaMinor, 20000);
      expect(comparison.expenseDeltaMinor, 20000);
      expect(comparison.netDeltaMinor, 0);
      expect(comparison.incomeChangeRatio, closeTo(0.2, 0.0001));
      expect(comparison.expenseChangeRatio, closeTo(0.5, 0.0001));
    });

    test('null when there is no previous period', () {
      expect(
        FinanceStatistics.compareWithPrevious(
          current: current,
          summaries: <PeriodSummary>[current],
        ),
        isNull,
      );
    });

    test('change ratio is null when the previous value was zero', () {
      final zeroPrevious = _summary(
        _period(1, DateTime(2026, 1, 5), DateTime(2026, 2, 11)),
        0,
        0,
        0,
      );
      final comparison = FinanceStatistics.compareWithPrevious(
        current: current,
        summaries: <PeriodSummary>[current, zeroPrevious],
      )!;
      expect(comparison.incomeChangeRatio, isNull);
      expect(comparison.expenseChangeRatio, isNull);
      expect(comparison.incomeDeltaMinor, 120000);
    });
  });
}
