import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/financial_suggestion.dart';
import '../../domain/usecases/get_financial_suggestions.dart';
import 'suggestions_state.dart';

/// Manages the offline Smart Financial Suggestions report and filter state.
/// Depends strictly on [GetFinancialSuggestions] use case.
class SuggestionsCubit extends Cubit<SuggestionsState> {
  SuggestionsCubit(this._getFinancialSuggestions)
    : super(SuggestionsState.initial());

  final GetFinancialSuggestions _getFinancialSuggestions;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final report = await _getFinancialSuggestions();
      emit(state.copyWith(isLoading: false, report: report));
    } on Failure catch (failure) {
      emit(state.copyWith(isLoading: false, errorCode: failure.message));
    } catch (_) {
      emit(state.copyWith(isLoading: false, errorCode: 'error_generic'));
    }
  }

  /// Reloads suggestions silently without showing a full-screen spinner.
  Future<void> refresh() async {
    try {
      final report = await _getFinancialSuggestions();
      // Keep only dismissed IDs that still exist in the latest report.
      final validIds = report.suggestions.map((s) => s.id).toSet();
      final prunedDismissed = state.dismissedIds.intersection(validIds);
      emit(
        state.copyWith(
          isLoading: false,
          report: report,
          dismissedIds: prunedDismissed,
          clearError: true,
        ),
      );
    } on Failure catch (failure) {
      emit(state.copyWith(isLoading: false, errorCode: failure.message));
    } catch (_) {
      emit(state.copyWith(isLoading: false, errorCode: 'error_generic'));
    }
  }

  void selectCategory(SuggestionCategory? category) {
    emit(
      state.copyWith(
        selectedCategory: category,
        clearSelectedCategory: category == null,
      ),
    );
  }

  void dismissSuggestion(String id) {
    final next = Set<String>.of(state.dismissedIds)..add(id);
    emit(state.copyWith(dismissedIds: next));
  }

  void restoreDismissed() {
    emit(state.copyWith(dismissedIds: const <String>{}));
  }
}
