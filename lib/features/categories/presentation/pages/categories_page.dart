import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/l10n/app_localizations.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../domain/entities/category.dart';
import '../../../common/widgets/app_snack_bar.dart';
import '../../../common/widgets/empty_state.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../../../recurring/presentation/cubit/recurring_cubit.dart';
import '../../../transactions/presentation/cubit/transactions_cubit.dart';
import '../../../transactions/presentation/widgets/pinned_category_presets.dart';
import '../cubit/categories_cubit.dart';
import '../cubit/categories_state.dart';
import '../widgets/category_form_dialog.dart';

/// Manage categories across Expense and Income (plus legacy Savings if any
/// exist), unified with the quick-pick presets shown on Add Transaction and
/// Add Recurring screens.
///
/// Deleting a saved category that transactions or recurring rules use moves
/// them to a replacement category of the same type first in one database
/// transaction. Deleting a preset hides it across the entire app, and hidden
/// presets can be restored here at any time.
class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.categoriesTitle)),
      body: BlocListener<CategoriesCubit, CategoriesState>(
        listener: (BuildContext context, CategoriesState state) {
          if (state.errorCode != null) {
            showErrorSnackBar(
              context,
              periodErrorMessage(l10n, state.errorCode!),
            );
            context.read<CategoriesCubit>().clearError();
          }
        },
        child: BlocBuilder<CategoriesCubit, CategoriesState>(
          builder: (BuildContext context, CategoriesState state) {
            if (state.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            final expensePresets = visiblePresetsFor(
              l10n,
              CategoryType.expense,
              state.categories,
              state.hiddenPresetKeys,
            );
            final incomePresets = visiblePresetsFor(
              l10n,
              CategoryType.income,
              state.categories,
              state.hiddenPresetKeys,
            );
            final restorableHiddenCount = _countRestorableHiddenPresets(
              l10n,
              state.categories,
              state.hiddenPresetKeys,
            );

            final hasAnyVisible =
                state.categories.isNotEmpty ||
                expensePresets.isNotEmpty ||
                incomePresets.isNotEmpty;

            if (!hasAnyVisible) {
              return EmptyState(
                icon: Icons.category_outlined,
                title: l10n.categoriesEmptyTitle,
                body: l10n.categoriesEmptyBody,
                action: Column(
                  children: <Widget>[
                    FilledButton.icon(
                      onPressed: () => _openCreateDialog(
                        context,
                        type: CategoryType.expense,
                      ),
                      icon: const Icon(Icons.add),
                      label: Text(l10n.categoriesAddExpense),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => _openCreateDialog(
                        context,
                        type: CategoryType.income,
                      ),
                      icon: const Icon(Icons.add),
                      label: Text(l10n.categoriesAddIncome),
                    ),
                    if (restorableHiddenCount > 0) ...<Widget>[
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () => _restorePresets(context),
                        icon: const Icon(Icons.restore_rounded, size: 18),
                        label: Text(
                          l10n.categoriesRestorePresets(restorableHiddenCount),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: <Widget>[
                _Section(
                  title: l10n.categoriesExpense,
                  categories: state.expenseCategories,
                  presets: expensePresets,
                  type: CategoryType.expense,
                ),
                _Section(
                  title: l10n.categoriesIncome,
                  categories: state.incomeCategories,
                  presets: incomePresets,
                  type: CategoryType.income,
                ),
                if (state.savingsCategories.isNotEmpty)
                  _Section(
                    title: l10n.categoriesSavings,
                    categories: state.savingsCategories,
                    presets: const <PinnedCategoryPreset>[],
                    type: CategoryType.savings,
                    allowAdd: false,
                  ),
                if (restorableHiddenCount > 0) ...<Widget>[
                  const SizedBox(height: 20),
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: () => _restorePresets(context),
                      icon: const Icon(Icons.restore_rounded, size: 18),
                      label: Text(
                        l10n.categoriesRestorePresets(restorableHiddenCount),
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  static int _countRestorableHiddenPresets(
    AppLocalizations l10n,
    List<Category> savedCategories,
    Set<String> hiddenKeys,
  ) {
    if (hiddenKeys.isEmpty) return 0;
    var count = 0;
    for (final type in const <CategoryType>[
      CategoryType.expense,
      CategoryType.income,
    ]) {
      final existingNames = savedCategories
          .where((Category c) => c.type == type)
          .map((Category c) => c.name.trim().toLowerCase())
          .toSet();
      for (final preset in pinnedCategoriesFor(l10n, type)) {
        if (hiddenKeys.contains(preset.key) &&
            !existingNames.contains(preset.name.trim().toLowerCase())) {
          count++;
        }
      }
    }
    return count;
  }

  static Future<void> _openCreateDialog(
    BuildContext context, {
    required CategoryType type,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final saved = await showCategoryFormDialog(context, type: type);
    if (saved == true && context.mounted) {
      showSuccessSnackBar(context, l10n.categoriesSaved);
    }
  }

  static Future<void> _restorePresets(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    await context.read<CategoriesCubit>().restoreHiddenPresets();
    if (!context.mounted) return;
    showSuccessSnackBar(context, l10n.categoriesPresetsRestored);
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.categories,
    required this.presets,
    required this.type,
    this.allowAdd = true,
  });

  final String title;
  final List<Category> categories;
  final List<PinnedCategoryPreset> presets;
  final CategoryType type;
  final bool allowAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final totalItems = categories.length + presets.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (allowAdd)
                TextButton.icon(
                  onPressed: () =>
                      CategoriesPage._openCreateDialog(context, type: type),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(l10n.commonAdd),
                ),
            ],
          ),
        ),
        if (totalItems == 0)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: AppTheme.cardDecoration(context, radius: 18),
            child: Text(
              l10n.categoriesSectionEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          Container(
            decoration: AppTheme.cardDecoration(context, radius: 18),
            clipBehavior: Clip.antiAlias,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: <Widget>[
                  for (var i = 0; i < categories.length; i++) ...<Widget>[
                    _CategoryRow(category: categories[i]),
                    if (i < categories.length - 1 || presets.isNotEmpty)
                      const Divider(height: 1, indent: 68, endIndent: 16),
                  ],
                  for (var i = 0; i < presets.length; i++) ...<Widget>[
                    _PresetCategoryRow(preset: presets[i], type: type),
                    if (i < presets.length - 1)
                      const Divider(height: 1, indent: 68, endIndent: 16),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final color = AppTheme.categoryColorOf(context, category.color);
    final softColor = AppTheme.categorySoftOf(context, category.color);
    final usedByTx = context
        .watch<TransactionsCubit>()
        .state
        .transactions
        .where((t) => t.categoryId == category.id)
        .length;
    final usedByRecurring = context
        .watch<RecurringCubit>()
        .state
        .rules
        .where((r) => r.categoryId == category.id)
        .length;

    final usageParts = <String>[
      if (usedByTx > 0) l10n.categoriesUsedBy(usedByTx),
      if (usedByRecurring > 0) l10n.categoriesUsedByRecurring(usedByRecurring),
    ];

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      onTap: () => _openEdit(context),
      onLongPress: () {
        HapticFeedback.mediumImpact();
        _confirmDelete(context, usedByTx, usedByRecurring);
      },
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: softColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(
              alpha: theme.brightness == Brightness.dark ? 0.36 : 0.25,
            ),
            width: 1,
          ),
        ),
        child: Icon(
          CategoryIcons.fromName(category.icon),
          color: color,
          size: 21,
        ),
      ),
      title: Text(
        category.name,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: usageParts.isEmpty
          ? null
          : Text(
              usageParts.join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            tooltip: l10n.commonEdit,
            onPressed: () => _openEdit(context),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20),
            tooltip: l10n.commonDelete,
            onPressed: () => _confirmDelete(context, usedByTx, usedByRecurring),
          ),
        ],
      ),
    );
  }

  Future<void> _openEdit(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final saved = await showCategoryFormDialog(
      context,
      type: category.type,
      existing: category,
    );
    if (saved == true && context.mounted) {
      showSuccessSnackBar(context, l10n.categoriesSaved);
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    int usedByTx,
    int usedByRecurring,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<CategoriesCubit>();
    final totalUsed = usedByTx + usedByRecurring;
    final targets = cubit.state.moveTargetsFor(category);

    if (totalUsed > 0 && targets.isEmpty) {
      final message = usedByTx > 0
          ? l10n.categoriesDeleteNeedsReplacement(usedByTx)
          : l10n.categoriesDeleteNeedsReplacementRecurring(usedByRecurring);
      final createFirst = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: Text(l10n.categoriesDeleteTitle),
          content: Text(message),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.categoriesAddTitle),
            ),
          ],
        ),
      );
      if (createFirst == true && context.mounted) {
        await CategoriesPage._openCreateDialog(context, type: category.type);
      }
      return;
    }

    int? moveToId = totalUsed > 0 ? targets.first.id : null;
    final bodyMessage = totalUsed == 0
        ? l10n.categoriesDeleteBody
        : usedByTx > 0 && usedByRecurring > 0
        ? l10n.categoriesDeleteWithMixedUsage(usedByTx, usedByRecurring)
        : usedByTx > 0
        ? l10n.categoriesDeleteWithTransactions(usedByTx)
        : l10n.categoriesDeleteWithRecurring(usedByRecurring);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setDialogState) =>
            AlertDialog(
              title: Text(l10n.categoriesDeleteTitle),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(bodyMessage),
                  if (totalUsed > 0) ...<Widget>[
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      key: ValueKey<int?>(moveToId),
                      initialValue: moveToId,
                      decoration: InputDecoration(
                        labelText: l10n.categoriesMoveTo,
                      ),
                      items: <DropdownMenuItem<int>>[
                        for (final target in targets)
                          DropdownMenuItem<int>(
                            value: target.id,
                            child: Text(target.name),
                          ),
                      ],
                      onChanged: (int? value) =>
                          setDialogState(() => moveToId = value),
                    ),
                  ],
                ],
              ),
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
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final matchingPresetKey = findMatchingPresetKey(
      l10n,
      category.type,
      category.name,
    );
    final ok = await cubit.deleteCategory(
      category.id,
      moveTransactionsToId: moveToId,
    );
    if (!context.mounted) return;
    if (ok) {
      if (matchingPresetKey != null) {
        await cubit.hidePreset(matchingPresetKey);
      }
      if (!context.mounted) return;
      if (usedByTx > 0) {
        await context.read<TransactionsCubit>().refresh();
      }
      if (!context.mounted) return;
      if (usedByRecurring > 0) {
        await context.read<RecurringCubit>().refresh();
      }
      if (context.mounted) {
        showInfoSnackBar(context, l10n.categoriesDeleted);
      }
    }
  }
}

class _PresetCategoryRow extends StatelessWidget {
  const _PresetCategoryRow({required this.preset, required this.type});

  final PinnedCategoryPreset preset;
  final CategoryType type;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final color = AppTheme.categoryColorOf(context, preset.color);
    final softColor = AppTheme.categorySoftOf(context, preset.color);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      onTap: () => _openEditPreset(context),
      onLongPress: () {
        HapticFeedback.mediumImpact();
        _confirmHidePreset(context);
      },
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: softColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(
              alpha: theme.brightness == Brightness.dark ? 0.36 : 0.25,
            ),
            width: 1,
          ),
        ),
        child: Icon(
          CategoryIcons.fromName(preset.icon),
          color: color,
          size: 21,
        ),
      ),
      title: Row(
        children: <Widget>[
          Flexible(
            child: Text(
              preset.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              l10n.categoriesPresetBadge,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            tooltip: l10n.commonEdit,
            onPressed: () => _openEditPreset(context),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20),
            tooltip: l10n.commonDelete,
            onPressed: () => _confirmHidePreset(context),
          ),
        ],
      ),
    );
  }

  Future<void> _openEditPreset(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final saved = await showCategoryFormDialog(
      context,
      type: type,
      preset: preset,
    );
    if (saved == true && context.mounted) {
      showSuccessSnackBar(context, l10n.categoriesSaved);
    }
  }

  Future<void> _confirmHidePreset(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.categoriesDeleteTitle),
        content: Text(l10n.transactionDeleteCategoryConfirm(preset.name)),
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
    await context.read<CategoriesCubit>().hidePreset(preset.key);
    if (!context.mounted) return;
    showInfoSnackBar(context, l10n.categoriesDeleted);
  }
}
