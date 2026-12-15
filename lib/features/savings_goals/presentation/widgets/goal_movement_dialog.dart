import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';
import '../../../common/widgets/app_snack_bar.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/digits.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/savings_goal.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../statistics/presentation/cubit/statistics_cubit.dart';
import '../cubit/savings_goals_cubit.dart';

/// Dialog to add money to a goal or withdraw money from it.
/// Returns true when the movement was recorded.
///
/// The movement is documented, never counted as a transaction:
/// saving is setting money aside, not spending it.
Future<bool?> showGoalMovementDialog(
  BuildContext context, {
  required SavingsGoal goal,
  required GoalMovementType type,
}) =>
    showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) =>
          _GoalMovementDialog(goal: goal, type: type),
    );

class _GoalMovementDialog extends StatefulWidget {
  const _GoalMovementDialog({required this.goal, required this.type});

  final SavingsGoal goal;
  final GoalMovementType type;

  @override
  State<_GoalMovementDialog> createState() => _GoalMovementDialogState();
}

class _GoalMovementDialogState extends State<_GoalMovementDialog> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDeposit = widget.type == GoalMovementType.deposit;
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    return AlertDialog(
      title: Text(
        isDeposit ? l10n.savingsDepositTitle : l10n.savingsWithdrawTitle,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              widget.goal.name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              '${l10n.savingsSaved}: '
              '${Money.format(widget.goal.savedMinor, currencyCode: currencyCode)}',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountController,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
              decoration: InputDecoration(
                labelText: l10n.savingsAmount,
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: const <TextInputFormatter>[
                AmountInputFormatter(),
              ],
              textInputAction: TextInputAction.next,
              autofocus: true,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _noteController,
              decoration: InputDecoration(
                labelText: l10n.savingsNote,
              ),
              inputFormatters: const <TextInputFormatter>[
                DigitNormalizingFormatter(),
              ],
              textInputAction: TextInputAction.done,
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () async {
            final amountMinor = Money.tryParseMajorToMinor(
              _amountController.text,
            );
            if (amountMinor == null || amountMinor <= 0) {
              showErrorSnackBar(
                context,
                periodErrorMessage(l10n, 'savings_amount_invalid'),
              );
              return;
            }
            final cubit = context.read<SavingsGoalsCubit>();
            final ok = isDeposit
                ? await cubit.deposit(
                    goalId: widget.goal.id,
                    amountMinor: amountMinor,
                    note: _noteController.text.trim().isEmpty
                        ? null
                        : _noteController.text.trim(),
                  )
                : await cubit.withdraw(
                    goalId: widget.goal.id,
                    amountMinor: amountMinor,
                    note: _noteController.text.trim().isEmpty
                        ? null
                        : _noteController.text.trim(),
                  );
            if (!context.mounted) return;
            if (ok) {
              // The statistics tab shows the total saved amount;
              // refresh it so it never goes stale.
              context.read<StatisticsCubit>().refresh();
              Navigator.of(context).pop(true);
            } else {
              showErrorSnackBar(
                context,
                periodErrorMessage(
                  l10n,
                  cubit.state.errorCode ?? 'error_generic',
                ),
              );
            }
          },
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
