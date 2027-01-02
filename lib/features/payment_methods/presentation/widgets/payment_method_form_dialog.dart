import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:amizan/l10n/app_localizations.dart';
import '../../../common/widgets/app_snack_bar.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../core/utils/digits.dart';
import '../../../../domain/entities/payment_method.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../cubit/payment_methods_cubit.dart';
import 'payment_method_presets.dart';

/// Smart dialog to add or edit a payment method:
/// - Live preview card reflecting the chosen type's color & icon.
/// - 1-tap popular quick presets (InstaPay, Vodafone Cash, Bank Transfer,
///   Mada, Credit Card, Apple Pay, etc.) that auto-fill both name & type.
/// - Smart keyword detection that auto-matches the payment type as the user
///   types (unless they manually picked a specific type).
/// - Visual 3x2 color-coded type grid that also suggests a clear name if the
///   user hasn't typed a custom one yet.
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
  late bool _userEditedName;
  late bool _userPickedType;
  String? _lastAutoName;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.existing?.name ?? '';
    _type = widget.existing?.type ?? PaymentMethodType.wallet;
    _userEditedName = _isEdit;
    _userPickedType = _isEdit;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _onTapPreset(PaymentMethodPreset preset) {
    setState(() {
      _nameController.value = TextEditingValue(
        text: preset.name,
        selection: TextSelection.collapsed(offset: preset.name.length),
      );
      _type = preset.type;
      _lastAutoName = preset.name;
      _userEditedName = false;
      _userPickedType = false;
    });
  }

  void _onNameChanged(String value) {
    final trimmed = value.trim();
    setState(() {
      if (trimmed.isEmpty) {
        _userEditedName = false;
        _lastAutoName = null;
      } else if (trimmed != _lastAutoName) {
        _userEditedName = true;
      }
      if (!_userPickedType) {
        final inferred = inferPaymentMethodTypeFromName(trimmed);
        if (inferred != null) {
          _type = inferred;
        }
      }
    });
  }

  void _onSelectType(AppLocalizations l10n, PaymentMethodType type) {
    final typeLabel = paymentMethodTypeLabel(l10n, type);
    setState(() {
      _type = type;
      _userPickedType = true;
      if (!_isEdit && !_userEditedName) {
        _nameController.value = TextEditingValue(
          text: typeLabel,
          selection: TextSelection.collapsed(offset: typeLabel.length),
        );
        _lastAutoName = typeLabel;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final existingMethods = context.watch<PaymentMethodsCubit>().state.methods;
    final presets = _isEdit
        ? const <PaymentMethodPreset>[]
        : availablePaymentMethodPresets(l10n, existingMethods);

    final typeColorValue = CategoryIcons.paymentMethodColor(_type.name);
    final previewColor = AppTheme.categoryColorOf(context, typeColorValue);
    final previewSoft = AppTheme.categorySoftOf(context, typeColorValue);
    final trimmedName = _nameController.text.trim();
    final previewName = trimmedName.isEmpty
        ? l10n.paymentMethodsPreviewPlaceholder
        : trimmedName;
    final typeLabel = paymentMethodTypeLabel(l10n, _type);

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      title: Text(
        _isEdit ? l10n.paymentMethodsEditTitle : l10n.paymentMethodsAddTitle,
      ),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Live preview card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: previewSoft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: previewColor.withValues(alpha: isDark ? 0.44 : 0.32),
                    width: 1.25,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: previewColor.withValues(
                            alpha: isDark ? 0.52 : 0.36,
                          ),
                          width: 1.2,
                        ),
                      ),
                      child: Icon(
                        CategoryIcons.paymentMethodIcon(_type.name),
                        color: previewColor,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            previewName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            typeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: previewColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // 1-tap popular quick presets (new methods only)
              if (presets.isNotEmpty) ...<Widget>[
                const SizedBox(height: 14),
                Text(
                  l10n.paymentMethodsQuickPresetsTitle,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    for (final preset in presets)
                      (() {
                        final pColor = AppTheme.categoryColorOf(
                          context,
                          CategoryIcons.paymentMethodColor(preset.type.name),
                        );
                        final isSelected =
                            trimmedName.toLowerCase() ==
                                preset.name.toLowerCase() &&
                            _type == preset.type;
                        return ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          showCheckmark: false,
                          avatar: Icon(
                            CategoryIcons.paymentMethodIcon(preset.type.name),
                            size: 15,
                            color: pColor,
                          ),
                          label: Text(preset.name),
                          selected: isSelected,
                          selectedColor: pColor.withValues(
                            alpha: isDark ? 0.24 : 0.14,
                          ),
                          side: BorderSide(
                            color: isSelected
                                ? pColor
                                : theme.colorScheme.outlineVariant,
                            width: isSelected ? 1.4 : 1,
                          ),
                          labelStyle: theme.textTheme.labelSmall?.copyWith(
                            color: isSelected
                                ? pColor
                                : theme.colorScheme.onSurface,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                          onSelected: (_) => _onTapPreset(preset),
                        );
                      })(),
                  ],
                ),
              ],
              const SizedBox(height: 14),

              // Name input with smart type inference
              TextFormField(
                controller: _nameController,
                inputFormatters: const <TextInputFormatter>[
                  DigitNormalizingFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: l10n.paymentMethodsName,
                  hintText: typeLabel,
                  suffixIcon: trimmedName.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _nameController.clear();
                            _onNameChanged('');
                          },
                        )
                      : null,
                ),
                textInputAction: TextInputAction.done,
                autofocus: !_isEdit && presets.isEmpty,
                onChanged: _onNameChanged,
              ),
              const SizedBox(height: 14),

              // Visual color-coded Type Grid
              Text(
                l10n.paymentMethodsType,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.paymentMethodsAutoTypeHint,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.08,
                children: <Widget>[
                  for (final t in PaymentMethodType.values)
                    (() {
                      final isSelected = _type == t;
                      final tColor = AppTheme.categoryColorOf(
                        context,
                        CategoryIcons.paymentMethodColor(t.name),
                      );
                      final tSoft = AppTheme.categorySoftOf(
                        context,
                        CategoryIcons.paymentMethodColor(t.name),
                      );
                      return Material(
                        color: isSelected
                            ? tSoft
                            : theme.colorScheme.surfaceContainerLow,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: isSelected
                                ? tColor
                                : theme.colorScheme.outlineVariant,
                            width: isSelected ? 1.6 : 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _onSelectType(l10n, t),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 6,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: tSoft,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Icon(
                                    CategoryIcons.paymentMethodIcon(t.name),
                                    size: 18,
                                    color: tColor,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  paymentMethodTypeLabel(l10n, t),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: 10,
                                    color: isSelected
                                        ? tColor
                                        : theme.colorScheme.onSurface,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    })(),
                ],
              ),
            ],
          ),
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
                periodErrorMessage(
                  l10n,
                  'payment_method_name_required',
                ),
              );
              return;
            }
            final cubit = context.read<PaymentMethodsCubit>();
            final ok = _isEdit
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
