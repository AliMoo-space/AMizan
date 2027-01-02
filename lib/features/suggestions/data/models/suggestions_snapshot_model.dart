import '../../../../domain/entities/category.dart';
import '../../../../domain/entities/period_summary.dart';
import '../../../../domain/entities/recurring_transaction.dart';
import '../../../../domain/entities/savings_goal.dart';
import '../../../../domain/entities/transaction.dart';
import '../../domain/entities/suggestions_snapshot.dart';

/// Data-layer model wrapping raw repository reads before mapping into the
/// pure domain [SuggestionsSnapshot].
class SuggestionsSnapshotModel {
  const SuggestionsSnapshotModel({
    required this.activeSummary,
    required this.previousSummary,
    required this.activeTransactions,
    required this.categories,
    required this.recurringRules,
    required this.savingsGoals,
    required this.accumulatedSavingsMinor,
  });

  final PeriodSummary? activeSummary;
  final PeriodSummary? previousSummary;
  final List<Transaction> activeTransactions;
  final List<Category> categories;
  final List<RecurringTransaction> recurringRules;
  final List<SavingsGoal> savingsGoals;
  final int accumulatedSavingsMinor;

  SuggestionsSnapshot toEntity() => SuggestionsSnapshot(
    activeSummary: activeSummary,
    previousSummary: previousSummary,
    activeTransactions: activeTransactions,
    categories: categories,
    recurringRules: recurringRules,
    savingsGoals: savingsGoals,
    accumulatedSavingsMinor: accumulatedSavingsMinor,
  );
}
