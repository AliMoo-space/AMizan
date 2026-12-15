import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';
import '../../../common/widgets/app_snack_bar.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../core/utils/digits.dart';
import '../../../../domain/entities/category.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../../../transactions/presentation/widgets/pinned_category_presets.dart';
import '../cubit/categories_cubit.dart';

/// Dialog to add or edit a category: name, icon and color. The type
/// is fixed by the caller (income or expense) and never changes for an
/// existing category. When [preset] is provided (without [existing]),
/// saving materializes the customized preset into the database and hides
/// the old preset key if it was renamed. Returns true when saved.
Future<bool?> showCategoryFormDialog(
  BuildContext context, {
  required CategoryType type,
  Category? existing,
  PinnedCategoryPreset? preset,
}) =>
    showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => _CategoryFormDialog(
        type: type,
        existing: existing,
        preset: preset,
      ),
    );

class _CategoryFormDialog extends StatefulWidget {
  const _CategoryFormDialog({
    required this.type,
    this.existing,
    this.preset,
  });

  final CategoryType type;
  final Category? existing;
  final PinnedCategoryPreset? preset;

  @override
  State<_CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<_CategoryFormDialog> {
  final _nameController = TextEditingController();
  late String _icon;
  late int _color;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.existing?.name ?? widget.preset?.name ?? '';
    _icon = widget.existing?.icon ?? widget.preset?.icon ?? 'more_horiz';
    _color =
        widget.existing?.color ??
        widget.preset?.color ??
        CategoryIcons.pickerColors.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<CategoriesCubit>();
    final isEdit = widget.existing != null;
    final isPresetEdit = !isEdit && widget.preset != null;
    return AlertDialog(
      title: Text(
        isEdit || isPresetEdit
            ? l10n.categoriesEditTitle
            : l10n.categoriesAddTitle,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TextFormField(
              controller: _nameController,
              inputFormatters: const <TextInputFormatter>[
                DigitNormalizingFormatter(),
              ],
              decoration: InputDecoration(
                labelText: l10n.categoriesName,
              ),
              textInputAction: TextInputAction.done,
              autofocus: true,
            ),
            const SizedBox(height: 16),
            Text(l10n.categoriesIcon),
            const SizedBox(height: 8),
            SizedBox(
              width: double.maxFinite,
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                children: <Widget>[
                  for (final iconName in CategoryIcons.pickerIcons)
                    IconButton(
                      onPressed: () => setState(() => _icon = iconName),
                      icon: Icon(CategoryIcons.fromName(iconName)),
                      color: _icon == iconName
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                      style: IconButton.styleFrom(
                        backgroundColor: _icon == iconName
                            ? Theme.of(
                                context,
                              ).colorScheme.primaryContainer
                            : Theme.of(
                                context,
                              ).colorScheme.surfaceContainerHighest,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(l10n.categoriesColor),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final colorValue in CategoryIcons.pickerColors) ...<Widget>[
                  (() {
                    final swatch = AppTheme.categoryColorOf(
                      context,
                      colorValue,
                    );
                    final isSelected = _color == colorValue;
                    final checkColor = swatch.computeLuminance() > 0.36
                        ? AppTheme.primaryText
                        : Colors.white;
                    return GestureDetector(
                      onTap: () => setState(() => _color = colorValue),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: swatch,
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  width: 2.5,
                                )
                              : null,
                        ),
                        child: isSelected
                            ? Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: checkColor,
                              )
                            : null,
                      ),
                    );
                  })(),
                ],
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
                periodErrorMessage(l10n, 'category_name_required'),
              );
              return;
            }
            final ok = isEdit
                ? await cubit.updateCategory(
                    id: widget.existing!.id,
                    name: name,
                    icon: _icon,
                    color: _color,
                  )
                : await cubit.addCategory(
                    name: name,
                    type: widget.type,
                    icon: _icon,
                    color: _color,
                  );
            if (!context.mounted) return;
            if (ok) {
              if (widget.preset != null &&
                  name.toLowerCase() !=
                      widget.preset!.name.trim().toLowerCase()) {
                await cubit.hidePreset(widget.preset!.key);
              }
              if (context.mounted) {
                Navigator.of(context).pop(true);
              }
            } else {
              showErrorSnackBar(
                context,
                periodErrorMessage(
                  l10n,
                  context.read<CategoriesCubit>().state.errorCode ??
                      'error_generic',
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
