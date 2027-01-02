import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../domain/services/period_rules.dart';
import '../../../../domain/usecases/periods/delete_financial_period.dart';
import '../../../../domain/usecases/periods/extend_active_period.dart';
import '../../../../domain/usecases/periods/get_periods_overview.dart';
import '../../../../domain/usecases/periods/rename_financial_period.dart';
import '../../../../domain/usecases/periods/reset_financial_period.dart';
import '../../../../domain/usecases/periods/start_first_period.dart';
import '../../../../domain/usecases/periods/update_active_period_budget.dart';
import '../../../../domain/usecases/periods/update_active_period_opening_balance.dart';
import 'periods_state.dart';

/// Live preview of what closing the active period and starting the next one
/// will produce, computed purely from the loaded state and user-edited dates
/// and opening balance before confirmation.
class ResetPreview extends Equatable {
  const ResetPreview({
    required this.closingEndDate,
    required this.nextStartDate,
    required this.nextEndDate,
    required this.currentOpeningBalanceMinor,
    this.currentBudgetMinor = 0,
    required this.currentIncomeMinor,
    required this.currentExpenseMinor,
    required this.currentSavingsMinor,
    required this.currentAvailableBalanceMinor,
    required this.currentTransactionCount,
    required this.newPeriodOpeningBalanceMinor,
    this.newPeriodBudgetMinor = 0,
    required this.accumulatedSavingsMinor,
    required this.newAvailableBalanceMinor,
    required this.newTotalFundsMinor,
  });

  /// Selected closing end date for the active period.
  final DateTime closingEndDate;

  /// Start date of the next period.
  final DateTime nextStartDate;

  /// Scheduled end date of the next period (nullable when open-ended).
  final DateTime? nextEndDate;

  /// Current period statistics that will be archived intact.
  final int currentOpeningBalanceMinor;
  final int currentBudgetMinor;
  final int currentIncomeMinor;
  final int currentExpenseMinor;
  final int currentSavingsMinor;
  final int currentAvailableBalanceMinor;
  final int currentTransactionCount;

  /// Starting opening balance for the next period (zero automatic carryover).
  final int newPeriodOpeningBalanceMinor;
  final int newPeriodBudgetMinor;

  /// Accumulated savings across all periods (preserved unchanged by reset).
  final int accumulatedSavingsMinor;

  /// Available Balance at the start of the new period (= newPeriodOpeningBalanceMinor).
  final int newAvailableBalanceMinor;

  /// Total Funds after reset (= newAvailableBalanceMinor + accumulatedSavingsMinor).
  final int newTotalFundsMinor;

  /// Alias kept for existing callers; equals [currentAvailableBalanceMinor].
  int get currentRemainingBudgetMinor => currentAvailableBalanceMinor;

  @override
  List<Object?> get props => <Object?>[
    closingEndDate,
    nextStartDate,
    nextEndDate,
    currentOpeningBalanceMinor,
    currentBudgetMinor,
    currentIncomeMinor,
    currentExpenseMinor,
    currentSavingsMinor,
    currentAvailableBalanceMinor,
    currentTransactionCount,
    newPeriodOpeningBalanceMinor,
    newPeriodBudgetMinor,
    accumulatedSavingsMinor,
    newAvailableBalanceMinor,
    newTotalFundsMinor,
  ];
}

/// Owns financial-period state. All rules live in the domain layer;
/// this cubit only orchestrates loading, creating, resetting, editing
/// the active period's opening balance or budget, renaming, and deleting
/// empty periods.
class PeriodsCubit extends Cubit<PeriodsState> {
  PeriodsCubit(
    this._getPeriodsOverview,
    this._startFirstPeriod,
    this._resetFinancialPeriod,
    this._deleteFinancialPeriod,
    this._renameFinancialPeriod, [
    this._updateActivePeriodBudget,
    this._updateActivePeriodOpeningBalance,
    this._extendActivePeriod,
  ]) : super(PeriodsState.initial());

  final GetPeriodsOverview _getPeriodsOverview;
  final StartFirstPeriod _startFirstPeriod;
  final ResetFinancialPeriod _resetFinancialPeriod;
  final DeleteFinancialPeriod _deleteFinancialPeriod;
  final RenameFinancialPeriod _renameFinancialPeriod;
  final UpdateActivePeriodBudget? _updateActivePeriodBudget;
  final UpdateActivePeriodOpeningBalance? _updateActivePeriodOpeningBalance;
  final ExtendActivePeriod? _extendActivePeriod;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final overview = await _getPeriodsOverview();
      emit(state.copyWith(overview: overview, isLoading: false));
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          isLoading: false,
          errorCode: failure.message,
        ),
      );
    } catch (_) {
      emit(state.copyWith(isLoading: false, errorCode: 'error_generic'));
    }
  }

  /// Creates the very first period, then reloads.
  Future<bool> startFirstPeriod({
    String? name,
    required DateTime startDate,
    DateTime? endDate,
    int budgetMinor = 0,
    int openingBalanceMinor = 0,
    String? notes,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _startFirstPeriod(
        name: name,
        startDate: startDate,
        endDate: endDate,
        budgetMinor: budgetMinor,
        openingBalanceMinor: openingBalanceMinor,
        notes: notes,
      );
      final overview = await _getPeriodsOverview();
      emit(state.copyWith(overview: overview, isSaving: false));
      return true;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return false;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return false;
    }
  }

  /// Manual reset: closes the active period at [closingEndDate] and opens
  /// a new one starting on [newStartDate] with [newOpeningBalanceMinor]
  /// (or the latest saved default starting balance when omitted).
  Future<bool> resetPeriod({
    String? name,
    DateTime? closingEndDate,
    required DateTime newStartDate,
    DateTime? newEndDate,
    int? newBudgetMinor,
    int? newOpeningBalanceMinor,
    String? notes,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _resetFinancialPeriod(
        name: name,
        closingEndDate: closingEndDate,
        newStartDate: newStartDate,
        newEndDate: newEndDate,
        newBudgetMinor: newBudgetMinor,
        newOpeningBalanceMinor: newOpeningBalanceMinor,
        notes: notes,
      );
      final overview = await _getPeriodsOverview();
      emit(
        state.copyWith(overview: overview, isSaving: false, justReset: true),
      );
      return true;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return false;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return false;
    }
  }

  /// Edits the active period's opening balance and updates the saved
  /// default starting balance for future periods without modifying
  /// transactions, accumulated savings, or archived periods.
  Future<bool> updateActivePeriodOpeningBalance({
    required int periodId,
    required int openingBalanceMinor,
    bool updateDefault = true,
  }) async {
    final useCase = _updateActivePeriodOpeningBalance;
    if (useCase == null) return false;
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await useCase(
        periodId: periodId,
        openingBalanceMinor: openingBalanceMinor,
        updateDefault: updateDefault,
      );
      final overview = await _getPeriodsOverview();
      emit(state.copyWith(overview: overview, isSaving: false));
      return true;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return false;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return false;
    }
  }

  /// Edits the active period's reference monthly budget independently without
  /// modifying archived periods or Available Balance.
  Future<bool> updateActivePeriodBudget({
    required int periodId,
    required int budgetMinor,
  }) async {
    final useCase = _updateActivePeriodBudget;
    if (useCase == null) return false;
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await useCase(periodId: periodId, budgetMinor: budgetMinor);
      final overview = await _getPeriodsOverview();
      emit(state.copyWith(overview: overview, isSaving: false));
      return true;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return false;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return false;
    }
  }

  /// Extends the active period's scheduled end date (or converts it to
  /// open-ended when [newEndDate] is `null`), then reloads the overview.
  Future<bool> extendPeriodEndDate({
    required int periodId,
    required DateTime? newEndDate,
  }) async {
    final useCase = _extendActivePeriod;
    if (useCase == null) return false;
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await useCase(periodId: periodId, newEndDate: newEndDate);
      final overview = await _getPeriodsOverview();
      emit(state.copyWith(overview: overview, isSaving: false));
      return true;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return false;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return false;
    }
  }

  /// Whether the active period has reached or passed its scheduled end date.
  bool isAtOrPastScheduledEnd({DateTime? today}) {
    final active = state.overview.activePeriod;
    if (active == null) return false;
    return PeriodRules.isAtOrPastScheduledEnd(
      activePeriod: active,
      today: today ?? DateTime.now(),
    );
  }

  /// Whether closing the active period on [today] is strictly before its
  /// scheduled end date.
  bool isEarlyClosing({DateTime? today}) {
    final active = state.overview.activePeriod;
    if (active == null) return false;
    return PeriodRules.isEarlyClosing(
      activePeriod: active,
      today: today ?? DateTime.now(),
    );
  }

  /// Live preview of what a reset with these inputs will do, or null when
  /// there is no active period. Throws [ValidationFailure] when dates or
  /// amounts violate [PeriodRules].
  ResetPreview? buildResetPreview({
    required DateTime closingEndDate,
    required DateTime newStartDate,
    DateTime? newEndDate,
    int newOpeningBalanceMinor = 0,
    int newBudgetMinor = 0,
    DateTime? latestActiveTransactionDate,
  }) {
    final active = state.overview.activePeriod;
    final summary = state.overview.activeSummary;
    if (active == null || summary == null) return null;

    final closeDay = AppDates.startOfDay(closingEndDate);
    final nextStartDay = AppDates.startOfDay(newStartDate);
    final nextEndDay = newEndDate == null
        ? null
        : AppDates.startOfDay(newEndDate);

    PeriodRules.validateOpeningBalanceMinor(newOpeningBalanceMinor);
    PeriodRules.validateBudgetMinor(newBudgetMinor);
    PeriodRules.validateResetDates(
      activePeriod: active,
      closingEndDate: closeDay,
      newStartDate: nextStartDay,
      newEndDate: nextEndDay,
      existingPeriods: state.overview.allSummaries
          .map((s) => s.period)
          .toList(),
      latestActiveTransactionDate: latestActiveTransactionDate,
    );

    final autoSavedOnClose = PeriodRules.autoSavingsOnCloseMinor(
      summary.availableBalanceMinor,
    );
    final periodSavingsOnClose = summary.totalSavingsMinor + autoSavedOnClose;
    final accumulatedSavings =
        state.overview.accumulatedSavingsMinor + autoSavedOnClose;
    final newAvailable = newOpeningBalanceMinor;
    return ResetPreview(
      closingEndDate: closeDay,
      nextStartDate: nextStartDay,
      nextEndDate: nextEndDay,
      currentOpeningBalanceMinor: summary.openingBalanceMinor,
      currentBudgetMinor: summary.budgetMinor,
      currentIncomeMinor: summary.totalIncomeMinor,
      currentExpenseMinor: summary.totalExpenseMinor,
      currentSavingsMinor: periodSavingsOnClose,
      currentAvailableBalanceMinor: summary.availableBalanceMinor,
      currentTransactionCount: summary.transactionCount,
      newPeriodOpeningBalanceMinor: newOpeningBalanceMinor,
      newPeriodBudgetMinor: newBudgetMinor,
      accumulatedSavingsMinor: accumulatedSavings,
      newAvailableBalanceMinor: newAvailable,
      newTotalFundsMinor: newAvailable + accumulatedSavings,
    );
  }

  /// Deletes a period and reloads the overview. Only an empty period
  /// can be deleted.
  Future<bool> deletePeriod(int periodId) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _deleteFinancialPeriod(periodId);
      final overview = await _getPeriodsOverview();
      emit(state.copyWith(overview: overview, isSaving: false));
      return true;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return false;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return false;
    }
  }

  /// Renames a period (name only — dates are never edited) and
  /// reloads the overview.
  Future<bool> renamePeriod({
    required int periodId,
    required String name,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _renameFinancialPeriod(periodId: periodId, name: name);
      final overview = await _getPeriodsOverview();
      emit(state.copyWith(overview: overview, isSaving: false));
      return true;
    } on Failure catch (failure) {
      emit(state.copyWith(isSaving: false, errorCode: failure.message));
      return false;
    } catch (_) {
      emit(state.copyWith(isSaving: false, errorCode: 'error_generic'));
      return false;
    }
  }

  /// Reloads the overview without showing the loading spinner.
  Future<void> refresh() async {
    try {
      final overview = await _getPeriodsOverview();
      emit(state.copyWith(overview: overview));
    } on Failure catch (failure) {
      emit(state.copyWith(errorCode: failure.message));
    } catch (_) {
      emit(state.copyWith(errorCode: 'error_generic'));
    }
  }

  void clearError() => emit(state.copyWith(clearError: true));

  void clearJustReset() => emit(state.copyWith(justReset: false));

  /// The earliest date a new period may start after closing the active
  /// period on [closingEndDate] (or after active start date when omitted).
  DateTime? earliestNewStartDate({DateTime? closingEndDate}) {
    final active = state.overview.activePeriod;
    if (active == null) return null;
    final base = closingEndDate ?? active.startDate;
    return PeriodRules.nextStartDateAfter(base);
  }
}
