import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/savings_goal.dart';
import '../../../common/widgets/app_snack_bar.dart';
import '../../../common/widgets/confirm_delete_dialog.dart';
import '../../../common/widgets/empty_state.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../cubit/savings_goals_cubit.dart';
import '../cubit/savings_goals_state.dart';
import '../widgets/savings_goal_form_dialog.dart';
import 'savings_goal_details_page.dart';

/// Savings goals (Phase 5).
///
/// Layout follows the frontend-design direction: the total saved
/// amount is the one big figure at the top; goals are listed as
/// ledger rows separated by hairlines, not identical cards; money
/// figures use tabular figures. Saving is setting money aside —
/// the info line says so plainly, and no goal movement ever
/// counts as an expense.
class SavingsGoalsPage extends StatelessWidget {
  const SavingsGoalsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.savingsTitle),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: l10n.savingsAddTitle,
            onPressed: () => _addGoal(context),
          ),
        ],
      ),
      body: BlocBuilder<SavingsGoalsCubit, SavingsGoalsState>(
        builder: (BuildContext context, SavingsGoalsState state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.goals.isEmpty) {
            return Column(
              children: <Widget>[
                Expanded(
                  child: EmptyState(
                    icon: Icons.savings_outlined,
                    title: l10n.savingsEmptyTitle,
                    body: l10n.savingsEmptyBody,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed: () => _addGoal(context),
                    child: Text(l10n.savingsAddTitle),
                  ),
                ),
              ],
            );
          }
          final locale = Localizations.localeOf(context).languageCode;
          final dateFormat = DateFormat.yMMMd(locale);
          final theme = Theme.of(context);
          final primary = theme.colorScheme.primary;
          final income = AppTheme.incomeOf(context);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: AppTheme.cardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.incomeSoftOf(context),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            Icons.savings_outlined,
                            color: income,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          l10n.savingsTotalSaved,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        Money.format(
                          state.totalSavedMinor,
                          currencyCode: currencyCode,
                        ),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: income,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.savingsInfoBody,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (final goal in state.goals)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _GoalRow(
                    goal: goal,
                    currencyCode: currencyCode,
                    dateFormat: dateFormat,
                    primary: primary,
                    income: income,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _addGoal(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final saved = await showSavingsGoalFormDialog(context);
    if (saved == true && context.mounted) {
      showSuccessSnackBar(context, l10n.savingsGoalSaved);
    }
  }
}

/// One goal as a ledger row: icon, name and target date, saved and
/// target amounts, and a progress bar. Tapping opens the details.
class _GoalRow extends StatelessWidget {
  const _GoalRow({
    required this.goal,
    required this.currencyCode,
    required this.dateFormat,
    required this.primary,
    required this.income,
  });

  final SavingsGoal goal;
  final String currencyCode;
  final DateFormat dateFormat;
  final Color primary;
  final Color income;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final percent = (goal.progressRatio * 100).round();
    final barColor = goal.isCompleted ? income : primary;
    return Container(
      decoration: AppTheme.cardDecoration(context, radius: 18),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () async {
            await context.read<SavingsGoalsCubit>().selectGoal(goal);
            if (!context.mounted) return;
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SavingsGoalDetailsPage(goal: goal),
              ),
            );
            if (context.mounted) {
              context.read<SavingsGoalsCubit>().clearSelection();
            }
          },
          onLongPress: () => _confirmDeleteGoal(context),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: goal.isCompleted
                            ? AppTheme.incomeSoftOf(context)
                            : theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        CategoryIcons.fromName(goal.icon ?? 'savings'),
                        color: barColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            goal.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            goal.targetDate == null
                                ? l10n.savingsTargetDateNone
                                : AppDates.format(
                                    dateFormat,
                                    goal.targetDate!,
                                  ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: goal.isCompleted
                            ? AppTheme.incomeSoftOf(context)
                            : theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        goal.isCompleted ? l10n.savingsCompleted : '$percent%',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: barColor,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: goal.progressRatio.clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    color: barColor,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      '${l10n.savingsSaved}: '
                      '${Money.format(goal.savedMinor, currencyCode: currencyCode)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                    Text(
                      '${l10n.savingsTarget}: '
                      '${Money.format(goal.targetMinor, currencyCode: currencyCode)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDeleteGoal(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: l10n.savingsDeleteTitle,
      body: l10n.savingsDeleteBody,
    );
    if (!confirmed || !context.mounted) return;
    final cubit = context.read<SavingsGoalsCubit>();
    final ok = await cubit.deleteGoal(goal.id);
    if (!context.mounted) return;
    if (ok) {
      showInfoSnackBar(context, l10n.savingsGoalDeleted);
    } else {
      showErrorSnackBar(
        context,
        periodErrorMessage(l10n, cubit.state.errorCode ?? 'error_generic'),
      );
    }
  }
}
