import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../domain/entities/recurring_transaction.dart';
import '../../../../domain/entities/transaction.dart';
import '../../../../domain/repositories/recurring_repository.dart';
import 'recurring_state.dart';

/// Owns recurring-transaction state: the list of rules. All rules
/// live in the domain/data layers; this cubit only orchestrates
/// and turns failures into error codes for the UI.
///
/// Saving or resuming a rule also runs generation and returns how
/// many transactions it created, so the UI can refresh the
/// transaction list afterwards. Generation itself never duplicates:
/// the repository guarantees it.
class RecurringCubit extends Cubit<RecurringState> {
  RecurringCubit(this._rules) : super(RecurringState.initial());

  final RecurringRepository _rules;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final rules = await _rules.getAllRecurring();
      emit(state.copyWith(rules: rules, isLoading: false));
    } on Failure catch (failure) {
      emit(state.copyWith(isLoading: false, errorCode: failure.message));
    } catch (_) {
      emit(state.copyWith(isLoading: false, errorCode: 'error_generic'));
    }
  }

  /// Runs generation for due occurrences. Returns the result, or
  /// null when generation itself failed. Called at startup (from
  /// main) and after a rule is saved or resumed.
  Future<GenerationResult?> generateDue() async {
    try {
      return await _rules.generateDueOccurrences();
    } on Failure catch (failure) {
      emit(state.copyWith(errorCode: failure.message));
      return null;
    } catch (_) {
      emit(state.copyWith(errorCode: 'error_generic'));
      return null;
    }
  }

  /// Creates or updates a rule, then generates any occurrences
  /// that are already due. Returns the generation result on
  /// success, or null on failure.
  Future<GenerationResult?> saveRule({
    int? id,
    required TransactionType type,
    required String title,
    required int amountMinor,
    required int categoryId,
    int? paymentMethodId,
    required RecurrenceFrequency frequency,
    required DateTime startDate,
    DateTime? endDate,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      if (id == null) {
        await _rules.createRecurring(
          title: title,
          type: type.name,
          amountMinor: amountMinor,
          categoryId: categoryId,
          paymentMethodId: paymentMethodId,
          frequency: frequency,
          startDate: startDate,
          endDate: endDate,
        );
      } else {
        await _rules.updateRecurring(
          id: id,
          title: title,
          type: type.name,
          amountMinor: amountMinor,
          categoryId: categoryId,
          paymentMethodId: paymentMethodId,
          frequency: frequency,
          startDate: startDate,
          endDate: endDate,
        );
      }
      final result = await _rules.generateDueOccurrences();
      await _reload();
      return result;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return null;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return null;
    }
  }

  /// Activates or pauses a rule. Resuming also generates any
  /// occurrences that became due while it was paused. Returns the
  /// generation result on success, or null on failure.
  Future<GenerationResult?> setActive(int id, bool isActive) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _rules.setActive(id, isActive);
      final result = isActive
          ? await _rules.generateDueOccurrences()
          : const GenerationResult(generated: 0, skipped: 0);
      await _reload();
      return result;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return null;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return null;
    }
  }

  Future<bool> deleteRule(int id) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _rules.deleteRecurring(id);
      await _reload();
      return true;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return false;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return false;
    }
  }

  /// Read-only reload without flashing the loading spinner.
  Future<void> refresh() async {
    try {
      final rules = await _rules.getAllRecurring();
      emit(state.copyWith(rules: rules));
    } on Failure catch (failure) {
      emit(state.copyWith(errorCode: failure.message));
    } catch (_) {
      emit(state.copyWith(errorCode: 'error_generic'));
    }
  }

  Future<void> _reload() async {
    final rules = await _rules.getAllRecurring();
    emit(state.copyWith(rules: rules, isSaving: false));
  }

  void clearError() => emit(state.copyWith(clearError: true));
}
