import 'package:equatable/equatable.dart';

import '../../../../domain/entities/category.dart';
import '../../../../domain/entities/period_summary.dart';
import '../../../../domain/entities/recurring_transaction.dart';
import '../../../../domain/entities/savings_goal.dart';
import '../../../../domain/entities/transaction.dart';

/// Read-only snapshot of local financial records required by the offline
/// smart suggestions engine.
class SuggestionsSnapshot extends Equatable {
  const SuggestionsSnapshot({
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

  @override
  List<Object?> get props => <Object?>[
    activeSummary,
    previousSummary,
    activeTransactions,
    categories,
    recurringRules,
    savingsGoals,
    accumulatedSavingsMinor,
  ];
}
