import 'package:equatable/equatable.dart';

/// Semantic rule type behind a smart offline financial suggestion.
enum SuggestionKind {
  dailyPaceOverLimit,
  dailyPaceHealthy,
  burnRateWarning,
  topCategoryConcentration,
  periodExpenseSpike,
  periodExpenseDrop,
  recurringLoadHigh,
  surplusSavingsOpportunity,
  cycleEndingSoon,
  onboardingStartTracking,
  onboardingSetSavingsGoal,
}

/// Visual priority tier used to sort and color-code suggestion cards.
enum SuggestionPriority { high, medium, positive, info }

/// Filterable topic bucket for suggestion cards.
enum SuggestionCategory { spending, saving, planning }

/// Action triggered when the user taps a suggestion card's CTA button.
enum SuggestionActionType {
  none,
  openDailySpending,
  openTransactionsByCategory,
  openStatistics,
  openSavingsGoals,
  openRecurring,
  openPeriodEndDecision,
  addTransaction,
}

/// Overall health summary tier of the active financial cycle.
enum FinancialHealthTier {
  excellent,
  good,
  caution,
  needsAttention,
  gettingStarted,
}

/// A single actionable offline recommendation derived from local finance data.
class FinancialSuggestion extends Equatable {
  const FinancialSuggestion({
    required this.id,
    required this.kind,
    required this.priority,
    required this.category,
    this.actionType = SuggestionActionType.none,
    this.primaryAmountMinor,
    this.secondaryAmountMinor,
    this.percentage,
    this.daysCount,
    this.subjectName,
    this.targetCategoryId,
    this.subjectColorArgb,
    this.subjectIconName,
  });

  final String id;
  final SuggestionKind kind;
  final SuggestionPriority priority;
  final SuggestionCategory category;
  final SuggestionActionType actionType;

  /// Primary contextual figure in minor units (e.g. potential saving, overage,
  /// projected surplus, or safe daily limit).
  final int? primaryAmountMinor;

  /// Secondary contextual figure in minor units (e.g. category total,
  /// estimated monthly recurring total, or daily average).
  final int? secondaryAmountMinor;

  /// Whole percentage metric (e.g. category share 48, spike +25, drop 18).
  final int? percentage;

  /// Contextual day count (e.g. remaining days, projected days until empty).
  final int? daysCount;

  /// Optional entity label (e.g. top category name, savings goal name, period).
  final String? subjectName;

  /// Optional category id to filter transactions when tapped.
  final int? targetCategoryId;

  /// Optional ARGB color & icon name for category-linked suggestions.
  final int? subjectColorArgb;
  final String? subjectIconName;

  @override
  List<Object?> get props => <Object?>[
    id,
    kind,
    priority,
    category,
    actionType,
    primaryAmountMinor,
    secondaryAmountMinor,
    percentage,
    daysCount,
    subjectName,
    targetCategoryId,
    subjectColorArgb,
    subjectIconName,
  ];
}

/// Evaluated offline suggestions report for the active financial cycle.
class SuggestionsReport extends Equatable {
  const SuggestionsReport({
    required this.healthTier,
    required this.healthScore,
    required this.suggestions,
    this.activePeriodName,
    this.safeDailyAllowanceMinor,
    this.averageDailyExpenseMinor = 0,
    this.projectedEndBalanceMinor,
    this.potentialMonthlySavingsMinor = 0,
    this.expenseTransactionCount = 0,
  });

  const SuggestionsReport.empty()
    : healthTier = FinancialHealthTier.gettingStarted,
      healthScore = 0,
      suggestions = const <FinancialSuggestion>[],
      activePeriodName = null,
      safeDailyAllowanceMinor = null,
      averageDailyExpenseMinor = 0,
      projectedEndBalanceMinor = null,
      potentialMonthlySavingsMinor = 0,
      expenseTransactionCount = 0;

  final FinancialHealthTier healthTier;

  /// 0–100 financial discipline score (`0` when [FinancialHealthTier.gettingStarted]).
  final int healthScore;
  final List<FinancialSuggestion> suggestions;
  final String? activePeriodName;
  final int? safeDailyAllowanceMinor;
  final int averageDailyExpenseMinor;
  final int? projectedEndBalanceMinor;
  final int potentialMonthlySavingsMinor;
  final int expenseTransactionCount;

  int get highPriorityCount => suggestions
      .where((FinancialSuggestion s) => s.priority == SuggestionPriority.high)
      .length;

  @override
  List<Object?> get props => <Object?>[
    healthTier,
    healthScore,
    suggestions,
    activePeriodName,
    safeDailyAllowanceMinor,
    averageDailyExpenseMinor,
    projectedEndBalanceMinor,
    potentialMonthlySavingsMinor,
    expenseTransactionCount,
  ];
}
