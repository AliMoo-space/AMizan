import 'package:amizan/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/services/finance_statistics.dart';
import 'statistics_palette.dart';

/// Calm period-over-period comparison section with soft pastel icon badges and
/// quiet semantic trend pills (sage green for favorable changes, dusty coral
/// for unfavorable changes).
class StatisticsComparisonSection extends StatelessWidget {
  const StatisticsComparisonSection({
    super.key,
    required this.comparison,
    required this.currencyCode,
  });

  final PeriodComparison? comparison;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final indigo = StatisticsPalette.indigoAccent(context);

    return ColorfulStatsSection(
      title: l10n.statisticsCompareTitle,
      icon: Icons.compare_arrows_rounded,
      accentColor: indigo,
      child: comparison == null
          ? Text(
              l10n.statisticsNoPrevious,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          : Column(
              children: <Widget>[
                _ComparisonMetricTile(
                  label: l10n.periodIncome,
                  icon: Icons.south_west_rounded,
                  accentColor: StatisticsPalette.incomeAccent(context),
                  currentMinor: comparison!.current.totalIncomeMinor,
                  deltaMinor: comparison!.incomeDeltaMinor,
                  changeRatio: comparison!.incomeChangeRatio,
                  higherIsBetter: true,
                  currencyCode: currencyCode,
                ),
                const SizedBox(height: 8),
                _ComparisonMetricTile(
                  label: l10n.periodExpense,
                  icon: Icons.north_east_rounded,
                  accentColor: StatisticsPalette.expenseAccent(context),
                  currentMinor: comparison!.current.totalExpenseMinor,
                  deltaMinor: comparison!.expenseDeltaMinor,
                  changeRatio: comparison!.expenseChangeRatio,
                  higherIsBetter: false,
                  currencyCode: currencyCode,
                ),
                const SizedBox(height: 8),
                _ComparisonMetricTile(
                  label: l10n.periodNet,
                  icon: Icons.account_balance_wallet_outlined,
                  accentColor: StatisticsPalette.sapphireAccent(context),
                  currentMinor: comparison!.current.netMinor,
                  deltaMinor: comparison!.netDeltaMinor,
                  changeRatio: null,
                  higherIsBetter: true,
                  currencyCode: currencyCode,
                  highlighted: true,
                ),
              ],
            ),
    );
  }
}

class _ComparisonMetricTile extends StatelessWidget {
  const _ComparisonMetricTile({
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.currentMinor,
    required this.deltaMinor,
    required this.changeRatio,
    required this.higherIsBetter,
    required this.currencyCode,
    this.highlighted = false,
  });

  final String label;
  final IconData icon;
  final Color accentColor;
  final int currentMinor;
  final int deltaMinor;
  final double? changeRatio;
  final bool higherIsBetter;
  final String currencyCode;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final deltaSign = deltaMinor > 0 ? '+' : '';
    final deltaText = changeRatio == null
        ? '$deltaSign${Money.format(deltaMinor, currencyCode: currencyCode)}'
        : '$deltaSign${Money.format(deltaMinor, currencyCode: currencyCode)} '
            '($deltaSign${(changeRatio! * 100).round()}%)';

    final bool? favorable = deltaMinor == 0
        ? null
        : (higherIsBetter ? deltaMinor > 0 : deltaMinor < 0);
    final Color pillBg;
    final Color pillText;
    final IconData trendIcon;

    if (favorable == null) {
      pillBg = theme.colorScheme.surfaceContainerHighest;
      pillText = theme.colorScheme.onSurfaceVariant;
      trendIcon = Icons.trending_flat_rounded;
    } else if (favorable) {
      pillBg = StatisticsPalette.incomeSoft(context);
      pillText = StatisticsPalette.incomeText(context);
      trendIcon = deltaMinor > 0
          ? Icons.trending_up_rounded
          : Icons.trending_down_rounded;
    } else {
      pillBg = StatisticsPalette.expenseSoft(context);
      pillText = StatisticsPalette.expenseText(context);
      trendIcon = deltaMinor > 0
          ? Icons.trending_up_rounded
          : Icons.trending_down_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: accentColor.withValues(
          alpha:
              highlighted ? (isDark ? 0.11 : 0.065) : (isDark ? 0.06 : 0.035),
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accentColor.withValues(
            alpha:
                highlighted ? (isDark ? 0.22 : 0.18) : (isDark ? 0.12 : 0.10),
          ),
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: isDark ? 0.18 : 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: accentColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (highlighted
                      ? theme.textTheme.titleSmall
                      : theme.textTheme.bodyMedium)
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      Money.format(currentMinor, currencyCode: currencyCode),
                      textDirection: TextDirection.ltr,
                      style: (highlighted
                              ? theme.textTheme.titleSmall
                              : theme.textTheme.bodyMedium)
                          ?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: pillBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(trendIcon, size: 12, color: pillText),
                          const SizedBox(width: 4),
                          Text(
                            deltaText,
                            textDirection: TextDirection.ltr,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: pillText,
                              fontWeight: FontWeight.w600,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
