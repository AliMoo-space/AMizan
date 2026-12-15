import 'package:equatable/equatable.dart';

import '../services/period_rules.dart';
import 'financial_period.dart';

/// Opening balance, income, expenses, savings and available balance of one
/// financial period.
///
/// All amounts are minor units.
/// - [openingBalanceMinor] is this period's user-defined starting balance
///   (independent of any monthly salary/budget setting).
/// - [totalSavingsMinor] is the sum of explicit savings transactions recorded
///   in this period; savings are excluded from [totalExpenseMinor].
/// - [availableBalanceMinor] is strictly:
///   `openingBalanceMinor + totalIncomeMinor - totalExpenseMinor - totalSavingsMinor`.
class PeriodSummary extends Equatable {
  const PeriodSummary({
    required this.period,
    required this.totalIncomeMinor,
    required this.totalExpenseMinor,
    this.totalSavingsMinor = 0,
    required this.transactionCount,
  });

  final FinancialPeriod period;
  final int totalIncomeMinor;
  final int totalExpenseMinor;
  final int totalSavingsMinor;
  final int transactionCount;

  /// This period's user-defined opening balance.
  int get openingBalanceMinor => period.openingBalanceMinor;

  /// Optional historical/reference budget stored on this period (never added
  /// to [availableBalanceMinor]).
  int get budgetMinor => period.budgetMinor;

  /// Income minus expenses for this period only.
  int get netMinor => totalIncomeMinor - totalExpenseMinor;

  /// Money currently available for spending in this period:
  /// `Opening Balance + Income - Expenses - Savings`.
  int get availableBalanceMinor => PeriodRules.availableBalanceMinor(
    openingBalanceMinor: period.openingBalanceMinor,
    totalIncomeMinor: totalIncomeMinor,
    totalExpenseMinor: totalExpenseMinor,
    totalSavingsMinor: totalSavingsMinor,
  );

  /// Alias kept for existing callers; equals [availableBalanceMinor].
  int get remainingBudgetMinor => availableBalanceMinor;

  /// Remaining available balance at the end of the period (or right now
  /// while active).
  int get closingBalanceMinor => availableBalanceMinor;

  /// Automatic savings earned when this period closed: any positive remaining
  /// balance automatically transfers to accumulated savings once closed.
  /// Always 0 while the period is still active (the money is still spendable
  /// in [availableBalanceMinor]).
  int get autoSavingsMinor => period.isActive
      ? 0
      : PeriodRules.autoSavingsOnCloseMinor(availableBalanceMinor);

  /// Total savings contributed by this period: any legacy explicit savings
  /// transactions plus [autoSavingsMinor] once closed.
  int get effectiveSavingsMinor => totalSavingsMinor + autoSavingsMinor;

  @override
  List<Object?> get props => <Object?>[
    period,
    totalIncomeMinor,
    totalExpenseMinor,
    totalSavingsMinor,
    transactionCount,
  ];
}
