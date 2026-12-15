import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';
import '../../../common/widgets/app_snack_bar.dart';

import '../../../../core/utils/digits.dart';
import '../../../../domain/entities/payment_method.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../cubit/payment_methods_cubit.dart';

/// Dialog to add or edit a payment method: name and type. Returns
/// true when the method was saved. Shared by the Payment Methods
/// screen and the transaction form's inline creation, so a user with
/// no methods yet is never stuck on the form.
Future<bool?> showPaymentMethodFormDialog(
  BuildContext context, {
  PaymentMethod? existing,
}) =>
    showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => _PaymentMethodFormDialog(
        existing: existing,
      ),
    );

class _PaymentMethodFormDialog extends StatefulWidget {
  const _PaymentMethodFormDialog({this.existing});

  final PaymentMethod? existing;

  @override
  State<_PaymentMethodFormDialog> createState() =>
      _PaymentMethodFormDialogState();
}

class _PaymentMethodFormDialogState extends State<_PaymentMethodFormDialog> {
  final _nameController = TextEditingController();
  late PaymentMethodType _type;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.existing?.name ?? '';
    _type = widget.existing?.type ?? PaymentMethodType.cash;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isEdit = widget.existing != null;
    return AlertDialog(
      title: Text(
        isEdit ? l10n.paymentMethodsEditTitle : l10n.paymentMethodsAddTitle,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextFormField(
            controller: _nameController,
            inputFormatters: const <TextInputFormatter>[
              DigitNormalizingFormatter(),
            ],
            decoration: InputDecoration(
              labelText: l10n.paymentMethodsName,
            ),
            autofocus: true,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<PaymentMethodType>(
            key: ValueKey<PaymentMethodType>(_type),
            initialValue: _type,
            decoration: InputDecoration(
              labelText: l10n.paymentMethodsType,
            ),
            items: <DropdownMenuItem<PaymentMethodType>>[
              for (final t in PaymentMethodType.values)
                DropdownMenuItem<PaymentMethodType>(
                  value: t,
                  child: Text(paymentMethodTypeLabel(l10n, t)),
                ),
            ],
            onChanged: (PaymentMethodType? value) {
              if (value != null) {
                setState(() => _type = value);
              }
            },
          ),
        ],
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
                periodErrorMessage(
                  l10n,
                  'payment_method_name_required',
                ),
              );
              return;
            }
            final cubit = context.read<PaymentMethodsCubit>();
            final ok = isEdit
                ? await cubit.updatePaymentMethod(
                    id: widget.existing!.id,
                    name: name,
                    type: _type,
                  )
                : await cubit.addPaymentMethod(name: name, type: _type);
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

/// Localized label for a payment method type.
String paymentMethodTypeLabel(
  AppLocalizations l10n,
  PaymentMethodType type,
) =>
    switch (type) {
      PaymentMethodType.cash => l10n.paymentMethodsTypeCash,
      PaymentMethodType.bank => l10n.paymentMethodsTypeBank,
      PaymentMethodType.credit => l10n.paymentMethodsTypeCredit,
      PaymentMethodType.debit => l10n.paymentMethodsTypeDebit,
      PaymentMethodType.wallet => l10n.paymentMethodsTypeWallet,
      PaymentMethodType.other => l10n.paymentMethodsTypeOther,
    };
