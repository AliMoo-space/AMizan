import 'package:amizan/l10n/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../domain/services/finance_statistics.dart';
import '../../../../domain/services/transaction_stats.dart';
import '../../../common/widgets/empty_state.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../cubit/statistics_cubit.dart';
import '../cubit/statistics_state.dart';
import '../widgets/statistics_category_breakdown.dart';
import '../widgets/statistics_comparison_card.dart';
import '../widgets/statistics_hero_summary.dart';
import '../widgets/statistics_highlight_cards.dart';
import '../widgets/statistics_income_expense_chart.dart';

/// Statistics & reports with calm, softly colored summary cards, income vs.
/// expense bar chart, interactive donut category breakdown, period comparison,
/// daily average, and savings highlights.
class StatisticsPage extends StatelessWidget {
  const StatisticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.statisticsTitle)),
      body: BlocBuilder<StatisticsCubit, StatisticsState>(
        builder: (BuildContext context, StatisticsState state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.periods.isEmpty || state.selectedPeriod == null) {
            return EmptyState(
              icon: Icons.bar_chart_outlined,
              title: l10n.statisticsEmptyTitle,
              body: l10n.statisticsEmptyBody,
            );
          }
          final period = state.selectedPeriod!;
          final summary = state.summary;
          final now = DateTime.now();
          final end = period.endDate ?? now;
          final effectiveEnd = end.isAfter(now) ? now : end;
          final buckets = FinanceStatistics.bucketTransactions(
            transactions: state.transactions,
            start: period.startDate,
            end: effectiveEnd,
            granularity: state.granularity,
            locale: locale,
          );
          final averageDaily = FinanceStatistics.averageDailyExpense(
            transactions: state.transactions,
            start: period.startDate,
            end: effectiveEnd,
          );
          final elapsedDays =
              AppDates.daysBetween(
                    AppDates.startOfDay(period.startDate),
                    AppDates.startOfDay(effectiveEnd),
                  ) +
                  1;
          final safeDailyAllowanceMinor =
              period.isActive && summary != null && period.endDate != null
                  ? TransactionStats.dailySpendingSummary(
                      periodTransactions: state.transactions,
                      categories: state.categories,
                      day: AppDates.startOfDay(now),
                      activePeriod: period,
                      availableBalanceMinor: summary.availableBalanceMinor,
                      today: AppDates.startOfDay(now),
                    ).safeDailyAllowanceMinor
                  : null;
          final byCategory = TransactionStats.expenseByCategory(
            state.transactions,
            state.categories,
          );
          final comparison = state.comparison;

          return RefreshIndicator(
            onRefresh: () => context.read<StatisticsCubit>().refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
              children: <Widget>[
                DropdownButtonFormField<int>(
                  initialValue: state.selectedPeriodId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.transactionsFilterPeriod,
                    fillColor: theme.colorScheme.surface,
                    prefixIcon: Icon(
                      Icons.calendar_today_outlined,
                      size: 19,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  items: <DropdownMenuItem<int>>[
                    for (final p in state.periods)
                      DropdownMenuItem<int>(
                        value: p.id,
                        child: Text(
                          p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (int? value) {
                    if (value != null) {
                      context.read<StatisticsCubit>().selectPeriod(value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                _GranularityPillBar(
                  selected: state.granularity,
                  onSelected: (TimeGranularity granularity) {
                    context.read<StatisticsCubit>().setGranularity(granularity);
                  },
                ),
                const SizedBox(height: 16),
                if (summary == null || state.transactions.isEmpty)
                  EmptyState(
                    icon: Icons.bar_chart_outlined,
                    title: l10n.statisticsNoTransactions,
                    body: l10n.statisticsEmptyBody,
                  )
                else ...<Widget>[
                  StatisticsHeroSummary(
                    summary: summary,
                    currencyCode: currencyCode,
                  ),
                  const SizedBox(height: 18),
                  StatisticsIncomeExpenseSection(
                    buckets: buckets,
                    currencyCode: currencyCode,
                  ),
                  const SizedBox(height: 18),
                  if (byCategory.isNotEmpty) ...<Widget>[
                    StatisticsCategoryBreakdownSection(
                      entries: byCategory,
                      currencyCode: currencyCode,
                    ),
                    const SizedBox(height: 18),
                  ],
                  StatisticsComparisonSection(
                    comparison: comparison,
                    currencyCode: currencyCode,
                  ),
                  const SizedBox(height: 18),
                  StatisticsHighlightCards(
                    averageDailyMinor: averageDaily.round(),
                    totalSavedMinor: state.totalSavedMinor,
                    currencyCode: currencyCode,
                    elapsedDays: elapsedDays > 0 ? elapsedDays : 1,
                    safeDailyAllowanceMinor: safeDailyAllowanceMinor,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Clean, soft pill switcher for selecting chart time granularity.
class _GranularityPillBar extends StatelessWidget {
  const _GranularityPillBar({
    required this.selected,
    required this.onSelected,
  });

  final TimeGranularity selected;
  final ValueChanged<TimeGranularity> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final items = <(TimeGranularity, String)>[
      (TimeGranularity.daily, l10n.statisticsDaily),
      (TimeGranularity.weekly, l10n.statisticsWeekly),
      (TimeGranularity.monthly, l10n.statisticsMonthly),
      (TimeGranularity.yearly, l10n.statisticsYearly),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: AppTheme.cardDecoration(context, radius: 14),
      child: Row(
        children: <Widget>[
          for (final (granularity, label) in items)
            Expanded(
              child: _GranularitySegment(
                label: label,
                isSelected: selected == granularity,
                onTap: () => onSelected(granularity),
              ),
            ),
        ],
      ),
    );
  }
}

class _GranularitySegment extends StatelessWidget {
  const _GranularitySegment({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? theme.colorScheme.primaryContainer
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
