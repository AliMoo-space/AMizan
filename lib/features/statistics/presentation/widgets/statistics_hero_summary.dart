import 'package:amizan/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/period_summary.dart';
import 'statistics_palette.dart';

/// Calm, clean top summary block: a serene Sapphire hero card highlighting
/// Period Net with a subtle income-vs-expense balance bar, paired with two
/// softly tinted flat KPI cards for Income (sage) and Expense (dusty coral).
class StatisticsHeroSummary extends StatelessWidget {
  const StatisticsHeroSummary({
    super.key,
    required this.summary,
    required this.currencyCode,
  });

  final PeriodSummary summary;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final netPositive = summary.netMinor >= 0;
    final totalFlow = summary.totalIncomeMinor + summary.totalExpenseMinor;
    final incomeFlex = totalFlow <= 0
        ? 1
        : ((summary.totalIncomeMinor / totalFlow) * 1000).round().clamp(
              0,
              1000,
            );
    final expenseFlex = totalFlow <= 0 ? 1 : (1000 - incomeFlex);

    return Column(
      children: <Widget>[
        Container(
          width: double.infinity,
          decoration: AppTheme.heroCardDecoration(context, radius: 22),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.periodNet,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Icon(
                      netPositive
                          ? Icons.trending_up_rounded
                          : Icons.trending_down_rounded,
                      size: 16,
                      color: netPositive
                          ? const Color(0xFFA7E8CE)
                          : const Color(0xFFF6C2C9),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  Money.format(summary.netMinor, currencyCode: currencyCode),
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
              if (totalFlow > 0) ...<Widget>[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 6,
                    child: Row(
                      children: <Widget>[
                        if (incomeFlex > 0)
                          Expanded(
                            flex: incomeFlex,
                            child: Container(
                              color: const Color(0xFF6DD4AA),
                            ),
                          ),
                        if (incomeFlex > 0 && expenseFlex > 0)
                          const SizedBox(width: 3),
                        if (expenseFlex > 0)
                          Expanded(
                            flex: expenseFlex,
                            child: Container(
                              color: const Color(0xFFF29CA7),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: _FlowKpiCard(
                  label: l10n.periodIncome,
                  amount: Money.format(
                    summary.totalIncomeMinor,
                    currencyCode: currencyCode,
                  ),
                  icon: Icons.south_west_rounded,
                  surfaceColor: StatisticsPalette.incomeSurface(context),
                  iconBgColor: StatisticsPalette.incomeSoft(context),
                  iconColor: StatisticsPalette.incomeAccent(context),
                  borderColor: StatisticsPalette.incomeBorder(context),
                  textColor: StatisticsPalette.incomeText(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _FlowKpiCard(
                  label: l10n.periodExpense,
                  amount: Money.format(
                    summary.totalExpenseMinor,
                    currencyCode: currencyCode,
                  ),
                  icon: Icons.north_east_rounded,
                  surfaceColor: StatisticsPalette.expenseSurface(context),
                  iconBgColor: StatisticsPalette.expenseSoft(context),
                  iconColor: StatisticsPalette.expenseAccent(context),
                  borderColor: StatisticsPalette.expenseBorder(context),
                  textColor: StatisticsPalette.expenseText(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FlowKpiCard extends StatelessWidget {
  const _FlowKpiCard({
    required this.label,
    required this.amount,
    required this.icon,
    required this.surfaceColor,
    required this.iconBgColor,
    required this.iconColor,
    required this.borderColor,
    required this.textColor,
  });

  final String label;
  final String amount;
  final IconData icon;
  final Color surfaceColor;
  final Color iconBgColor;
  final Color iconColor;
  final Color borderColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 15, color: iconColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              amount,
              textDirection: TextDirection.ltr,
              style: theme.textTheme.titleMedium?.copyWith(
                color: textColor,
                fontWeight: FontWeight.w800,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
