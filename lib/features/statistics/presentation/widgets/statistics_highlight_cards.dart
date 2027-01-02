import 'package:amizan/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/money.dart';
import 'statistics_palette.dart';

/// Softly tinted side-by-side highlight cards for Average Daily Spending
/// (warm sand-amber) and Total Savings (calm seafoam-teal).
class StatisticsHighlightCards extends StatelessWidget {
  const StatisticsHighlightCards({
    super.key,
    required this.averageDailyMinor,
    required this.totalSavedMinor,
    required this.currencyCode,
    this.elapsedDays,
    this.safeDailyAllowanceMinor,
  });

  final int averageDailyMinor;
  final int totalSavedMinor;
  final String currencyCode;
  final int? elapsedDays;
  final int? safeDailyAllowanceMinor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final amberText = StatisticsPalette.amberText(context);
    final tealText = StatisticsPalette.tealText(context);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _HighlightTile(
              title: l10n.statisticsAverageDaily,
              icon: Icons.today_outlined,
              surfaceColor: StatisticsPalette.amberSurface(context),
              iconBgColor: StatisticsPalette.amberSoft(context),
              iconColor: StatisticsPalette.amberAccent(context),
              borderColor: StatisticsPalette.amberBorder(context),
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      Money.format(
                        averageDailyMinor,
                        currencyCode: currencyCode,
                      ),
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: amberText,
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                  if (elapsedDays != null && elapsedDays! > 0) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      l10n.statisticsAverageDailyDays(elapsedDays!),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (safeDailyAllowanceMinor != null) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      l10n.dailySpendingSafeLimitShort(
                        Money.format(
                          safeDailyAllowanceMinor!,
                          currencyCode: currencyCode,
                        ),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: amberText.withValues(alpha: 0.90),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _HighlightTile(
              title: l10n.statisticsTotalSavings,
              icon: Icons.savings_outlined,
              surfaceColor: StatisticsPalette.tealSurface(context),
              iconBgColor: StatisticsPalette.tealSoft(context),
              iconColor: StatisticsPalette.tealAccent(context),
              borderColor: StatisticsPalette.tealBorder(context),
              content: totalSavedMinor > 0
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        Money.format(
                          totalSavedMinor,
                          currencyCode: currencyCode,
                        ),
                        textDirection: TextDirection.ltr,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: tealText,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    )
                  : Text(
                      l10n.statisticsNoSavings,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HighlightTile extends StatelessWidget {
  const _HighlightTile({
    required this.title,
    required this.icon,
    required this.surfaceColor,
    required this.iconBgColor,
    required this.iconColor,
    required this.borderColor,
    required this.content,
  });

  final String title;
  final IconData icon;
  final Color surfaceColor;
  final Color iconBgColor;
  final Color iconColor;
  final Color borderColor;
  final Widget content;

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
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          content,
        ],
      ),
    );
  }
}
