import 'package:amizan/l10n/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../domain/services/period_rules.dart';
import '../../../common/widgets/app_snack_bar.dart';
import '../../../home/presentation/widgets/daily_spending_sheet.dart';
import '../../../periods/presentation/cubit/periods_cubit.dart';
import '../../../periods/presentation/pages/periods_page.dart';
import '../../../periods/presentation/widgets/period_end_decision_sheet.dart';
import '../../../recurring/presentation/pages/recurring_page.dart';
import '../../../savings_goals/presentation/pages/savings_goals_page.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../transactions/presentation/widgets/add_edit_transaction_sheet.dart';
import '../../domain/entities/financial_suggestion.dart';
import '../manager/suggestions_cubit.dart';
import '../manager/suggestions_state.dart';
import 'widgets/financial_health_hero.dart';
import 'widgets/suggestion_card.dart';

/// Independent screen presenting offline smart financial suggestions,
/// financial health score, topic filters, and direct 1-tap actions.
class SuggestionsView extends StatelessWidget {
  const SuggestionsView({
    super.key,
    this.onOpenStatistics,
    this.onOpenTransactionsForCategory,
  });

  final VoidCallback? onOpenStatistics;
  final ValueChanged<int>? onOpenTransactionsForCategory;

  Future<void> _handleAction(
    BuildContext context,
    FinancialSuggestion suggestion,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final suggestionsCubit = context.read<SuggestionsCubit>();

    switch (suggestion.actionType) {
      case SuggestionActionType.openDailySpending:
        await showDailySpendingSheet(context);
      case SuggestionActionType.openTransactionsByCategory:
        final categoryId = suggestion.targetCategoryId;
        if (categoryId != null && onOpenTransactionsForCategory != null) {
          onOpenTransactionsForCategory!(categoryId);
        }
      case SuggestionActionType.openStatistics:
        onOpenStatistics?.call();
      case SuggestionActionType.openSavingsGoals:
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const SavingsGoalsPage()),
        );
        if (context.mounted) await suggestionsCubit.refresh();
      case SuggestionActionType.openRecurring:
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const RecurringPage()),
        );
        if (context.mounted) await suggestionsCubit.refresh();
      case SuggestionActionType.openPeriodEndDecision:
        final summary = context
            .read<PeriodsCubit>()
            .state
            .overview
            .activeSummary;
        if (summary != null) {
          final isAlert = PeriodRules.isAtOrPastScheduledEnd(
            activePeriod: summary.period,
            today: DateTime.now(),
          );
          await showPeriodEndDecisionSheet(
            context,
            summary: summary,
            isEndAlert: isAlert,
          );
          if (context.mounted) await suggestionsCubit.refresh();
        } else {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const PeriodsPage()),
          );
        }
      case SuggestionActionType.addTransaction:
        final saved = await showAddEditTransactionSheet(context);
        if (saved == true && context.mounted) {
          showSuccessSnackBar(context, l10n.transactionsSaved);
          await suggestionsCubit.refresh();
        }
      case SuggestionActionType.none:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final settings = context.watch<SettingsCubit>().state;
    final currencyCode = settings.currencyCode;
    final hideBalance = settings.hideBalance;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.suggestionsTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.suggestionsRefreshTooltip,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<SuggestionsCubit>().refresh(),
          ),
        ],
      ),
      body: BlocBuilder<SuggestionsCubit, SuggestionsState>(
        builder: (BuildContext context, SuggestionsState state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final cubit = context.read<SuggestionsCubit>();
          final report = state.report;
          final visible = state.visibleSuggestions;

          return RefreshIndicator(
            onRefresh: cubit.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
              children: <Widget>[
                FinancialHealthHero(
                  report: report,
                  currencyCode: currencyCode,
                  hidden: hideBalance,
                ),
                const SizedBox(height: 16),

                // Topic filter bar
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <Widget>[
                      _TopicFilterChip(
                        label: l10n.commonAll,
                        count: state.countForCategory(null),
                        selected: state.selectedCategory == null,
                        onTap: () => cubit.selectCategory(null),
                      ),
                      const SizedBox(width: 8),
                      _TopicFilterChip(
                        label: l10n.suggestionsTopicSpending,
                        count: state.countForCategory(
                          SuggestionCategory.spending,
                        ),
                        selected:
                            state.selectedCategory ==
                            SuggestionCategory.spending,
                        onTap: () =>
                            cubit.selectCategory(SuggestionCategory.spending),
                      ),
                      const SizedBox(width: 8),
                      _TopicFilterChip(
                        label: l10n.suggestionsTopicSaving,
                        count: state.countForCategory(
                          SuggestionCategory.saving,
                        ),
                        selected:
                            state.selectedCategory == SuggestionCategory.saving,
                        onTap: () =>
                            cubit.selectCategory(SuggestionCategory.saving),
                      ),
                      const SizedBox(width: 8),
                      _TopicFilterChip(
                        label: l10n.suggestionsTopicPlanning,
                        count: state.countForCategory(
                          SuggestionCategory.planning,
                        ),
                        selected:
                            state.selectedCategory ==
                            SuggestionCategory.planning,
                        onTap: () =>
                            cubit.selectCategory(SuggestionCategory.planning),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (visible.isEmpty)
                  _EmptySuggestionsCard(
                    hasDismissed: state.dismissedIds.isNotEmpty,
                    isFiltered: state.selectedCategory != null,
                    onShowAll: () => cubit.selectCategory(null),
                    onRestoreDismissed: cubit.restoreDismissed,
                  )
                else ...<Widget>[
                  for (var i = 0; i < visible.length; i++) ...<Widget>[
                    SuggestionCard(
                      suggestion: visible[i],
                      currencyCode: currencyCode,
                      hidden: hideBalance,
                      onAction: () => _handleAction(context, visible[i]),
                      onDismiss: () => cubit.dismissSuggestion(visible[i].id),
                    ),
                    if (i < visible.length - 1) const SizedBox(height: 12),
                  ],
                ],

                if (state.dismissedIds.isNotEmpty &&
                    visible.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton.icon(
                      onPressed: cubit.restoreDismissed,
                      icon: const Icon(Icons.restore_rounded, size: 17),
                      label: Text(
                        l10n.suggestionsRestoreDismissed(
                          state.dismissedIds.length,
                        ),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      Icons.shield_outlined,
                      size: 15,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.suggestionsOfflinePrivacyNote,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TopicFilterChip extends StatelessWidget {
  const _TopicFilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(label),
          if (count > 0) ...<Widget>[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: selected
                    ? theme.colorScheme.primary.withValues(alpha: 0.16)
                    : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ],
        ],
      ),
      selected: selected,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      selectedColor: theme.colorScheme.primaryContainer,
      backgroundColor: theme.colorScheme.surface,
      side: BorderSide(
        color: selected
            ? theme.colorScheme.primary
            : theme.colorScheme.outlineVariant,
        width: selected ? 1.4 : 1,
      ),
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: selected
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurfaceVariant,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _EmptySuggestionsCard extends StatelessWidget {
  const _EmptySuggestionsCard({
    required this.hasDismissed,
    required this.isFiltered,
    required this.onShowAll,
    required this.onRestoreDismissed,
  });

  final bool hasDismissed;
  final bool isFiltered;
  final VoidCallback onShowAll;
  final VoidCallback onRestoreDismissed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: AppTheme.cardDecoration(context, radius: 20),
      child: Column(
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppTheme.incomeSoftOf(context),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.check_circle_outline_rounded,
              size: 28,
              color: AppTheme.incomeOf(context),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isFiltered
                ? l10n.suggestionsEmptyTopicTitle
                : l10n.suggestionsAllClearTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isFiltered
                ? l10n.suggestionsEmptyTopicBody
                : l10n.suggestionsAllClearBody,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          if (isFiltered)
            FilledButton.tonal(
              onPressed: onShowAll,
              child: Text(l10n.commonAll),
            )
          else if (hasDismissed)
            FilledButton.tonalIcon(
              onPressed: onRestoreDismissed,
              icon: const Icon(Icons.restore_rounded, size: 17),
              label: Text(l10n.suggestionsRestoreAll),
            ),
        ],
      ),
    );
  }
}
