import 'package:flutter_test/flutter_test.dart';
import 'package:amizan/domain/entities/category.dart';
import 'package:amizan/domain/entities/financial_period.dart';
import 'package:amizan/domain/entities/period_summary.dart';
import 'package:amizan/domain/entities/recurring_transaction.dart';
import 'package:amizan/domain/entities/savings_goal.dart';
import 'package:amizan/domain/entities/transaction.dart';
import 'package:amizan/features/suggestions/domain/entities/financial_suggestion.dart';
import 'package:amizan/features/suggestions/domain/entities/suggestions_snapshot.dart';
import 'package:amizan/features/suggestions/domain/usecases/get_financial_suggestions.dart';

FinancialPeriod _period({
  required int id,
  required String name,
  required DateTime start,
  DateTime? end,
  int opening = 600000,
  PeriodStatus status = PeriodStatus.active,
}) => FinancialPeriod(
  id: id,
  name: name,
  startDate: start,
  endDate: end,
  openingBalanceMinor: opening,
  closingBalanceMinor: null,
  status: status,
  notes: null,
  createdAt: start,
  closedAt: null,
);

Category _cat(int id, String name) => Category(
  id: id,
  name: name,
  icon: 'restaurant',
  color: 0xFF2563EB,
  type: CategoryType.expense,
  isDefault: false,
  createdAt: DateTime(2026, 1, 1),
);

Transaction _tx({
  required int id,
  required int periodId,
  required TransactionType type,
  required int amountMinor,
  required DateTime date,
  int categoryId = 1,
}) => Transaction(
  id: id,
  periodId: periodId,
  type: type,
  amountMinor: amountMinor,
  categoryId: categoryId,
  title: 'Tx $id',
  description: null,
  date: date,
  time: null,
  paymentMethodId: null,
  notes: null,
  createdAt: date,
  updatedAt: date,
);

void main() {
  group('GetFinancialSuggestions.evaluate', () {
    test('returns gettingStarted onboarding tips when active period has < 2 expenses', () {
      final today = DateTime(2026, 5, 10);
      final active = _period(
        id: 1,
        name: 'May',
        start: DateTime(2026, 5, 1),
        end: DateTime(2026, 5, 31),
        opening: 500000,
      );
      final snapshot = SuggestionsSnapshot(
        activeSummary: PeriodSummary(
          period: active,
          totalIncomeMinor: 0,
          totalExpenseMinor: 10000,
          transactionCount: 1,
        ),
        previousSummary: null,
        activeTransactions: <Transaction>[
          _tx(
            id: 1,
            periodId: 1,
            type: TransactionType.expense,
            amountMinor: 10000,
            date: today,
          ),
        ],
        categories: <Category>[_cat(1, 'Food')],
        recurringRules: const <RecurringTransaction>[],
        savingsGoals: const <SavingsGoal>[],
        accumulatedSavingsMinor: 0,
      );

      final report = GetFinancialSuggestions.evaluate(snapshot, now: today);
      expect(report.healthTier, FinancialHealthTier.gettingStarted);
      expect(report.healthScore, 0);
      expect(
        report.suggestions.map((s) => s.kind),
        containsAll(<SuggestionKind>[
          SuggestionKind.onboardingStartTracking,
          SuggestionKind.onboardingSetSavingsGoal,
        ]),
      );
    });

    test('detects daily over-limit, top category concentration, spike vs previous period, recurring load, and savings opportunity', () {
      final today = DateTime(2026, 5, 10);
      final prev = _period(
        id: 1,
        name: 'April',
        start: DateTime(2026, 4, 1),
        end: DateTime(2026, 4, 30),
        status: PeriodStatus.closed,
      );
      final active = _period(
        id: 2,
        name: 'May',
        start: DateTime(2026, 5, 1),
        end: DateTime(2026, 5, 29),
        opening: 800000,
      );
      // Expenses in May = 320,000 over 10 days -> avg 32,000/day vs April 150,000/30 = 5,000/day (spike!)
      // Today spent = 100,000 -> start-of-day balance = 480,000 + 100,000 = 580,000 / 20 remaining days = 29,000 safe/day (over limit!)
      // Food = 260,000 / 320,000 = 81% (high concentration!)
      final txs = <Transaction>[
        _tx(id: 1, periodId: 2, type: TransactionType.expense, amountMinor: 160000, categoryId: 1, date: DateTime(2026, 5, 3)),
        _tx(id: 2, periodId: 2, type: TransactionType.expense, amountMinor: 100000, categoryId: 1, date: today),
        _tx(id: 3, periodId: 2, type: TransactionType.expense, amountMinor: 60000, categoryId: 2, date: DateTime(2026, 5, 6)),
      ];
      final snapshot = SuggestionsSnapshot(
        activeSummary: PeriodSummary(
          period: active,
          totalIncomeMinor: 0,
          totalExpenseMinor: 320000,
          transactionCount: 3,
        ),
        previousSummary: PeriodSummary(
          period: prev,
          totalIncomeMinor: 0,
          totalExpenseMinor: 150000,
          transactionCount: 5,
        ),
        activeTransactions: txs,
        categories: <Category>[_cat(1, 'Food'), _cat(2, 'Transport')],
        recurringRules: <RecurringTransaction>[
          RecurringTransaction(
            id: 1,
            type: TransactionType.expense,
            title: 'Rent',
            amountMinor: 300000,
            categoryId: 2,
            paymentMethodId: null,
            frequency: RecurrenceFrequency.monthly,
            startDate: DateTime(2026, 5, 1),
            endDate: null,
            isActive: true,
            lastGeneratedDate: null,
            createdAt: DateTime(2026, 5, 1),
          ),
        ],
        savingsGoals: <SavingsGoal>[
          SavingsGoal(
            id: 1,
            name: 'Emergency',
            targetMinor: 1000000,
            savedMinor: 200000,
            targetDate: null,
            icon: null,
            createdAt: DateTime(2026, 4, 1),
          ),
        ],
        accumulatedSavingsMinor: 0,
      );

      final report = GetFinancialSuggestions.evaluate(snapshot, now: today);
      expect(report.healthScore, inInclusiveRange(15, 100));
      final kinds = report.suggestions.map((s) => s.kind).toSet();
      expect(kinds, contains(SuggestionKind.dailyPaceOverLimit));
      expect(kinds, contains(SuggestionKind.topCategoryConcentration));
      expect(kinds, contains(SuggestionKind.periodExpenseSpike));
      expect(kinds, contains(SuggestionKind.recurringLoadHigh));
      expect(kinds, contains(SuggestionKind.burnRateWarning));
      // Priority sorting: high comes before medium
      expect(report.suggestions.first.priority, SuggestionPriority.high);
    });

    test('praises healthy pace, spending drop vs previous cycle, and recommends surplus savings', () {
      final today = DateTime(2026, 5, 15);
      final prev = _period(
        id: 1,
        name: 'April',
        start: DateTime(2026, 4, 1),
        end: DateTime(2026, 4, 30),
        status: PeriodStatus.closed,
      );
      final active = _period(
        id: 2,
        name: 'May',
        start: DateTime(2026, 5, 1),
        end: DateTime(2026, 5, 30),
        opening: 1000000,
      );
      // May spent 150,000 over 15 days = 10,000/day (safe daily ~53,000/day), April was 600,000/30 = 20,000/day (-50% drop!)
      final txs = <Transaction>[
        _tx(id: 1, periodId: 2, type: TransactionType.expense, amountMinor: 50000, categoryId: 1, date: DateTime(2026, 5, 3)),
        _tx(id: 2, periodId: 2, type: TransactionType.expense, amountMinor: 50000, categoryId: 2, date: DateTime(2026, 5, 8)),
        _tx(id: 3, periodId: 2, type: TransactionType.expense, amountMinor: 50000, categoryId: 3, date: DateTime(2026, 5, 12)),
      ];
      final snapshot = SuggestionsSnapshot(
        activeSummary: PeriodSummary(
          period: active,
          totalIncomeMinor: 0,
          totalExpenseMinor: 150000,
          transactionCount: 3,
        ),
        previousSummary: PeriodSummary(
          period: prev,
          totalIncomeMinor: 0,
          totalExpenseMinor: 600000,
          transactionCount: 10,
        ),
        activeTransactions: txs,
        categories: <Category>[
          _cat(1, 'Food'),
          _cat(2, 'Transport'),
          _cat(3, 'Bills'),
        ],
        recurringRules: const <RecurringTransaction>[],
        savingsGoals: <SavingsGoal>[
          SavingsGoal(
            id: 1,
            name: 'Travel',
            targetMinor: 500000,
            savedMinor: 100000,
            targetDate: null,
            icon: null,
            createdAt: DateTime(2026, 4, 1),
          ),
        ],
        accumulatedSavingsMinor: 100000,
      );

      final report = GetFinancialSuggestions.evaluate(snapshot, now: today);
      expect(report.healthTier, FinancialHealthTier.excellent);
      expect(report.healthScore, greaterThanOrEqualTo(80));
      final kinds = report.suggestions.map((s) => s.kind).toSet();
      expect(kinds, contains(SuggestionKind.dailyPaceHealthy));
      expect(kinds, contains(SuggestionKind.periodExpenseDrop));
      expect(kinds, contains(SuggestionKind.surplusSavingsOpportunity));
      expect(report.potentialMonthlySavingsMinor, greaterThan(0));
    });
  });
}
