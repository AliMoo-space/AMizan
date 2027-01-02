import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../domain/entities/transaction.dart';
import '../../../../domain/entities/transaction_filter.dart';
import '../../../../domain/repositories/period_repository.dart';
import '../../../../domain/repositories/transaction_repository.dart';
import '../../../../domain/services/transaction_stats.dart';
import 'transactions_state.dart';

/// Owns transaction state: loading, filtering, adding, editing and
/// deleting. All money and period rules live in the domain/data
/// layers; this cubit only orchestrates and turns failures into error
/// codes for the UI.
///
/// The list filter defaults to the active period; the user can switch
/// to any period or to all periods. After every mutation the list is
/// reloaded so the dashboard, the list and the period totals all stay
/// in sync (the UI also refreshes [PeriodsCubit] so its summaries
/// update too).
class TransactionsCubit extends Cubit<TransactionsState> {
  TransactionsCubit(this._transactions, this._periods)
    : super(TransactionsState.initial());

  final TransactionRepository _transactions;
  final PeriodRepository _periods;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final all = await _transactions.getAllTransactions();
      final active = await _periods.getActivePeriod();
      // The filter may point at a period deleted from the history
      // screen; fall back to the active period (or no period filter)
      // instead of filtering on a ghost period.
      var filter = state.filter;
      final filterPeriodId = filter.periodId;
      if (filterPeriodId != null) {
        final exists = await _periods.getPeriodById(filterPeriodId) != null;
        if (!exists) {
          filter = filter.copyWith(
            periodId: active?.id,
            clearPeriod: active == null,
          );
        }
      } else if (active != null) {
        filter = filter.copyWith(periodId: active.id);
      }
      emit(
        state.copyWith(
          transactions: all,
          filter: filter,
          isLoading: false,
        ),
      );
    } on Failure catch (failure) {
      emit(state.copyWith(isLoading: false, errorCode: failure.message));
    } catch (_) {
      emit(state.copyWith(isLoading: false, errorCode: 'error_generic'));
    }
  }

  // -- filters -----------------------------------------------------------

  void setQuery(String query) =>
      emit(state.copyWith(filter: state.filter.copyWith(query: query)));

  void setTypeFilter(TransactionType? type) => emit(
    state.copyWith(
      filter: state.filter.copyWith(type: type, clearType: type == null),
    ),
  );

  void setCategoryFilter(int? categoryId) => emit(
    state.copyWith(
      filter: state.filter.copyWith(
        categoryId: categoryId,
        clearCategory: categoryId == null,
      ),
    ),
  );

  /// Clears the active category filter if it points at a category that no
  /// longer exists (e.g. after deletion from the Categories screen).
  void pruneDeletedCategoryFilter(Set<int> validCategoryIds) {
    final currentId = state.filter.categoryId;
    if (currentId != null && !validCategoryIds.contains(currentId)) {
      emit(
        state.copyWith(
          filter: state.filter.copyWith(clearCategory: true),
        ),
      );
    }
  }

  void setPaymentMethodFilter(int? paymentMethodId) => emit(
    state.copyWith(
      filter: state.filter.copyWith(
        paymentMethodId: paymentMethodId,
        clearPaymentMethod: paymentMethodId == null,
      ),
    ),
  );

  /// Clears the active payment-method filter if it points at a method that
  /// was deleted from the Payment Methods screen.
  void pruneDeletedPaymentMethodFilter(Set<int> validMethodIds) {
    final currentId = state.filter.paymentMethodId;
    if (currentId != null && !validMethodIds.contains(currentId)) {
      emit(
        state.copyWith(
          filter: state.filter.copyWith(clearPaymentMethod: true),
        ),
      );
    }
  }

  void setPeriodFilter(int? periodId) => emit(
    state.copyWith(
      filter: state.filter.copyWith(
        periodId: periodId,
        clearPeriod: periodId == null,
      ),
    ),
  );

  void setDateRange(DateTime? from, DateTime? to) => emit(
    state.copyWith(
      filter: state.filter.copyWith(
        from: from,
        clearFrom: from == null,
        to: to,
        clearTo: to == null,
      ),
    ),
  );

  void setSort(TransactionSort sort) =>
      emit(state.copyWith(filter: state.filter.copyWith(sort: sort)));

  /// Applies multiple filter updates atomically (used by quick time chips and
  /// the dedicated Filter bottom sheet).
  void updateFilter(TransactionFilter nextFilter) =>
      emit(state.copyWith(filter: nextFilter));

  /// Resets every filter except the period, which goes back to the
  /// active period when there is one.
  Future<void> clearFilters() async {
    final active = await _periods.getActivePeriod();
    emit(
      state.copyWith(
        filter: TransactionFilter(periodId: active?.id),
      ),
    );
  }

  // -- derived data for the dashboard -----------------------------------

  /// Transactions of one period, newest first.
  List<Transaction> transactionsForPeriod(int periodId) =>
      state.transactions
          .where((t) => t.periodId == periodId)
          .toList()
        ..sort(
          (a, b) => b.date.compareTo(a.date) == 0
              ? b.id.compareTo(a.id)
              : b.date.compareTo(a.date),
        );

  /// The newest [limit] transactions of one period.
  List<Transaction> recentForPeriod(int periodId, {int limit = 5}) {
    final list = transactionsForPeriod(periodId);
    return list.length <= limit ? list : list.sublist(0, limit);
  }

  /// Total expenses recorded on [day] (defaults to today).
  int expenseForDay({
    DateTime? day,
    Set<int> excludeIds = const <int>{},
  }) => TransactionStats.expenseTotalForDay(
    state.transactions,
    day ?? DateTime.now(),
    excludeIds: excludeIds,
  );

  /// Chart bars of one period's expenses (daily, weekly for long
  /// periods). The end is capped at today so future days never show.
  List<ExpenseBarPoint> expenseBarsForPeriod(
    int periodId,
    DateTime start,
    DateTime? end,
  ) {
    final now = DateTime.now();
    final effectiveEnd = end ?? now;
    return TransactionStats.dailyExpenseBars(
      transactions: transactionsForPeriod(periodId),
      start: start,
      end: effectiveEnd.isAfter(now) ? now : effectiveEnd,
    );
  }

  // -- mutations ---------------------------------------------------------

  /// Adds a transaction. Returns the stored result, or null when it
  /// failed (the error code is in the state). The caller checks
  /// [AddTransactionResult.wasClosedPeriod] to warn the user.
  Future<AddTransactionResult?> addTransaction({
    required TransactionType type,
    required int amountMinor,
    required int categoryId,
    required String title,
    required DateTime date,
    String? description,
    String? time,
    int? paymentMethodId,
    String? notes,
  }) async {
    if (state.isSaving) return null;
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      final result = await _transactions.addTransaction(
        type: type,
        amountMinor: amountMinor,
        categoryId: categoryId,
        title: title,
        date: date,
        description: description,
        time: time,
        paymentMethodId: paymentMethodId,
        notes: notes,
      );
      await _reloadAfterMutation();
      return result;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return null;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return null;
    }
  }

  /// Updates a transaction. Same return contract as [addTransaction].
  Future<AddTransactionResult?> updateTransaction({
    required int id,
    required TransactionType type,
    required int amountMinor,
    required int categoryId,
    required String title,
    required DateTime date,
    String? description,
    String? time,
    int? paymentMethodId,
    String? notes,
  }) async {
    if (state.isSaving) return null;
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      final result = await _transactions.updateTransaction(
        id: id,
        type: type,
        amountMinor: amountMinor,
        categoryId: categoryId,
        title: title,
        date: date,
        description: description,
        time: time,
        paymentMethodId: paymentMethodId,
        notes: notes,
      );
      await _reloadAfterMutation();
      return result;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return null;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return null;
    }
  }

  /// Deletes a transaction. Returns false when it failed.
  Future<bool> deleteTransaction(int id) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _transactions.deleteTransaction(id);
      await _reloadAfterMutation();
      return true;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return false;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return false;
    }
  }

  /// Read-only reload without flashing the full-screen loading spinner.
  Future<void> refresh() async {
    try {
      final all = await _transactions.getAllTransactions();
      final active = await _periods.getActivePeriod();
      var filter = state.filter;
      final filterPeriodId = filter.periodId;
      if (filterPeriodId != null) {
        final exists = await _periods.getPeriodById(filterPeriodId) != null;
        if (!exists) {
          filter = filter.copyWith(
            periodId: active?.id,
            clearPeriod: active == null,
          );
        }
      } else if (active != null) {
        filter = filter.copyWith(periodId: active.id);
      }
      emit(state.copyWith(transactions: all, filter: filter));
    } on Failure catch (failure) {
      emit(state.copyWith(errorCode: failure.message));
    } catch (_) {
      emit(state.copyWith(errorCode: 'error_generic'));
    }
  }

  Future<void> _reloadAfterMutation() async {
    final all = await _transactions.getAllTransactions();
    emit(state.copyWith(transactions: all, isSaving: false));
  }

  void clearError() => emit(state.copyWith(clearError: true));
}
