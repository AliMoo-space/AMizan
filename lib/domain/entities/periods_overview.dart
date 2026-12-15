import 'package:equatable/equatable.dart';

import 'financial_period.dart';
import 'period_summary.dart';

/// Everything the dashboard and the reset screen need about periods:
/// the active period and its summary, available balance, accumulated
/// savings across periods, total funds, and every period's summary
/// (newest first).
class PeriodsOverview extends Equatable {
  const PeriodsOverview({
    required this.activePeriod,
    required this.activeSummary,
    this.previousPeriodsSavingsMinor = 0,
    this.projectSavingsMinor = 0,
    required this.allSummaries,
  });

  final FinancialPeriod? activePeriod;
  final PeriodSummary? activeSummary;

  /// Accumulated savings recorded across all closed/previous periods.
  final int previousPeriodsSavingsMinor;

  /// Direct savings transfers received from open/closed projects.
  final int projectSavingsMinor;

  final List<PeriodSummary> allSummaries;

  bool get hasActivePeriod => activePeriod != null;

  /// Savings recorded during the currently active period.
  int get currentPeriodSavingsMinor => activeSummary?.totalSavingsMinor ?? 0;

  /// Total accumulated savings across all periods (previous + current)
  /// plus direct savings transfers from projects.
  int get accumulatedSavingsMinor =>
      previousPeriodsSavingsMinor +
      currentPeriodSavingsMinor +
      projectSavingsMinor;

  /// Money currently available for spending in the active period:
  /// `Opening Balance + Income - Expenses - Savings`.
  int get availableBalanceMinor => activeSummary?.availableBalanceMinor ?? 0;

  /// Total Funds = Available Balance + Accumulated Savings.
  /// Recording a savings transaction transfers funds from Available Balance
  /// to Accumulated Savings without changing Total Funds.
  int get totalFundsMinor => availableBalanceMinor + accumulatedSavingsMinor;

  @override
  List<Object?> get props => <Object?>[
    activePeriod,
    activeSummary,
    previousPeriodsSavingsMinor,
    projectSavingsMinor,
    allSummaries,
  ];
}
