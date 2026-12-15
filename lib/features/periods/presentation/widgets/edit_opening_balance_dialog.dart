import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/digits.dart';
import '../../../../core/utils/money.dart';

/// Dialog to edit the active financial period's opening balance and update
/// the saved default starting balance for future periods.
///
/// Never modifies transactions, accumulated savings, default monthly salary,
/// or archived periods. Returns the validated opening balance in minor units,
/// or null when cancelled.
Future<int?> showEditOpeningBalanceDialog(
  BuildContext context, {
  required int currentOpeningBalanceMinor,
  required String currencyCode,
}) => showDialog<int>(
  context: context,
  builder: (BuildContext dialogContext) => _EditOpeningBalanceDialog(
    currentOpeningBalanceMinor: currentOpeningBalanceMinor,
    currencyCode: currencyCode,
  ),
);

class _EditOpeningBalanceDialog extends StatefulWidget {
  const _EditOpeningBalanceDialog({
    required this.currentOpeningBalanceMinor,
    required this.currencyCode,
  });

  final int currentOpeningBalanceMinor;
  final String currencyCode;

  @override
  State<_EditOpeningBalanceDialog> createState() =>
      _EditOpeningBalanceDialogState();
}

class _EditOpeningBalanceDialogState extends State<_EditOpeningBalanceDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: Money.formatEditable(widget.currentOpeningBalanceMinor),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(l10n.periodEditOpeningBalanceTitle),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.periodEditOpeningBalanceBody,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.periodCurrentOpeningBalance,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      Money.format(
                        widget.currentOpeningBalanceMinor,
                        currencyCode: widget.currencyCode,
                      ),
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _controller,
                autofocus: true,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFeatures: AppTheme.tabularFigures,
                ),
                decoration: InputDecoration(
                  labelText: l10n.periodOpeningBalance,
                  suffixText: widget.currencyCode,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: const <TextInputFormatter>[
                  AmountInputFormatter(),
                ],
                validator: (String? value) {
                  final raw = (value ?? '').trim();
                  if (raw.isEmpty) {
                    return l10n.errorPeriodOpeningBalanceNegative;
                  }
                  final parsed = Money.tryParseMajorToMinor(raw);
                  if (parsed == null) {
                    final normalized = Digits.normalize(
                      raw,
                    ).replaceAll(',', '.').replaceAll('\u066B', '.');
                    final asDouble = double.tryParse(normalized);
                    if (asDouble != null &&
                        asDouble.isFinite &&
                        asDouble > Money.maxMajorAmount) {
                      return l10n.errorAmountTooLarge;
                    }
                    return l10n.errorPeriodOpeningBalanceNegative;
                  }
                  if (parsed < 0) {
                    return l10n.errorPeriodOpeningBalanceNegative;
                  }
                  return null;
                },
              ),
            ],
          ),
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
            final parsed = Money.tryParseMajorToMinor(_controller.text);
            if (parsed == null) return;
            Navigator.of(context).pop(parsed);
          },
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
