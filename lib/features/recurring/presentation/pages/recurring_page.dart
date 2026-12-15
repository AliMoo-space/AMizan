import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/category.dart';
import '../../../../domain/entities/recurring_transaction.dart';
import '../../../../domain/entities/transaction.dart';
import '../../../../domain/repositories/recurring_repository.dart';
import '../../../../domain/services/recurrence_rules.dart';
import '../../../categories/presentation/cubit/categories_cubit.dart';
import '../../../common/widgets/app_snack_bar.dart';
import '../../../common/widgets/empty_state.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../transactions/presentation/cubit/transactions_cubit.dart';
import '../cubit/recurring_cubit.dart';
import '../cubit/recurring_state.dart';
import 'add_edit_recurring_page.dart';

/// Recurring transactions overview with monthly estimate summary, quick-start
/// templates when empty, 1-tap pause/resume, edit on tap, and swipe-to-delete.
class RecurringPage extends StatelessWidget {
  const RecurringPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    return BlocBuilder<RecurringCubit, RecurringState>(
      builder: (BuildContext context, RecurringState state) {
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.recurringTitle),
          ),
          floatingActionButton: !state.isLoading && state.rules.isNotEmpty
              ? FloatingActionButton.extended(
                  onPressed: () => _addRule(context),
                  tooltip: l10n.recurringAddTitle,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.recurringAddTitle),
                )
              : null,
          body: _buildBody(context, state, currencyCode, l10n),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    RecurringState state,
    String currencyCode,
    AppLocalizations l10n,
  ) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.rules.isEmpty) {
      return _EmptyRecurringView(
        onAddBlank: () => _addRule(context),
        onAddTemplate: (
          TransactionType type,
          String title,
          String presetKey,
        ) =>
            _addRule(
          context,
          initialType: type,
          initialTitle: title,
          initialPresetKey: presetKey,
        ),
      );
    }

    final categories = context.watch<CategoriesCubit>().state.categories;
    final locale = Localizations.localeOf(context).languageCode;
    final dateFormat = DateFormat.yMMMd(locale);
    final activeRules = state.rules.where((r) => r.isActive).toList();
    var monthlyExpenseMinor = 0;
    var monthlyIncomeMinor = 0;
    for (final rule in activeRules) {
      final monthly = _monthlyEquivalentMinor(rule);
      if (rule.type == TransactionType.income) {
        monthlyIncomeMinor += monthly;
      } else {
        monthlyExpenseMinor += monthly;
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
      children: <Widget>[
        _RecurringSummaryCard(
          activeCount: activeRules.length,
          monthlyExpenseMinor: monthlyExpenseMinor,
          monthlyIncomeMinor: monthlyIncomeMinor,
          currencyCode: currencyCode,
        ),
        const SizedBox(height: 16),
        for (final rule in state.rules)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _RuleRow(
              rule: rule,
              categories: categories,
              currencyCode: currencyCode,
              dateFormat: dateFormat,
            ),
          ),
      ],
    );
  }

  static int _monthlyEquivalentMinor(RecurringTransaction rule) =>
      switch (rule.frequency) {
        RecurrenceFrequency.daily => rule.amountMinor * 30,
        RecurrenceFrequency.weekly => rule.amountMinor * 4,
        RecurrenceFrequency.monthly => rule.amountMinor,
        RecurrenceFrequency.yearly => (rule.amountMinor / 12).round(),
      };

  Future<void> _addRule(
    BuildContext context, {
    TransactionType? initialType,
    String? initialTitle,
    String? initialPresetKey,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await Navigator.of(context).push<GenerationResult?>(
      MaterialPageRoute<GenerationResult?>(
        builder: (_) => AddEditRecurringPage(
          initialType: initialType,
          initialTitle: initialTitle,
          initialPresetKey: initialPresetKey,
        ),
      ),
    );
    if (result == null || !context.mounted) return;
    await _afterGeneration(context, result, l10n);
  }

  /// After a save/resume generated transactions, refresh the
  /// transaction list (the shell listener then refreshes periods
  /// and statistics) and say how many were created.
  static Future<void> _afterGeneration(
    BuildContext context,
    GenerationResult result,
    AppLocalizations l10n,
  ) async {
    if (result.generated > 0) {
      await context.read<TransactionsCubit>().load();
    }
    if (!context.mounted) return;
    showSuccessSnackBar(
      context,
      result.generated > 0
          ? l10n.recurringGenerated(result.generated)
          : l10n.recurringSaved,
    );
  }
}

class _EmptyRecurringView extends StatelessWidget {
  const _EmptyRecurringView({
    required this.onAddBlank,
    required this.onAddTemplate,
  });

  final VoidCallback onAddBlank;
  final void Function(TransactionType type, String title, String presetKey)
      onAddTemplate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final templates = <(String, IconData, TransactionType, String)>[
      (
        l10n.recurringTemplateRent,
        Icons.home_outlined,
        TransactionType.expense,
        'expense:bills',
      ),
      (
        l10n.recurringTemplateInternet,
        Icons.wifi_rounded,
        TransactionType.expense,
        'expense:bills',
      ),
      (
        l10n.recurringTemplateSubscription,
        Icons.subscriptions_outlined,
        TransactionType.expense,
        'expense:bills',
      ),
      (
        l10n.recurringTemplateGym,
        Icons.fitness_center_rounded,
        TransactionType.expense,
        'expense:health',
      ),
      (
        l10n.recurringTemplateSalary,
        Icons.work_outline_rounded,
        TransactionType.income,
        'income:salary',
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
      children: <Widget>[
        EmptyState(
          icon: Icons.event_repeat_outlined,
          title: l10n.recurringEmptyTitle,
          body: l10n.recurringEmptyBody,
        ),
        const SizedBox(height: 16),
        Text(
          l10n.recurringQuickTemplatesTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final t in templates)
              ActionChip(
                avatar: Icon(
                  t.$2,
                  size: 18,
                  color: t.$3 == TransactionType.income
                      ? AppTheme.incomeOf(context)
                      : theme.colorScheme.primary,
                ),
                label: Text(t.$1),
                onPressed: () => onAddTemplate(t.$3, t.$1, t.$4),
              ),
          ],
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: onAddBlank,
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.recurringAddTitle),
        ),
      ],
    );
  }
}

class _RecurringSummaryCard extends StatelessWidget {
  const _RecurringSummaryCard({
    required this.activeCount,
    required this.monthlyExpenseMinor,
    required this.monthlyIncomeMinor,
    required this.currencyCode,
  });

  final int activeCount;
  final int monthlyExpenseMinor;
  final int monthlyIncomeMinor;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final incomeColor = AppTheme.incomeOf(context);
    final expenseColor = theme.colorScheme.error;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(context, radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.event_repeat_rounded,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.recurringMonthlyEstimate,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  l10n.recurringActiveCount(activeCount),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.periodExpense,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        Money.format(
                          monthlyExpenseMinor,
                          currencyCode: currencyCode,
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: expenseColor,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 32,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                color: theme.dividerColor,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.periodIncome,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        Money.format(
                          monthlyIncomeMinor,
                          currencyCode: currencyCode,
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: incomeColor,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One recurring rule card with tap-to-edit, 1-tap active switch, and
/// swipe-to-delete with confirmation.
class _RuleRow extends StatelessWidget {
  const _RuleRow({
    required this.rule,
    required this.categories,
    required this.currencyCode,
    required this.dateFormat,
  });

  final RecurringTransaction rule;
  final List<Category> categories;
  final String currencyCode;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final category =
        categories.where((c) => c.id == rule.categoryId).firstOrNull;
    final isIncome = rule.type == TransactionType.income;
    final amountColor =
        isIncome ? AppTheme.incomeOf(context) : theme.colorScheme.error;
    final badgeColor = category == null
        ? theme.colorScheme.primary
        : AppTheme.categoryColorOf(context, category.color);
    final badgeBackground = category == null
        ? theme.colorScheme.primaryContainer
        : AppTheme.categorySoftOf(context, category.color);
    final nextDue = RecurrenceRules.nextDueAfter(
      startDate: rule.startDate,
      frequency: rule.frequency,
      from: rule.lastGeneratedDate ??
          rule.startDate.subtract(const Duration(days: 1)),
      endDate: rule.endDate,
    );

    return Dismissible(
      key: ValueKey<int>(rule.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmDelete(context, l10n),
      onDismissed: (_) async {
        final ok = await context.read<RecurringCubit>().deleteRule(rule.id);
        if (ok && context.mounted) {
          showInfoSnackBar(context, l10n.recurringDeleted);
        }
      },
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 20),
        decoration: BoxDecoration(
          color: theme.colorScheme.error,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.delete_outline, color: theme.colorScheme.onError),
            const SizedBox(width: 6),
            Text(
              l10n.commonDelete,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onError,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      child: Opacity(
        opacity: rule.isActive ? 1.0 : 0.65,
        child: Container(
          decoration: AppTheme.cardDecoration(context, radius: 18),
          clipBehavior: Clip.antiAlias,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: () async {
                final result =
                    await Navigator.of(context).push<GenerationResult?>(
                  MaterialPageRoute<GenerationResult?>(
                    builder: (_) => AddEditRecurringPage(existing: rule),
                  ),
                );
                if (result == null || !context.mounted) return;
                await RecurringPage._afterGeneration(context, result, l10n);
              },
              onLongPress: () async {
                HapticFeedback.mediumImpact();
                final confirmed = await _confirmDelete(context, l10n);
                if (confirmed != true || !context.mounted) return;
                final ok =
                    await context.read<RecurringCubit>().deleteRule(rule.id);
                if (ok && context.mounted) {
                  showInfoSnackBar(context, l10n.recurringDeleted);
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: badgeBackground,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        CategoryIcons.fromName(category?.icon ?? 'more_horiz'),
                        color: badgeColor,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  rule.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (!rule.isActive) ...<Widget>[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme
                                        .colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    l10n.recurringPausedBadge,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${_frequencyLabel(l10n, rule.frequency)} · '
                            '${l10n.recurringNextDue}: '
                            '${_formatNextDue(l10n, nextDue)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (rule.endDate != null)
                            Text(
                              '${l10n.recurringEndDate}: '
                              '${AppDates.format(dateFormat, rule.endDate!)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text(
                          '${isIncome ? '+' : '−'}'
                          '${Money.format(rule.amountMinor, currencyCode: currencyCode)}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: amountColor,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        Switch(
                          value: rule.isActive,
                          onChanged: (bool value) async {
                            final cubit = context.read<RecurringCubit>();
                            final result = await cubit.setActive(
                              rule.id,
                              value,
                            );
                            if (!context.mounted || result == null) {
                              if (context.mounted) {
                                showErrorSnackBar(
                                  context,
                                  periodErrorMessage(
                                    l10n,
                                    cubit.state.errorCode ?? 'error_generic',
                                  ),
                                );
                              }
                              return;
                            }
                            await RecurringPage._afterGeneration(
                              context,
                              result,
                              l10n,
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<bool?> _confirmDelete(
    BuildContext context,
    AppLocalizations l10n,
  ) =>
      showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: Text(l10n.recurringDeleteTitle),
          content: Text(l10n.recurringDeleteBody),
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

  String _formatNextDue(AppLocalizations l10n, DateTime? nextDue) {
    if (nextDue == null) return l10n.recurringNoDue;
    final today = AppDates.startOfDay(DateTime.now());
    final dueDay = AppDates.startOfDay(nextDue);
    if (dueDay == today) return l10n.recurringDueToday;
    if (dueDay == today.add(const Duration(days: 1))) {
      return l10n.recurringDueTomorrow;
    }
    return AppDates.format(dateFormat, nextDue);
  }

  String _frequencyLabel(
    AppLocalizations l10n,
    RecurrenceFrequency frequency,
  ) =>
      switch (frequency) {
        RecurrenceFrequency.daily => l10n.recurringFrequencyDaily,
        RecurrenceFrequency.weekly => l10n.recurringFrequencyWeekly,
        RecurrenceFrequency.monthly => l10n.recurringFrequencyMonthly,
        RecurrenceFrequency.yearly => l10n.recurringFrequencyYearly,
      };
}
