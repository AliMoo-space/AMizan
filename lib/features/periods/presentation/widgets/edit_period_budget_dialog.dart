import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/digits.dart';
import '../../../../core/utils/money.dart';

/// Dialog to edit the active financial period's monthly budget/salary
/// independently. Does not modify the saved default monthly salary or
/// archived periods. Returns the validated budget in minor units, or null
/// when cancelled.
Future<int?> showEditPeriodBudgetDialog(
  BuildContext context, {
  required int currentBudgetMinor,
  required String currencyCode,
}) => showDialog<int>(
  context: context,
  builder: (BuildContext dialogContext) => _EditPeriodBudgetDialog(
    currentBudgetMinor: currentBudgetMinor,
    currencyCode: currencyCode,
  ),
);

class _EditPeriodBudgetDialog extends StatefulWidget {
  const _EditPeriodBudgetDialog({
    required this.currentBudgetMinor,
    required this.currencyCode,
  });

  final int currentBudgetMinor;
  final String currencyCode;

  @override
  State<_EditPeriodBudgetDialog> createState() =>
      _EditPeriodBudgetDialogState();
}

class _EditPeriodBudgetDialogState extends State<_EditPeriodBudgetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _budgetController;

  @override
  void initState() {
    super.initState();
    _budgetController = TextEditingController(
      text: Money.formatEditable(widget.currentBudgetMinor),
    );
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(l10n.periodEditBudgetTitle),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.periodEditBudgetBody,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _budgetController,
              autofocus: true,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                fontFeatures: AppTheme.tabularFigures,
              ),
              decoration: InputDecoration(
                labelText: l10n.periodMonthlyBudget,
                suffixText: widget.currencyCode,
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: const <TextInputFormatter>[
                AmountInputFormatter(),
              ],
              validator: (String? value) {
                final parsed = Money.tryParseMajorToMinor(value ?? '');
                if (parsed == null || parsed < 0) {
                  return l10n.errorPeriodBudgetNegative;
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            final parsed = Money.tryParseMajorToMinor(_budgetController.text)!;
            Navigator.of(context).pop(parsed);
          },
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
