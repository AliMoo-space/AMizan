import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';
import '../../../common/widgets/app_snack_bar.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/savings_goal.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../cubit/savings_goals_cubit.dart';
import '../cubit/savings_goals_state.dart';
import '../widgets/goal_movement_dialog.dart';
import '../widgets/savings_goal_form_dialog.dart';

/// Details of one savings goal: the saved amount as the big
/// figure, deposit/withdraw actions, and the documented history
/// of movements. The saved amount is never edited directly.
class SavingsGoalDetailsPage extends StatelessWidget {
  const SavingsGoalDetailsPage({super.key, required this.goal});

  final SavingsGoal goal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    return Scaffold(
      appBar: AppBar(
        title: Text(goal.name),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: l10n.commonEdit,
            onPressed: () => _editGoal(context),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outlined),
            tooltip: l10n.commonDelete,
            onPressed: () => _deleteGoal(context),
          ),
        ],
      ),
      body: BlocBuilder<SavingsGoalsCubit, SavingsGoalsState>(
        builder: (BuildContext context, SavingsGoalsState state) {
          if (state.isLoading && state.selectedGoal == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final current = state.selectedGoal ?? goal;
          final locale = Localizations.localeOf(context).languageCode;
          final dateFormat = DateFormat.yMMMd(locale);
          final timeFormat = DateFormat.Hm(locale);
          final theme = Theme.of(context);
          final primary = theme.colorScheme.primary;
          final income = AppTheme.incomeOf(context);
          final coral = theme.colorScheme.error;
          final percent = (current.progressRatio * 100).round();
          final barColor = current.isCompleted ? income : primary;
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
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: current.isCompleted
                                ? AppTheme.incomeSoftOf(context)
                                : theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            CategoryIcons.fromName(current.icon ?? 'savings'),
                            color: barColor,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                l10n.savingsSaved,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                current.targetDate == null
                                    ? l10n.savingsTargetDateNone
                                    : AppDates.format(
                                        dateFormat,
                                        current.targetDate!,
                                      ),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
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
                            color: current.isCompleted
                                ? AppTheme.incomeSoftOf(context)
                                : theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            current.isCompleted
                                ? l10n.savingsCompleted
                                : '$percent%',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: barColor,
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        Money.format(
                          current.savedMinor,
                          currencyCode: currencyCode,
                        ),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: income,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: current.progressRatio.clamp(0.0, 1.0),
                        minHeight: 8,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        color: barColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          '${l10n.savingsTarget}: '
                          '${Money.format(current.targetMinor, currencyCode: currencyCode)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        Text(
                          '$percent% · ${l10n.savingsRemaining}: '
                          '${Money.format(current.remainingMinor, currencyCode: currencyCode)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _move(
                              context,
                              current,
                              GoalMovementType.deposit,
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: Text(l10n.savingsDeposit),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _move(
                              context,
                              current,
                              GoalMovementType.withdraw,
                            ),
                            icon: const Icon(Icons.remove_rounded, size: 18),
                            label: Text(l10n.savingsWithdraw),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  l10n.savingsMovementsTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: AppTheme.cardDecoration(context, radius: 18),
                child: state.movements.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          l10n.savingsMovementsEmpty,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : Column(
                        children: <Widget>[
                          for (
                            var i = 0;
                            i < state.movements.length;
                            i++
                          ) ...<Widget>[
                            _MovementRow(
                              movement: state.movements[i],
                              currencyCode: currencyCode,
                              dateFormat: dateFormat,
                              timeFormat: timeFormat,
                              income: income,
                              coral: coral,
                            ),
                            if (i < state.movements.length - 1)
                              const Divider(height: 1),
                          ],
                        ],
                      ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  l10n.savingsInfoBody,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _move(
    BuildContext context,
    SavingsGoal current,
    GoalMovementType type,
  ) async {
    await showGoalMovementDialog(context, goal: current, type: type);
  }

  Future<void> _editGoal(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<SavingsGoalsCubit>();
    final current = cubit.state.selectedGoal ?? goal;
    final saved = await showSavingsGoalFormDialog(
      context,
      existing: current,
    );
    if (saved == true && context.mounted) {
      showSuccessSnackBar(context, l10n.savingsGoalSaved);
    }
  }

  Future<void> _deleteGoal(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.savingsDeleteTitle),
        content: Text(l10n.savingsDeleteBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final cubit = context.read<SavingsGoalsCubit>();
    final ok = await cubit.deleteGoal(goal.id);
    if (!context.mounted) return;
    if (ok) {
      showInfoSnackBar(context, l10n.savingsGoalDeleted);
      Navigator.of(context).pop();
    } else {
      showErrorSnackBar(
        context,
        periodErrorMessage(
          l10n,
          cubit.state.errorCode ?? 'error_generic',
        ),
      );
    }
  }
}

/// One movement row: type, amount (green for deposits, coral for
/// withdrawals), note and date.
class _MovementRow extends StatelessWidget {
  const _MovementRow({
    required this.movement,
    required this.currencyCode,
    required this.dateFormat,
    required this.timeFormat,
    required this.income,
    required this.coral,
  });

  final GoalMovement movement;
  final String currencyCode;
  final DateFormat dateFormat;
  final DateFormat timeFormat;
  final Color income;
  final Color coral;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDeposit = movement.type == GoalMovementType.deposit;
    final color = isDeposit ? income : coral;
    final sign = isDeposit ? '+' : '−';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: <Widget>[
          Icon(
            isDeposit ? Icons.add_circle_outline : Icons.remove_circle_outline,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  isDeposit
                      ? l10n.savingsMovementDeposit
                      : l10n.savingsMovementWithdraw,
                ),
                if (movement.note != null)
                  Text(
                    movement.note!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                Text(
                  '${AppDates.format(dateFormat, movement.createdAt)} · '
                  '${AppDates.format(timeFormat, movement.createdAt)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$sign${Money.format(movement.amountMinor, currencyCode: currencyCode)}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontFeatures: AppTheme.tabularFigures,
                ),
          ),
        ],
      ),
    );
  }
}
