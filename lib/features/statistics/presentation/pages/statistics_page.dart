import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/services/finance_statistics.dart';
import '../../../../domain/services/transaction_stats.dart';
import '../../../common/widgets/empty_state.dart';
import '../../../common/widgets/ledger_section.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../cubit/statistics_cubit.dart';
import '../cubit/statistics_state.dart';

/// Statistics & reports with elevated cards, income vs. expense bar chart,
/// donut category breakdown, period comparison, daily average, and savings.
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
          final byCategory = TransactionStats.expenseByCategory(
            state.transactions,
            state.categories,
          );
          final comparison = state.comparison;
          final income = AppTheme.incomeOf(context);
          final coral = theme.colorScheme.error;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
            children: <Widget>[
              DropdownButtonFormField<int>(
                initialValue: state.selectedPeriodId,
                decoration: InputDecoration(
                  labelText: l10n.transactionsFilterPeriod,
                  prefixIcon: const Icon(Icons.calendar_today_outlined, size: 19),
                ),
                items: <DropdownMenuItem<int>>[
                  for (final p in state.periods)
                    DropdownMenuItem<int>(value: p.id, child: Text(p.name)),
                ],
                onChanged: (int? value) {
                  if (value != null) {
                    context.read<StatisticsCubit>().selectPeriod(value);
                  }
                },
              ),
              const SizedBox(height: 12),
              SegmentedButton<TimeGranularity>(
                showSelectedIcon: false,
                segments: <ButtonSegment<TimeGranularity>>[
                  ButtonSegment<TimeGranularity>(
                    value: TimeGranularity.daily,
                    label: Text(l10n.statisticsDaily),
                  ),
                  ButtonSegment<TimeGranularity>(
                    value: TimeGranularity.weekly,
                    label: Text(l10n.statisticsWeekly),
                  ),
                  ButtonSegment<TimeGranularity>(
                    value: TimeGranularity.monthly,
                    label: Text(l10n.statisticsMonthly),
                  ),
                  ButtonSegment<TimeGranularity>(
                    value: TimeGranularity.yearly,
                    label: Text(l10n.statisticsYearly),
                  ),
                ],
                selected: <TimeGranularity>{state.granularity},
                onSelectionChanged: (Set<TimeGranularity> selected) {
                  context.read<StatisticsCubit>().setGranularity(
                    selected.first,
                  );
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
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  decoration: AppTheme.cardDecoration(context),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: _StatFigure(
                          label: l10n.periodIncome,
                          minor: summary.totalIncomeMinor,
                          currencyCode: currencyCode,
                          color: income,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: theme.dividerColor,
                      ),
                      Expanded(
                        child: _StatFigure(
                          label: l10n.periodExpense,
                          minor: summary.totalExpenseMinor,
                          currencyCode: currencyCode,
                          color: coral,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: theme.dividerColor,
                      ),
                      Expanded(
                        child: _StatFigure(
                          label: l10n.periodNet,
                          minor: summary.netMinor,
                          currencyCode: currencyCode,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                LedgerSection(
                  title: l10n.statisticsIncomeVsExpense,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _LegendDot(color: income, label: l10n.periodIncome),
                      const SizedBox(width: 12),
                      _LegendDot(color: coral, label: l10n.periodExpense),
                    ],
                  ),
                  child: SizedBox(
                    height: 210,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: buckets.length * 56.0 < 310
                            ? 310
                            : buckets.length * 56.0,
                        child: _IncomeExpenseChart(
                          buckets: buckets,
                          currencyCode: currencyCode,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (byCategory.isNotEmpty) ...<Widget>[
                  LedgerSection(
                    title: l10n.statisticsTopCategories,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SizedBox(
                          height: 196,
                          child: PieChart(
                            PieChartData(
                              centerSpaceRadius: 42,
                              sectionsSpace: 3,
                              sections: <PieChartSectionData>[
                                for (final entry in byCategory) ...<PieChartSectionData>[
                                  (() {
                                    final sliceColor = AppTheme.categoryColorOf(
                                      context,
                                      entry.category.color,
                                    );
                                    return PieChartSectionData(
                                      value: Money.toMajor(entry.totalMinor),
                                      color: sliceColor,
                                      radius: 44,
                                      title: entry.share >= 0.08
                                          ? '${(entry.share * 100).round()}%'
                                          : '',
                                      titleStyle: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: _pieLabelColor(
                                              context,
                                              sliceColor,
                                            ),
                                            fontWeight: FontWeight.w700,
                                          ),
                                    );
                                  })(),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        for (var i = 0; i < byCategory.length; i++) ...<Widget>[
                          _CategoryBreakdownItem(
                            entry: byCategory[i],
                            currencyCode: currencyCode,
                          ),
                          if (i < byCategory.length - 1)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Divider(
                                height: 1,
                                color: theme.dividerColor.withValues(
                                  alpha: 0.65,
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                LedgerSection(
                  title: l10n.statisticsCompareTitle,
                  child: comparison == null
                      ? Text(
                          l10n.statisticsNoPrevious,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            _ComparisonRow(
                              label: l10n.periodIncome,
                              currentMinor: comparison.current.totalIncomeMinor,
                              deltaMinor: comparison.incomeDeltaMinor,
                              changeRatio: comparison.incomeChangeRatio,
                              currencyCode: currencyCode,
                            ),
                            _ComparisonRow(
                              label: l10n.periodExpense,
                              currentMinor:
                                  comparison.current.totalExpenseMinor,
                              deltaMinor: comparison.expenseDeltaMinor,
                              changeRatio: comparison.expenseChangeRatio,
                              currencyCode: currencyCode,
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 6),
                              child: Divider(height: 1),
                            ),
                            _ComparisonRow(
                              label: l10n.periodNet,
                              currentMinor: comparison.current.netMinor,
                              deltaMinor: comparison.netDeltaMinor,
                              changeRatio: null,
                              currencyCode: currencyCode,
                              bold: true,
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 20),
                LedgerSection(
                  title: l10n.statisticsAverageDaily,
                  child: Text(
                    Money.format(
                      averageDaily.round(),
                      currencyCode: currencyCode,
                    ),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: coral,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                LedgerSection(
                  title: l10n.statisticsTotalSavings,
                  child: state.totalSavedMinor > 0
                      ? Text(
                          Money.format(
                            state.totalSavedMinor,
                            currencyCode: currencyCode,
                          ),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: income,
                            fontWeight: FontWeight.w800,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        )
                      : Text(
                          l10n.statisticsNoSavings,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _CategoryBreakdownItem extends StatelessWidget {
  const _CategoryBreakdownItem({
    required this.entry,
    required this.currencyCode,
  });

  final CategoryExpense entry;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = AppTheme.categoryColorOf(context, entry.category.color);
    final softColor = AppTheme.categorySoftOf(context, entry.category.color);
    final percent = (entry.share * 100).round();
    return Row(
      children: <Widget>[
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: softColor,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            CategoryIcons.fromName(entry.category.icon),
            color: color,
            size: 19,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      entry.category.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    Money.format(
                      entry.totalMinor,
                      currencyCode: currencyCode,
                    ),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$percent%',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: entry.share.clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One figure of the summary card row: label above the amount.
class _StatFigure extends StatelessWidget {
  const _StatFigure({
    required this.label,
    required this.minor,
    required this.currencyCode,
    required this.color,
  });

  final String label;
  final int minor;
  final String currencyCode;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            Money.format(minor, currencyCode: currencyCode),
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

Color _pieLabelColor(BuildContext context, Color slice) {
  return slice.computeLuminance() > 0.36 ? AppTheme.primaryText : Colors.white;
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _IncomeExpenseChart extends StatelessWidget {
  const _IncomeExpenseChart({
    required this.buckets,
    required this.currencyCode,
  });

  final List<TimeBucket> buckets;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final income = AppTheme.incomeOf(context);
    final coral = theme.colorScheme.error;
    final maxMajor = buckets.fold<double>(
      0,
      (double prev, TimeBucket b) => math.max(
        prev,
        math.max(Money.toMajor(b.incomeMinor), Money.toMajor(b.expenseMinor)),
      ),
    );
    final maxY = maxMajor <= 0 ? 10.0 : maxMajor * 1.22;
    final interval = maxY / 3;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: BarChart(
        BarChartData(
          maxY: maxY,
          barGroups: <BarChartGroupData>[
            for (var i = 0; i < buckets.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 4,
                barRods: <BarChartRodData>[
                  BarChartRodData(
                    toY: Money.toMajor(buckets[i].incomeMinor),
                    color: income,
                    width: 11,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(5),
                    ),
                  ),
                  BarChartRodData(
                    toY: Money.toMajor(buckets[i].expenseMinor),
                    color: coral,
                    width: 11,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(5),
                    ),
                  ),
                ],
              ),
          ],
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (double value, TitleMeta meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= buckets.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      buckets[index].label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: interval > 0 ? interval : 1,
            getDrawingHorizontalLine: (double value) => FlLine(
              color: theme.dividerColor.withValues(alpha: 0.65),
              strokeWidth: 1,
              dashArray: const <int>[4, 4],
            ),
          ),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => theme.colorScheme.inverseSurface,
              tooltipBorderRadius: BorderRadius.circular(10),
              tooltipPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              getTooltipItem:
                  (
                    BarChartGroupData group,
                    int groupIndex,
                    BarChartRodData rod,
                    int rodIndex,
                  ) {
                    final bucket = buckets[groupIndex];
                    final amount = rodIndex == 0
                        ? bucket.incomeMinor
                        : bucket.expenseMinor;
                    return BarTooltipItem(
                      Money.format(amount, currencyCode: currencyCode),
                      TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onInverseSurface,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    );
                  },
            ),
          ),
        ),
      ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({
    required this.label,
    required this.currentMinor,
    required this.deltaMinor,
    required this.changeRatio,
    required this.currencyCode,
    this.bold = false,
  });

  final String label;
  final int currentMinor;
  final int deltaMinor;
  final double? changeRatio;
  final String currencyCode;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = bold
        ? theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700)
        : theme.textTheme.bodyMedium;
    final deltaSign = deltaMinor > 0 ? '+' : '';
    final deltaText = changeRatio == null
        ? '$deltaSign${Money.format(deltaMinor, currencyCode: currencyCode)}'
        : '$deltaSign${Money.format(deltaMinor, currencyCode: currencyCode)} '
              '($deltaSign${(changeRatio! * 100).round()}%)';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Expanded(child: Text(label, style: style)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                Money.format(currentMinor, currencyCode: currencyCode),
                style: style?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
              Text(
                deltaText,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
