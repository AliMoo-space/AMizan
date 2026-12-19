import 'dart:math' as math;

import 'package:amizan/l10n/app_localizations.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/services/finance_statistics.dart';
import 'statistics_palette.dart';

/// Calm Income vs. Expense grouped bar chart with soft sage & dusty coral
/// bars, quiet tracks, and simple tinted legend chips.
class StatisticsIncomeExpenseSection extends StatelessWidget {
  const StatisticsIncomeExpenseSection({
    super.key,
    required this.buckets,
    required this.currencyCode,
  });

  final List<TimeBucket> buckets;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return ColorfulStatsSection(
      title: l10n.statisticsIncomeVsExpense,
      icon: Icons.bar_chart_rounded,
      accentColor: StatisticsPalette.sapphireAccent(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              _LegendChip(
                dotColor: StatisticsPalette.incomeAccent(context),
                bgColor: StatisticsPalette.incomeSoft(context),
                textColor: StatisticsPalette.incomeText(context),
                label: l10n.periodIncome,
              ),
              _LegendChip(
                dotColor: StatisticsPalette.expenseAccent(context),
                bgColor: StatisticsPalette.expenseSoft(context),
                textColor: StatisticsPalette.expenseText(context),
                label: l10n.periodExpense,
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 206,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width:
                    buckets.length * 56.0 < 310 ? 310 : buckets.length * 56.0,
                child: _IncomeExpenseBarChart(
                  buckets: buckets,
                  currencyCode: currencyCode,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({
    required this.dotColor,
    required this.bgColor,
    required this.textColor,
    required this.label,
  });

  final Color dotColor;
  final Color bgColor;
  final Color textColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _IncomeExpenseBarChart extends StatelessWidget {
  const _IncomeExpenseBarChart({
    required this.buckets,
    required this.currencyCode,
  });

  final List<TimeBucket> buckets;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final incomeColor = StatisticsPalette.incomeAccent(context);
    final expenseColor = StatisticsPalette.expenseAccent(context);
    final trackColor = theme.colorScheme.surfaceContainerHighest.withValues(
      alpha: 0.55,
    );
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
                    color: incomeColor,
                    width: 11,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(5),
                    ),
                    backDrawRodData: BackgroundBarChartRodData(
                      show: true,
                      toY: maxY,
                      color: trackColor,
                    ),
                  ),
                  BarChartRodData(
                    toY: Money.toMajor(buckets[i].expenseMinor),
                    color: expenseColor,
                    width: 11,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(5),
                    ),
                    backDrawRodData: BackgroundBarChartRodData(
                      show: true,
                      toY: maxY,
                      color: trackColor,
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
                        fontWeight: FontWeight.w500,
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
              color: theme.dividerColor.withValues(alpha: 0.55),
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
              getTooltipItem: (
                BarChartGroupData group,
                int groupIndex,
                BarChartRodData rod,
                int rodIndex,
              ) {
                final bucket = buckets[groupIndex];
                final isIncome = rodIndex == 0;
                final amount =
                    isIncome ? bucket.incomeMinor : bucket.expenseMinor;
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
