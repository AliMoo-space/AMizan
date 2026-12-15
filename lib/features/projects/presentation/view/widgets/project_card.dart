import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/app_dates.dart';
import '../../../../../core/utils/money.dart';
import '../../../domain/entities/project_summary.dart';

/// Card representing one project cycle in the Projects list.
class ProjectCard extends StatelessWidget {
  const ProjectCard({
    super.key,
    required this.summary,
    required this.currencyCode,
    required this.onTap,
    this.onLongPress,
    this.isSelected = false,
  });

  final ProjectSummary summary;
  final String currencyCode;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final dateFmt = DateFormat.yMMMd(locale);
    final project = summary.project;
    final daysRunning =
        (AppDates.daysBetween(
          project.startDate,
          project.endDate ?? DateTime.now(),
        )).clamp(0, 99999) +
        1;
    final availableColor = summary.availableBalanceMinor < 0
        ? theme.colorScheme.error
        : (summary.availableBalanceMinor > 0
              ? AppTheme.incomeOf(context)
              : theme.colorScheme.onSurface);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.cardDecoration(
              context,
              radius: 20,
              borderColor: isSelected
                  ? theme.colorScheme.primary.withValues(alpha: 0.6)
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: project.isActive
                            ? theme.colorScheme.primaryContainer
                            : theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        project.isActive
                            ? Icons.work_outline_rounded
                            : Icons.inventory_2_outlined,
                        color: project.isActive
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            project.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              if (project.clientName != null)
                                Text(
                                  project.clientName!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              Text(
                                project.isActive
                                    ? l10n.projectDaysRunning(daysRunning)
                                    : l10n.projectClosedOn(
                                        AppDates.format(
                                          dateFmt,
                                          project.endDate ?? project.startDate,
                                        ),
                                      ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: project.isActive
                            ? AppTheme.incomeSoftOf(context)
                            : theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        project.isActive
                            ? l10n.projectStatusActive
                            : l10n.projectStatusClosed,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: project.isActive
                              ? AppTheme.incomeOf(context)
                              : theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: _MetricColumn(
                          label: l10n.projectAvailableBox,
                          value: Money.format(
                            summary.availableBalanceMinor,
                            currencyCode: currencyCode,
                          ),
                          valueColor: availableColor,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 30,
                        color: theme.dividerColor,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MetricColumn(
                          label: l10n.projectNetProfit,
                          value: Money.format(
                            summary.netProfitMinor,
                            currencyCode: currencyCode,
                          ),
                          valueColor: summary.netProfitMinor < 0
                              ? theme.colorScheme.error
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                if (project.targetAmountMinor != null) ...<Widget>[
                  const SizedBox(height: 12),
                  _ClientProgressStrip(
                    summary: summary,
                    currencyCode: currencyCode,
                  ),
                ],
                if (summary.memberCount > 0) ...<Widget>[
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.groups_outlined,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          summary.totalMembersRemainingMinor > 0
                              ? '${l10n.projectTeamSection} (${summary.memberCount}) • ${l10n.projectsTeamRemainingTotal}: ${Money.format(summary.totalMembersRemainingMinor, currencyCode: currencyCode)}'
                              : '${l10n.projectTeamSection} (${summary.memberCount})',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: summary.totalMembersRemainingMinor > 0
                                ? theme.colorScheme.secondary
                                : theme.colorScheme.onSurfaceVariant,
                            fontWeight: summary.totalMembersRemainingMinor > 0
                                ? FontWeight.w600
                                : FontWeight.w500,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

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
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            color: valueColor,
            fontWeight: FontWeight.w700,
            fontFeatures: AppTheme.tabularFigures,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _ClientProgressStrip extends StatelessWidget {
  const _ClientProgressStrip({
    required this.summary,
    required this.currencyCode,
  });

  final ProjectSummary summary;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ratio = (summary.collectionRatio ?? 0.0).clamp(0.0, 1.0);
    final percent = ((summary.collectionRatio ?? 0.0) * 100).round();
    final remaining = summary.remainingFromClientMinor ?? 0;
    final isComplete = remaining <= 0;
    final progressColor = isComplete
        ? AppTheme.incomeOf(context)
        : theme.colorScheme.primary;

    final statusLabel = remaining > 0
        ? l10n.projectClientRemaining(
            Money.format(remaining, currencyCode: currencyCode),
          )
        : (remaining == 0
              ? l10n.projectClientPaidFull
              : l10n.projectClientOverCollected(
                  Money.format(-remaining, currencyCode: currencyCode),
                ));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.projectCollectedOf(
                  Money.format(
                    summary.totalIncomeMinor,
                    currencyCode: currencyCode,
                  ),
                  Money.format(
                    summary.project.targetAmountMinor!,
                    currencyCode: currencyCode,
                  ),
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontFeatures: AppTheme.tabularFigures,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$percent%',
              style: theme.textTheme.labelMedium?.copyWith(
                color: progressColor,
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
            value: ratio,
            minHeight: 7,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            color: progressColor,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          statusLabel,
          style: theme.textTheme.labelSmall?.copyWith(
            color: isComplete
                ? AppTheme.incomeOf(context)
                : theme.colorScheme.onSurfaceVariant,
            fontWeight: isComplete ? FontWeight.w600 : FontWeight.w500,
            fontFeatures: AppTheme.tabularFigures,
          ),
        ),
      ],
    );
  }
}
