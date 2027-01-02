import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:amizan/l10n/app_localizations.dart';
import '../../../common/widgets/app_snack_bar.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../core/utils/digits.dart';
import '../../../../domain/entities/category.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../../../transactions/presentation/widgets/pinned_category_presets.dart';
import '../cubit/categories_cubit.dart';

/// Smart dialog to add or edit a category:
/// - Displays a live preview card of the icon, color, and name.
/// - Shows labeled, color-coded icon tiles categorized by Income / Expense / All.
/// - Selecting an icon automatically picks a matching semantic color (unless
///   the user manually customized the color) and suggests/fills a clear name
///   (unless the user typed a custom name, with a 1-tap chip still available).
/// - The user can freely override both the suggested name and color anytime.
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

enum _IconPickerTab { income, expense, all }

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
  late _IconPickerTab _iconTab;

  /// Tracks whether the user explicitly typed a custom name or picked a
  /// custom color so smart icon suggestions never clobber user overrides.
  late bool _userEditedName;
  late bool _userPickedColor;
  String? _lastAutoSuggestedName;

  bool get _isIncome => widget.type == CategoryType.income;
  bool get _isEdit => widget.existing != null;
  bool get _isPresetEdit => !_isEdit && widget.preset != null;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.existing?.name ?? widget.preset?.name ?? '';
    _icon =
        widget.existing?.icon ??
        widget.preset?.icon ??
        (_isIncome ? 'account_balance_wallet' : 'restaurant');
    _color =
        widget.existing?.color ??
        widget.preset?.color ??
        CategoryIcons.suggestedColorFor(_icon);

    final hasInitialValues = _isEdit || _isPresetEdit;
    _userEditedName = hasInitialValues;
    _userPickedColor = hasInitialValues;

    if (_isIncome) {
      _iconTab = CategoryIcons.incomePickerIcons.contains(_icon)
          ? _IconPickerTab.income
          : _IconPickerTab.all;
    } else {
      _iconTab = CategoryIcons.expensePickerIcons.contains(_icon)
          ? _IconPickerTab.expense
          : _IconPickerTab.all;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  List<String> get _visibleIcons => switch (_iconTab) {
    _IconPickerTab.income => CategoryIcons.incomePickerIcons,
    _IconPickerTab.expense => CategoryIcons.expensePickerIcons,
    _IconPickerTab.all => CategoryIcons.pickerIcons,
  };

  List<int> get _orderedColors => _isIncome
      ? CategoryIcons.incomePickerColors
      : CategoryIcons.pickerColors;

  void _onSelectIcon(AppLocalizations l10n, String iconName) {
    final suggestedLabel = CategoryIcons.labelFor(l10n, iconName);
    final suggestedColor = CategoryIcons.suggestedColorFor(iconName);
    setState(() {
      _icon = iconName;
      if (!_userPickedColor) {
        _color = suggestedColor;
      }
      if (!_isEdit && !_isPresetEdit && !_userEditedName) {
        _nameController.value = TextEditingValue(
          text: suggestedLabel,
          selection: TextSelection.collapsed(offset: suggestedLabel.length),
        );
        _lastAutoSuggestedName = suggestedLabel;
      }
    });
  }

  void _onNameChanged(String value) {
    final trimmed = value.trim();
    setState(() {
      if (trimmed.isEmpty) {
        _userEditedName = false;
        _lastAutoSuggestedName = null;
      } else if (trimmed != _lastAutoSuggestedName) {
        _userEditedName = true;
      }
    });
  }

  void _applySuggestedName(String suggestedLabel) {
    setState(() {
      _nameController.value = TextEditingValue(
        text: suggestedLabel,
        selection: TextSelection.collapsed(offset: suggestedLabel.length),
      );
      _lastAutoSuggestedName = suggestedLabel;
      _userEditedName = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cubit = context.read<CategoriesCubit>();

    final previewColor = AppTheme.categoryColorOf(context, _color);
    final previewSoft = AppTheme.categorySoftOf(context, _color);
    final suggestedLabel = CategoryIcons.labelFor(l10n, _icon);
    final trimmedName = _nameController.text.trim();
    final previewName = trimmedName.isEmpty
        ? l10n.categoriesPreviewPlaceholder
        : trimmedName;
    final showNameSuggestionChip =
        trimmedName.toLowerCase() != suggestedLabel.trim().toLowerCase();

    final typeLabel = _isIncome
        ? l10n.transactionsFilterIncome
        : l10n.transactionsFilterExpense;
    final typeColor = _isIncome
        ? AppTheme.incomeOf(context)
        : theme.colorScheme.error;
    final typeSoft = _isIncome
        ? AppTheme.incomeSoftOf(context)
        : AppTheme.expenseSoftOf(context);

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      title: Text(
        _isEdit || _isPresetEdit
            ? l10n.categoriesEditTitle
            : l10n.categoriesAddTitle,
      ),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Live preview of the customized category icon, color & name.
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
                            alpha: isDark ? 0.52 : 0.38,
                          ),
                          width: 1.25,
                        ),
                      ),
                      child: Icon(
                        CategoryIcons.fromName(_icon),
                        color: previewColor,
                        size: 24,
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
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: typeSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              typeLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: typeColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameController,
                inputFormatters: const <TextInputFormatter>[
                  DigitNormalizingFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: l10n.categoriesName,
                  hintText: l10n.categoriesNameSuggestionHint(suggestedLabel),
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
                autofocus: true,
                onChanged: _onNameChanged,
              ),
              if (showNameSuggestionChip) ...<Widget>[
                const SizedBox(height: 8),
                Material(
                  color: previewSoft,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: previewColor.withValues(
                        alpha: isDark ? 0.45 : 0.30,
                      ),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _applySuggestedName(suggestedLabel),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 14,
                            color: previewColor,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              l10n.categoriesNameSuggestionHint(suggestedLabel),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: previewColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                l10n.categoriesIcon,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  ChoiceChip(
                    label: Text(l10n.categoriesIconsIncome),
                    selected: _iconTab == _IconPickerTab.income,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) =>
                        setState(() => _iconTab = _IconPickerTab.income),
                  ),
                  ChoiceChip(
                    label: Text(l10n.categoriesIconsExpense),
                    selected: _iconTab == _IconPickerTab.expense,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) =>
                        setState(() => _iconTab = _IconPickerTab.expense),
                  ),
                  ChoiceChip(
                    label: Text(l10n.commonAll),
                    selected: _iconTab == _IconPickerTab.all,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) =>
                        setState(() => _iconTab = _IconPickerTab.all),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                height: 210,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.05,
                  ),
                  itemCount: _visibleIcons.length,
                  itemBuilder: (BuildContext context, int index) {
                    final iconName = _visibleIcons[index];
                    final isSelected = _icon == iconName;
                    final tileColorValue = isSelected
                        ? _color
                        : CategoryIcons.suggestedColorFor(iconName);
                    final tileColor = AppTheme.categoryColorOf(
                      context,
                      tileColorValue,
                    );
                    final tileSoft = AppTheme.categorySoftOf(
                      context,
                      tileColorValue,
                    );
                    final tileLabel = CategoryIcons.labelFor(l10n, iconName);
                    return Material(
                      color: isSelected
                          ? tileSoft
                          : theme.colorScheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isSelected
                              ? tileColor
                              : theme.colorScheme.outlineVariant.withValues(
                                  alpha: 0.75,
                                ),
                          width: isSelected ? 1.6 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _onSelectIcon(l10n, iconName),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: tileSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  CategoryIcons.fromName(iconName),
                                  size: 20,
                                  color: tileColor,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                tileLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 10.5,
                                  color: isSelected
                                      ? tileColor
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
                  },
                ),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.categoriesColor,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.categoriesAutoColorHint,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final colorValue in _orderedColors) ...<Widget>[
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
                        onTap: () => setState(() {
                          _color = colorValue;
                          _userPickedColor = true;
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: swatch,
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(
                                    color: theme.colorScheme.onSurface,
                                    width: 2.5,
                                  )
                                : Border.all(
                                    color: swatch.withValues(alpha: 0.35),
                                    width: 1,
                                  ),
                            boxShadow: isSelected
                                ? <BoxShadow>[
                                    BoxShadow(
                                      color: swatch.withValues(alpha: 0.35),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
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
            final ok = _isEdit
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
