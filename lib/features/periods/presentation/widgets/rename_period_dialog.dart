import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';

import '../../../../core/utils/digits.dart';

/// Dialog to rename a financial period. Only the name ever changes:
/// dates, balances and status are never edited, because they are
/// derived from the period's transactions and the reset chain.
/// Returns the trimmed new name, or null when cancelled.
Future<String?> showRenamePeriodDialog(
  BuildContext context, {
  required String currentName,
}) => showDialog<String>(
  context: context,
  builder: (BuildContext dialogContext) =>
      _RenamePeriodDialog(currentName: currentName),
);

class _RenamePeriodDialog extends StatefulWidget {
  const _RenamePeriodDialog({required this.currentName});

  final String currentName;

  @override
  State<_RenamePeriodDialog> createState() => _RenamePeriodDialogState();
}

class _RenamePeriodDialogState extends State<_RenamePeriodDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.currentName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.periodRenameTitle),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _nameController,
          inputFormatters: const <TextInputFormatter>[
            DigitNormalizingFormatter(),
          ],
          decoration: InputDecoration(
            labelText: l10n.periodName,
          ),
          maxLength: 120,
          autofocus: true,
          validator: (String? value) =>
              (value ?? '').trim().isEmpty ? l10n.errorPeriodNameRequired : null,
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
            Navigator.of(context).pop(_nameController.text.trim());
          },
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
