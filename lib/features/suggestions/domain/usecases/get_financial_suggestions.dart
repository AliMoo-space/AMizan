import '../../../../core/utils/app_dates.dart';
import '../../../../domain/entities/recurring_transaction.dart';
import '../../../../domain/entities/savings_goal.dart';
import '../../../../domain/entities/transaction.dart';
import '../../../../domain/services/period_rules.dart';
import '../../../../domain/services/transaction_stats.dart';
import '../entities/financial_suggestion.dart';
import '../entities/suggestions_snapshot.dart';
import '../repo/suggestions_repository.dart';

/// Pure offline rule engine that analyzes the active period, category shares,
/// daily spending pace, period-over-period trends, recurring commitments, and
/// savings goals to produce concrete, actionable recommendations.
class GetFinancialSuggestions {
  const GetFinancialSuggestions(this._repository);

  final SuggestionsRepository _repository;

  Future<SuggestionsReport> call({DateTime? now}) async {
    final snapshot = await _repository.getSnapshot();
    return evaluate(snapshot, now: now);
  }

  /// Pure deterministic evaluation helper for unit testing every rule without
  /// touching storage or system clocks.
  static SuggestionsReport evaluate(
    SuggestionsSnapshot snapshot, {
    DateTime? now,
  }) {
    final today = AppDates.startOfDay(now ?? DateTime.now());
    final activeSummary = snapshot.activeSummary;

    if (activeSummary == null) {
      return const SuggestionsReport(
        healthTier: FinancialHealthTier.gettingStarted,
        healthScore: 0,
        suggestions: <FinancialSuggestion>[
          FinancialSuggestion(
            id: 'onboarding_start_tracking',
            kind: SuggestionKind.onboardingStartTracking,
            priority: SuggestionPriority.info,
            category: SuggestionCategory.planning,
            actionType: SuggestionActionType.addTransaction,
          ),
        ],
      );
    }

    final activePeriod = activeSummary.period;
    final txs = snapshot.activeTransactions;
    final expenseTxs = txs
        .where((Transaction t) => t.type == TransactionType.expense)
        .toList();

    final dailySummary = TransactionStats.dailySpendingSummary(
      periodTransactions: txs,
      categories: snapshot.categories,
      day: today,
      activePeriod: activePeriod,
      availableBalanceMinor: activeSummary.availableBalanceMinor,
      today: today,
    );

    final safeDaily = dailySummary.safeDailyAllowanceMinor;
    final avgDaily = dailySummary.averageDailyExpenseMinor;
    final remainingDays = dailySummary.remainingDaysInPeriod;

    // Projected balance at the end of the cycle based on current daily average.
    final int? projectedEndBalanceMinor = remainingDays == null
        ? null
        : activeSummary.availableBalanceMinor -
            (avgDaily * (remainingDays > 1 ? remainingDays - 1 : 0));

    final suggestions = <FinancialSuggestion>[];
    var potentialMonthlySavings = 0;

    // 1. Cycle end alert / approaching end (within 3 days or overdue)
    if (activePeriod.endDate != null) {
      final endDay = AppDates.startOfDay(activePeriod.endDate!);
      final daysUntilEnd = AppDates.daysBetween(today, endDay);
      if (PeriodRules.isAtOrPastScheduledEnd(
            activePeriod: activePeriod,
            today: today,
          ) ||
          (daysUntilEnd > 0 && daysUntilEnd <= 3)) {
        suggestions.add(
          FinancialSuggestion(
            id: 'cycle_ending_soon',
            kind: SuggestionKind.cycleEndingSoon,
            priority: daysUntilEnd <= 0
                ? SuggestionPriority.high
                : SuggestionPriority.medium,
            category: SuggestionCategory.planning,
            actionType: SuggestionActionType.openPeriodEndDecision,
            primaryAmountMinor: activeSummary.availableBalanceMinor,
            daysCount: daysUntilEnd,
            subjectName: activePeriod.name,
          ),
        );
      }
    }

    // Sparse data onboarding mode (< 2 expenses recorded in this cycle)
    if (expenseTxs.length < 2) {
      suggestions.add(
        FinancialSuggestion(
          id: 'onboarding_start_tracking',
          kind: SuggestionKind.onboardingStartTracking,
          priority: SuggestionPriority.info,
          category: SuggestionCategory.planning,
          actionType: SuggestionActionType.addTransaction,
          daysCount: expenseTxs.length,
        ),
      );
      if (snapshot.savingsGoals.isEmpty &&
          activeSummary.availableBalanceMinor > 0) {
        final suggestedSetAside = (activeSummary.availableBalanceMinor * 0.15)
            .round();
        suggestions.add(
          FinancialSuggestion(
            id: 'onboarding_set_savings_goal',
            kind: SuggestionKind.onboardingSetSavingsGoal,
            priority: SuggestionPriority.positive,
            category: SuggestionCategory.saving,
            actionType: SuggestionActionType.openSavingsGoals,
            primaryAmountMinor: suggestedSetAside,
          ),
        );
        potentialMonthlySavings = suggestedSetAside;
      }
      return SuggestionsReport(
        healthTier: FinancialHealthTier.gettingStarted,
        healthScore: 0,
        activePeriodName: activePeriod.name,
        safeDailyAllowanceMinor: safeDaily,
        averageDailyExpenseMinor: avgDaily,
        projectedEndBalanceMinor: projectedEndBalanceMinor,
        potentialMonthlySavingsMinor: potentialMonthlySavings,
        expenseTransactionCount: expenseTxs.length,
        suggestions: _sortByPriority(suggestions),
      );
    }

    // 2. Today's daily pace vs safe daily allowance
    if (safeDaily != null) {
      if (dailySummary.status == DailySpendingStatus.overLimit &&
          dailySummary.remainingAllowanceMinor != null) {
        suggestions.add(
          FinancialSuggestion(
            id: 'daily_pace_over_limit',
            kind: SuggestionKind.dailyPaceOverLimit,
            priority: SuggestionPriority.high,
            category: SuggestionCategory.spending,
            actionType: SuggestionActionType.openDailySpending,
            primaryAmountMinor: -dailySummary.remainingAllowanceMinor!,
            secondaryAmountMinor: safeDaily,
            daysCount: remainingDays,
          ),
        );
      } else if (avgDaily > 0 &&
          safeDaily > 0 &&
          avgDaily <= (safeDaily * 0.85).round() &&
          (projectedEndBalanceMinor ?? 0) > 0) {
        suggestions.add(
          FinancialSuggestion(
            id: 'daily_pace_healthy',
            kind: SuggestionKind.dailyPaceHealthy,
            priority: SuggestionPriority.positive,
            category: SuggestionCategory.spending,
            actionType: SuggestionActionType.openDailySpending,
            primaryAmountMinor: projectedEndBalanceMinor,
            secondaryAmountMinor: avgDaily,
            daysCount: remainingDays,
          ),
        );
      }
    }

    // 3. Cycle burn-rate warning (projected to run dry before cycle ends)
    if (remainingDays != null &&
        remainingDays > 2 &&
        avgDaily > 0 &&
        projectedEndBalanceMinor != null &&
        projectedEndBalanceMinor < 0) {
      final daysUntilZero = activeSummary.availableBalanceMinor <= 0
          ? 0
          : activeSummary.availableBalanceMinor ~/ avgDaily;
      suggestions.add(
        FinancialSuggestion(
          id: 'burn_rate_warning',
          kind: SuggestionKind.burnRateWarning,
          priority: SuggestionPriority.high,
          category: SuggestionCategory.planning,
          actionType: SuggestionActionType.openDailySpending,
          primaryAmountMinor: -projectedEndBalanceMinor,
          secondaryAmountMinor: safeDaily ?? avgDaily,
          daysCount: daysUntilZero,
        ),
      );
    }

    // 4. Top category concentration (>= 35% of period expenses)
    final byCategory = TransactionStats.expenseByCategory(
      txs,
      snapshot.categories,
    );
    var topCategoryShare = 0.0;
    if (byCategory.isNotEmpty) {
      final top = byCategory.first;
      topCategoryShare = top.share;
      final pct = (top.share * 100).round();
      if (pct >= 35 && top.totalMinor > 0) {
        // Concrete 15% trim recommendation
        final trimSaving = (top.totalMinor * 0.15).round();
        potentialMonthlySavings += trimSaving;
        suggestions.add(
          FinancialSuggestion(
            id: 'top_category_${top.category.id}',
            kind: SuggestionKind.topCategoryConcentration,
            priority: pct >= 50
                ? SuggestionPriority.high
                : SuggestionPriority.medium,
            category: SuggestionCategory.spending,
            actionType: SuggestionActionType.openTransactionsByCategory,
            primaryAmountMinor: trimSaving,
            secondaryAmountMinor: top.totalMinor,
            percentage: pct,
            subjectName: top.category.name,
            targetCategoryId: top.category.id,
            subjectColorArgb: top.category.color,
            subjectIconName: top.category.icon,
          ),
        );
      }
    }

    // 5. Period-over-period spending trend (compare daily burn rate cleanly)
    final previous = snapshot.previousSummary;
    if (previous != null && previous.totalExpenseMinor > 0) {
      final prevStart = AppDates.startOfDay(previous.period.startDate);
      final prevEnd = AppDates.startOfDay(previous.period.endDate ?? today);
      final prevDays = AppDates.daysBetween(prevStart, prevEnd) + 1;
      final prevDailyAvg = prevDays > 0
          ? previous.totalExpenseMinor / prevDays
          : previous.totalExpenseMinor.toDouble();
      if (prevDailyAvg > 0 && avgDaily > 0) {
        final deltaRatio = (avgDaily - prevDailyAvg) / prevDailyAvg;
        final deltaPct = (deltaRatio.abs() * 100).round();
        if (deltaRatio >= 0.20) {
          suggestions.add(
            FinancialSuggestion(
              id: 'period_expense_spike',
              kind: SuggestionKind.periodExpenseSpike,
              priority: SuggestionPriority.medium,
              category: SuggestionCategory.spending,
              actionType: SuggestionActionType.openStatistics,
              primaryAmountMinor: (avgDaily - prevDailyAvg).round(),
              secondaryAmountMinor: avgDaily,
              percentage: deltaPct,
              subjectName: previous.period.name,
            ),
          );
        } else if (deltaRatio <= -0.15) {
          suggestions.add(
            FinancialSuggestion(
              id: 'period_expense_drop',
              kind: SuggestionKind.periodExpenseDrop,
              priority: SuggestionPriority.positive,
              category: SuggestionCategory.spending,
              actionType: SuggestionActionType.openStatistics,
              primaryAmountMinor: (prevDailyAvg - avgDaily).round(),
              secondaryAmountMinor: avgDaily,
              percentage: deltaPct,
              subjectName: previous.period.name,
            ),
          );
        }
      }
    }

    // 6. Recurring fixed-expense load check
    final monthlyRecurringExpenseMinor = _estimateMonthlyRecurringExpense(
      snapshot.recurringRules,
    );
    final totalFundingMinor =
        activeSummary.openingBalanceMinor + activeSummary.totalIncomeMinor;
    if (monthlyRecurringExpenseMinor > 0 && totalFundingMinor > 0) {
      final recurringPct =
          ((monthlyRecurringExpenseMinor / totalFundingMinor) * 100).round();
      if (recurringPct >= 30) {
        suggestions.add(
          FinancialSuggestion(
            id: 'recurring_load_high',
            kind: SuggestionKind.recurringLoadHigh,
            priority: recurringPct >= 50
                ? SuggestionPriority.high
                : SuggestionPriority.medium,
            category: SuggestionCategory.planning,
            actionType: SuggestionActionType.openRecurring,
            primaryAmountMinor: monthlyRecurringExpenseMinor,
            percentage: recurringPct,
          ),
        );
      }
    }

    // 7. Savings opportunity (set aside surplus or start first goal)
    final activeGoals = snapshot.savingsGoals
        .where((SavingsGoal g) => !g.isCompleted)
        .toList();
    final surplusBase = projectedEndBalanceMinor ?? activeSummary.availableBalanceMinor;
    if (surplusBase > 0 && activeSummary.availableBalanceMinor > 0) {
      if (activeGoals.isNotEmpty) {
        final goal = activeGoals.first;
        final suggestedTransfer = (surplusBase * 0.20).round();
        final cappedTransfer = suggestedTransfer > goal.remainingMinor
            ? goal.remainingMinor
            : suggestedTransfer;
        if (cappedTransfer > 0) {
          potentialMonthlySavings += cappedTransfer;
          suggestions.add(
            FinancialSuggestion(
              id: 'surplus_savings_${goal.id}',
              kind: SuggestionKind.surplusSavingsOpportunity,
              priority: SuggestionPriority.positive,
              category: SuggestionCategory.saving,
              actionType: SuggestionActionType.openSavingsGoals,
              primaryAmountMinor: cappedTransfer,
              secondaryAmountMinor: goal.remainingMinor,
              subjectName: goal.name,
            ),
          );
        }
      } else {
        final suggestedGoalAmount = (surplusBase * 0.15).round();
        if (suggestedGoalAmount > 0) {
          potentialMonthlySavings += suggestedGoalAmount;
          suggestions.add(
            FinancialSuggestion(
              id: 'onboarding_set_savings_goal',
              kind: SuggestionKind.onboardingSetSavingsGoal,
              priority: SuggestionPriority.positive,
              category: SuggestionCategory.saving,
              actionType: SuggestionActionType.openSavingsGoals,
              primaryAmountMinor: suggestedGoalAmount,
            ),
          );
        }
      }
    }

    // Compute overall financial health score (15..100)
    var score = 76;
    if (safeDaily != null && safeDaily > 0) {
      if (avgDaily <= safeDaily * 0.85) {
        score += 12;
      } else if (avgDaily <= safeDaily) {
        score += 5;
      } else if (avgDaily > safeDaily * 1.25) {
        score -= 22;
      } else {
        score -= 12;
      }
    }
    if (activeSummary.availableBalanceMinor < 0) {
      score -= 24;
    } else if ((projectedEndBalanceMinor ?? 0) > 0) {
      score += 6;
    }
    if (topCategoryShare >= 0.50) {
      score -= 10;
    } else if (topCategoryShare >= 0.35) {
      score -= 5;
    } else if (topCategoryShare > 0) {
      score += 4;
    }
    if (activeSummary.totalSavingsMinor > 0 ||
        snapshot.savingsGoals.any((SavingsGoal g) => g.savedMinor > 0)) {
      score += 8;
    }
    score = score.clamp(15, 100);

    final tier = score >= 80
        ? FinancialHealthTier.excellent
        : score >= 65
            ? FinancialHealthTier.good
            : score >= 45
                ? FinancialHealthTier.caution
                : FinancialHealthTier.needsAttention;

    return SuggestionsReport(
      healthTier: tier,
      healthScore: score,
      activePeriodName: activePeriod.name,
      safeDailyAllowanceMinor: safeDaily,
      averageDailyExpenseMinor: avgDaily,
      projectedEndBalanceMinor: projectedEndBalanceMinor,
      potentialMonthlySavingsMinor: potentialMonthlySavings,
      expenseTransactionCount: expenseTxs.length,
      suggestions: _sortByPriority(suggestions),
    );
  }

  static int _estimateMonthlyRecurringExpense(
    List<RecurringTransaction> rules,
  ) {
    var total = 0;
    for (final rule in rules) {
      if (!rule.isActive || rule.type != TransactionType.expense) continue;
      final monthly = switch (rule.frequency) {
        RecurrenceFrequency.daily => rule.amountMinor * 30,
        RecurrenceFrequency.weekly => (rule.amountMinor * 4.33).round(),
        RecurrenceFrequency.monthly => rule.amountMinor,
        RecurrenceFrequency.yearly => (rule.amountMinor / 12).round(),
      };
      total += monthly;
    }
    return total;
  }

  static List<FinancialSuggestion> _sortByPriority(
    List<FinancialSuggestion> list,
  ) {
    int rank(SuggestionPriority p) => switch (p) {
      SuggestionPriority.high => 0,
      SuggestionPriority.medium => 1,
      SuggestionPriority.positive => 2,
      SuggestionPriority.info => 3,
    };
    final copy = List<FinancialSuggestion>.of(list);
    copy.sort((a, b) => rank(a.priority).compareTo(rank(b.priority)));
    return copy;
  }
}
