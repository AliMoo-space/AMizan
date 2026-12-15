import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';
import '../../../common/widgets/app_snack_bar.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../core/utils/digits.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/savings_goal.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../cubit/savings_goals_cubit.dart';

/// Icons offered for a savings goal.
const List<String> _goalIcons = <String>[
  'savings',
  'flight',
  'home',
  'directions_car',
  'school',
  'card_giftcard',
  'phone',
  'laptop',
  'sports',
  'more_horiz',
];

/// Dialog to add or edit a savings goal: name, target amount,
/// optional target date, optional icon. The saved amount is never
/// edited here — only deposits and withdrawals change it.
/// Returns true when the goal was saved.
Future<bool?> showSavingsGoalFormDialog(
  BuildContext context, {
  SavingsGoal? existing,
}) =>
    showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) =>
          _SavingsGoalFormDialog(existing: existing),
    );

class _SavingsGoalFormDialog extends StatefulWidget {
  const _SavingsGoalFormDialog({this.existing});

  final SavingsGoal? existing;

  @override
  State<_SavingsGoalFormDialog> createState() => _SavingsGoalFormDialogState();
}

class _SavingsGoalFormDialogState extends State<_SavingsGoalFormDialog> {
  final _nameController = TextEditingController();
  final _targetController = TextEditingController();
  DateTime? _targetDate;
  String _icon = 'savings';

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _nameController.text = existing.name;
      _targetController.text = Money.formatEditable(existing.targetMinor);
      _targetDate = existing.targetDate;
      _icon = existing.icon ?? 'savings';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final dateFormat = DateFormat.yMMMd(locale);
    final isEdit = widget.existing != null;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(isEdit ? l10n.savingsEditTitle : l10n.savingsAddTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: l10n.savingsName,
              ),
              inputFormatters: const <TextInputFormatter>[
                DigitNormalizingFormatter(),
              ],
              textInputAction: TextInputAction.next,
              autofocus: true,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _targetController,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
              decoration: InputDecoration(
                labelText: l10n.savingsTarget,
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: const <TextInputFormatter>[
                AmountInputFormatter(),
              ],
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.savingsTargetDate),
              subtitle: Text(
                _targetDate == null
                    ? l10n.savingsTargetDateNone
                    : AppDates.format(dateFormat, _targetDate!),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (_targetDate != null)
                    IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: l10n.savingsTargetDateNone,
                      onPressed: () => setState(() => _targetDate = null),
                    ),
                  IconButton(
                    icon: Icon(
                      Icons.calendar_month_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _targetDate ?? DateTime.now(),
                        firstDate: DateTime.now().subtract(
                          const Duration(days: 365 * 5),
                        ),
                        lastDate: DateTime.now().add(
                          const Duration(days: 365 * 20),
                        ),
                      );
                      if (picked != null) {
                        setState(() => _targetDate = picked);
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: <Widget>[
                for (final iconName in _goalIcons)
                  IconButton(
                    icon: Icon(CategoryIcons.fromName(iconName)),
                    color: _icon == iconName
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                    style: IconButton.styleFrom(
                      backgroundColor: _icon == iconName
                          ? theme.colorScheme.primaryContainer
                          : theme.colorScheme.surfaceContainerHighest,
                    ),
                    onPressed: () => setState(() => _icon = iconName),
                  ),
              ],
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
            final name = _nameController.text.trim();
            if (name.isEmpty) {
              showErrorSnackBar(
                context,
                periodErrorMessage(l10n, 'savings_name_required'),
              );
              return;
            }
            final targetMinor = Money.tryParseMajorToMinor(
              _targetController.text,
            );
            if (targetMinor == null || targetMinor <= 0) {
              showErrorSnackBar(
                context,
                periodErrorMessage(l10n, 'savings_target_invalid'),
              );
              return;
            }
            final cubit = context.read<SavingsGoalsCubit>();
            final ok = widget.existing == null
                ? await cubit.createGoal(
                    name: name,
                    targetMinor: targetMinor,
                    targetDate: _targetDate,
                    icon: _icon,
                  )
                : await cubit.updateGoal(
                    id: widget.existing!.id,
                    name: name,
                    targetMinor: targetMinor,
                    targetDate: _targetDate,
                    icon: _icon,
                  );
            if (!context.mounted) return;
            if (ok) {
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
