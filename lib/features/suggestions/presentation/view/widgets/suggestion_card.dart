import 'package:amizan/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/category_icons.dart';
import '../../../../../core/utils/money.dart';
import '../../../domain/entities/financial_suggestion.dart';

/// Color-coded, actionable smart recommendation card rendered inside
/// `SuggestionsView`.
class SuggestionCard extends StatelessWidget {
  const SuggestionCard({
    super.key,
    required this.suggestion,
    required this.currencyCode,
    required this.hidden,
    required this.onAction,
    required this.onDismiss,
  });

  final FinancialSuggestion suggestion;
  final String currencyCode;
  final bool hidden;
  final VoidCallback onAction;
  final VoidCallback onDismiss;

  String _fmt(int? minor) {
    if (minor == null) return '';
    return hidden ? '••••' : Money.format(minor, currencyCode: currencyCode);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final (accentColor, softColor, badgeLabel) = switch (suggestion.priority) {
      SuggestionPriority.high => (
        theme.colorScheme.error,
        AppTheme.expenseSoftOf(context),
        l10n.suggestionsPriorityHigh,
      ),
      SuggestionPriority.medium => (
        AppTheme.warningOf(context),
        AppTheme.warningSoftOf(context),
        l10n.suggestionsPriorityMedium,
      ),
      SuggestionPriority.positive => (
        AppTheme.incomeOf(context),
        AppTheme.incomeSoftOf(context),
        l10n.suggestionsPriorityPositive,
      ),
      SuggestionPriority.info => (
        theme.colorScheme.primary,
        theme.colorScheme.primaryContainer,
        l10n.suggestionsPriorityInfo,
      ),
    };

    final iconColor = suggestion.subjectColorArgb != null
        ? AppTheme.categoryColorOf(context, suggestion.subjectColorArgb!)
        : accentColor;
    final iconBg = suggestion.subjectColorArgb != null
        ? AppTheme.categorySoftOf(context, suggestion.subjectColorArgb!)
        : softColor;

    final IconData icon = suggestion.subjectIconName != null
        ? CategoryIcons.fromName(suggestion.subjectIconName!)
        : switch (suggestion.kind) {
            SuggestionKind.dailyPaceOverLimit => Icons.speed_rounded,
            SuggestionKind.dailyPaceHealthy => Icons.verified_rounded,
            SuggestionKind.burnRateWarning => Icons.trending_down_rounded,
            SuggestionKind.topCategoryConcentration => Icons.pie_chart_rounded,
            SuggestionKind.periodExpenseSpike => Icons.trending_up_rounded,
            SuggestionKind.periodExpenseDrop => Icons.thumb_up_alt_rounded,
            SuggestionKind.recurringLoadHigh => Icons.autorenew_rounded,
            SuggestionKind.surplusSavingsOpportunity => Icons.savings_rounded,
            SuggestionKind.cycleEndingSoon => Icons.event_available_rounded,
            SuggestionKind.onboardingStartTracking =>
              Icons.tips_and_updates_rounded,
            SuggestionKind.onboardingSetSavingsGoal => Icons.flag_rounded,
          };

    final (title, body, metricChip, ctaLabel) = _resolveContent(l10n);

    return Container(
      decoration: AppTheme.cardDecoration(
        context,
        radius: 20,
        color: isDark
            ? Color.alphaBlend(
                accentColor.withValues(alpha: 0.06),
                theme.colorScheme.surface,
              )
            : Color.alphaBlend(
                accentColor.withValues(alpha: 0.03),
                theme.colorScheme.surface,
              ),
        borderColor: accentColor.withValues(alpha: isDark ? 0.36 : 0.28),
        borderWidth: 1.2,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                    color: iconBg,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: iconColor.withValues(alpha: isDark ? 0.36 : 0.24),
                    ),
                  ),
                  child: Icon(icon, size: 21, color: iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: softColor,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              badgeLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: accentColor,
                                fontWeight: FontWeight.w800,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                          if (metricChip != null) ...<Widget>[
                            const SizedBox(width: 6),
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: theme
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  metricChip,
                                  textDirection:
                                      metricChip.startsWith('+') ||
                                              metricChip.startsWith('-')
                                          ? TextDirection.ltr
                                          : null,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurface,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 10.5,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onDismiss,
                  tooltip: l10n.suggestionsDismissTooltip,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 17,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              body,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.48,
              ),
            ),
            if (ctaLabel != null &&
                suggestion.actionType != SuggestionActionType.none) ...<Widget>[
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.tonalIcon(
                  onPressed: onAction,
                  style: FilledButton.styleFrom(
                    backgroundColor: softColor,
                    foregroundColor: accentColor,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  icon: Icon(_actionIcon(suggestion.actionType), size: 16),
                  label: Text(
                    ctaLabel,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData _actionIcon(SuggestionActionType actionType) => switch (actionType) {
    SuggestionActionType.openDailySpending => Icons.today_rounded,
    SuggestionActionType.openTransactionsByCategory =>
      Icons.receipt_long_rounded,
    SuggestionActionType.openStatistics => Icons.bar_chart_rounded,
    SuggestionActionType.openSavingsGoals => Icons.savings_outlined,
    SuggestionActionType.openRecurring => Icons.autorenew_rounded,
    SuggestionActionType.openPeriodEndDecision => Icons.event_repeat_rounded,
    SuggestionActionType.addTransaction => Icons.add_rounded,
    SuggestionActionType.none => Icons.chevron_right_rounded,
  };

  (String, String, String?, String?) _resolveContent(AppLocalizations l10n) {
    return switch (suggestion.kind) {
      SuggestionKind.dailyPaceOverLimit => (
        l10n.suggestionDailyOverTitle,
        l10n.suggestionDailyOverBody(
          _fmt(suggestion.primaryAmountMinor),
          _fmt(suggestion.secondaryAmountMinor),
        ),
        l10n.dailySpendingOverShort(_fmt(suggestion.primaryAmountMinor)),
        l10n.suggestionActionDailySpending,
      ),
      SuggestionKind.dailyPaceHealthy => (
        l10n.suggestionDailyHealthyTitle,
        l10n.suggestionDailyHealthyBody(
          _fmt(suggestion.secondaryAmountMinor),
          _fmt(suggestion.primaryAmountMinor),
        ),
        l10n.suggestionSurplusChip(_fmt(suggestion.primaryAmountMinor)),
        l10n.suggestionActionDailySpending,
      ),
      SuggestionKind.burnRateWarning => (
        l10n.suggestionBurnRateTitle,
        l10n.suggestionBurnRateBody(
          suggestion.daysCount ?? 0,
          _fmt(suggestion.secondaryAmountMinor),
        ),
        l10n.suggestionDeficitChip(_fmt(suggestion.primaryAmountMinor)),
        l10n.suggestionActionDailySpending,
      ),
      SuggestionKind.topCategoryConcentration => (
        l10n.suggestionTopCategoryTitle(suggestion.subjectName ?? ''),
        l10n.suggestionTopCategoryBody(
          suggestion.subjectName ?? '',
          suggestion.percentage ?? 0,
          _fmt(suggestion.secondaryAmountMinor),
          _fmt(suggestion.primaryAmountMinor),
        ),
        '${suggestion.percentage ?? 0}%',
        l10n.suggestionActionViewCategory,
      ),
      SuggestionKind.periodExpenseSpike => (
        l10n.suggestionSpikeTitle(suggestion.percentage ?? 0),
        l10n.suggestionSpikeBody(
          suggestion.subjectName ?? '',
          _fmt(suggestion.primaryAmountMinor),
        ),
        '+${suggestion.percentage ?? 0}%',
        l10n.suggestionActionViewStats,
      ),
      SuggestionKind.periodExpenseDrop => (
        l10n.suggestionDropTitle(suggestion.percentage ?? 0),
        l10n.suggestionDropBody(
          suggestion.subjectName ?? '',
          _fmt(suggestion.primaryAmountMinor),
        ),
        '-${suggestion.percentage ?? 0}%',
        l10n.suggestionActionViewStats,
      ),
      SuggestionKind.recurringLoadHigh => (
        l10n.suggestionRecurringLoadTitle,
        l10n.suggestionRecurringLoadBody(
          _fmt(suggestion.primaryAmountMinor),
          suggestion.percentage ?? 0,
        ),
        '${suggestion.percentage ?? 0}%',
        l10n.suggestionActionReviewRecurring,
      ),
      SuggestionKind.surplusSavingsOpportunity => (
        l10n.suggestionSurplusSavingsTitle(suggestion.subjectName ?? ''),
        l10n.suggestionSurplusSavingsBody(
          _fmt(suggestion.primaryAmountMinor),
          suggestion.subjectName ?? '',
          _fmt(suggestion.secondaryAmountMinor),
        ),
        _fmt(suggestion.primaryAmountMinor),
        l10n.suggestionActionOpenSavings,
      ),
      SuggestionKind.cycleEndingSoon => (
        (suggestion.daysCount ?? 0) <= 0
            ? l10n.periodEndAlertOverdueTitle
            : l10n.suggestionCycleEndingTitle(suggestion.daysCount ?? 0),
        l10n.suggestionCycleEndingBody(
          suggestion.subjectName ?? '',
          _fmt(suggestion.primaryAmountMinor),
        ),
        null,
        l10n.suggestionActionManageCycle,
      ),
      SuggestionKind.onboardingStartTracking => (
        l10n.suggestionOnboardingTrackingTitle,
        l10n.suggestionOnboardingTrackingBody,
        null,
        l10n.homeAddFirstTransaction,
      ),
      SuggestionKind.onboardingSetSavingsGoal => (
        l10n.suggestionOnboardingSavingsTitle,
        l10n.suggestionOnboardingSavingsBody(
          _fmt(suggestion.primaryAmountMinor),
        ),
        _fmt(suggestion.primaryAmountMinor),
        l10n.suggestionActionOpenSavings,
      ),
    };
  }
}
