import 'package:equatable/equatable.dart';

import '../../domain/entities/financial_suggestion.dart';

/// Presentation state for the Smart Financial Suggestions feature.
class SuggestionsState extends Equatable {
  const SuggestionsState({
    required this.isLoading,
    required this.report,
    required this.selectedCategory,
    required this.dismissedIds,
    this.errorCode,
  });

  factory SuggestionsState.initial() => const SuggestionsState(
    isLoading: true,
    report: SuggestionsReport.empty(),
    selectedCategory: null,
    dismissedIds: <String>{},
  );

  final bool isLoading;
  final SuggestionsReport report;
  final SuggestionCategory? selectedCategory;
  final Set<String> dismissedIds;
  final String? errorCode;

  /// Suggestions remaining after removing dismissed items (before topic filter).
  List<FinancialSuggestion> get activeSuggestions => report.suggestions
      .where((FinancialSuggestion s) => !dismissedIds.contains(s.id))
      .toList();

  /// Suggestions matching the currently selected topic filter.
  List<FinancialSuggestion> get visibleSuggestions {
    final active = activeSuggestions;
    if (selectedCategory == null) return active;
    return active
        .where((FinancialSuggestion s) => s.category == selectedCategory)
        .toList();
  }

  int countForCategory(SuggestionCategory? category) {
    final active = activeSuggestions;
    if (category == null) return active.length;
    return active.where((FinancialSuggestion s) => s.category == category).length;
  }

  SuggestionsState copyWith({
    bool? isLoading,
    SuggestionsReport? report,
    SuggestionCategory? selectedCategory,
    bool clearSelectedCategory = false,
    Set<String>? dismissedIds,
    String? errorCode,
    bool clearError = false,
  }) => SuggestionsState(
    isLoading: isLoading ?? this.isLoading,
    report: report ?? this.report,
    selectedCategory: clearSelectedCategory
        ? null
        : (selectedCategory ?? this.selectedCategory),
    dismissedIds: dismissedIds ?? this.dismissedIds,
    errorCode: clearError ? null : (errorCode ?? this.errorCode),
  );

  @override
  List<Object?> get props => <Object?>[
    isLoading,
    report,
    selectedCategory,
    dismissedIds,
    errorCode,
  ];
}
