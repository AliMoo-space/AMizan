import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:amizan/l10n/app_localizations.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/digits.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/category.dart';
import '../../../../domain/entities/financial_period.dart';
import '../../../../domain/entities/payment_method.dart';
import '../../../../domain/entities/transaction.dart';
import '../../../../domain/entities/transaction_filter.dart';
import '../../../../domain/services/transaction_stats.dart';
import '../../../categories/presentation/cubit/categories_cubit.dart';
import '../../../payment_methods/presentation/cubit/payment_methods_cubit.dart';
import '../../../periods/presentation/cubit/periods_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../common/widgets/app_snack_bar.dart';
import '../../../common/widgets/confirm_delete_dialog.dart';
import '../../../common/widgets/empty_state.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../cubit/transactions_cubit.dart';
import '../cubit/transactions_state.dart';
import '../widgets/transaction_tile.dart';
import 'transaction_details_page.dart';

/// All transactions, grouped into elevated day cards with a tidy
/// search + filter bar, filtered summary strip, and sort menu.
class TransactionsPage extends StatelessWidget {
  const TransactionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.transactionsTitle),
        actions: <Widget>[
          BlocBuilder<TransactionsCubit, TransactionsState>(
            builder: (BuildContext context, TransactionsState state) {
              return PopupMenuButton<TransactionSort>(
                icon: const Icon(Icons.sort_rounded),
                tooltip: l10n.transactionsSort,
                onSelected: (TransactionSort sort) =>
                    context.read<TransactionsCubit>().setSort(sort),
                itemBuilder: (BuildContext context) =>
                    <PopupMenuEntry<TransactionSort>>[
                  _sortItem(
                    l10n.transactionsSortDateDesc,
                    TransactionSort.dateDesc,
                    state.filter.sort,
                  ),
                  _sortItem(
                    l10n.transactionsSortDateAsc,
                    TransactionSort.dateAsc,
                    state.filter.sort,
                  ),
                  _sortItem(
                    l10n.transactionsSortAmountDesc,
                    TransactionSort.amountDesc,
                    state.filter.sort,
                  ),
                  _sortItem(
                    l10n.transactionsSortAmountAsc,
                    TransactionSort.amountAsc,
                    state.filter.sort,
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<TransactionsCubit, TransactionsState>(
        builder: (BuildContext context, TransactionsState state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final periods = context
              .watch<PeriodsCubit>()
              .state
              .overview
              .allSummaries
              .map((s) => s.period)
              .toList();
          if (periods.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long_outlined,
              title: l10n.transactionsEmptyTitle,
              body: l10n.transactionsNoPeriod,
            );
          }
          final categories = context.watch<CategoriesCubit>().state.categories;
          final methods =
              context.watch<PaymentMethodsCubit>().state.activeMethods;
          final filtered = state.filteredTransactions;
          final groups = TransactionStats.groupByDay(filtered);

          var totalIncomeMinor = 0;
          var totalExpenseMinor = 0;
          var totalSavingsMinor = 0;
          for (final tx in filtered) {
            switch (tx.type) {
              case TransactionType.income:
                totalIncomeMinor += tx.amountMinor;
              case TransactionType.expense:
                totalExpenseMinor += tx.amountMinor;
              case TransactionType.savings:
                totalSavingsMinor += tx.amountMinor;
            }
          }

          return Column(
            children: <Widget>[
              _FilterBar(
                periods: periods,
                categories: categories,
                methods: methods,
              ),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.search_off_outlined,
                        title: l10n.transactionsNoResults,
                        body: state.filter.isEmpty
                            ? l10n.transactionsEmptyBody
                            : l10n.transactionsClearFilters,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(top: 6, bottom: 104),
                        itemCount: groups.length + 1,
                        itemBuilder: (BuildContext context, int index) {
                          if (index == 0) {
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                              child: _FilteredSummaryBar(
                                incomeMinor: totalIncomeMinor,
                                expenseMinor: totalExpenseMinor,
                                savingsMinor: totalSavingsMinor,
                                showSavings: totalSavingsMinor > 0 ||
                                    state.filter.type ==
                                        TransactionType.savings,
                                currencyCode: currencyCode,
                              ),
                            );
                          }
                          final group = groups[index - 1];
                          // Fix: Render each day group in a dedicated widget so
                          // AppTheme.cardDecoration subscribes to Theme.of(context)
                          // and updates immediately on Light <-> Dark switches
                          // instead of staying cached inside ListView.builder.
                          return _DayTransactionsSection(
                            group: group,
                            categories: categories,
                            methods: methods,
                            currencyCode: currencyCode,
                            onTapTransaction: (Transaction transaction) =>
                                Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => TransactionDetailsPage(
                                  transaction: transaction,
                                ),
                              ),
                            ),
                            onLongPressTransaction: (Transaction transaction) =>
                                _confirmDeleteTransaction(context, transaction),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDeleteTransaction(
    BuildContext context,
    Transaction transaction,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: l10n.transactionsDeleteTitle,
      body: l10n.transactionsDeleteBody,
    );
    if (!confirmed || !context.mounted) return;
    final transactionsCubit = context.read<TransactionsCubit>();
    final deleted = await transactionsCubit.deleteTransaction(transaction.id);
    if (!context.mounted) return;
    if (deleted) {
      showInfoSnackBar(
        context,
        l10n.transactionsDeleted,
        duration: const Duration(seconds: 3),
        actionLabel: l10n.commonUndo,
        onAction: () {
          transactionsCubit.addTransaction(
            type: transaction.type,
            amountMinor: transaction.amountMinor,
            categoryId: transaction.categoryId,
            title: transaction.title,
            date: transaction.date,
            description: transaction.description,
            time: transaction.time,
            paymentMethodId: transaction.paymentMethodId,
            notes: transaction.notes,
          );
        },
      );
    } else {
      showErrorSnackBar(
        context,
        periodErrorMessage(
          l10n,
          transactionsCubit.state.errorCode ?? 'error_generic',
        ),
      );
    }
  }

  PopupMenuItem<TransactionSort> _sortItem(
    String label,
    TransactionSort value,
    TransactionSort current,
  ) =>
      PopupMenuItem<TransactionSort>(
        value: value,
        child: Row(
          children: <Widget>[
            if (value == current) const Icon(Icons.check, size: 18),
            if (value == current) const SizedBox(width: 8),
            Text(label),
          ],
        ),
      );
}

class _DayTransactionsSection extends StatelessWidget {
  const _DayTransactionsSection({
    required this.group,
    required this.categories,
    required this.methods,
    required this.currencyCode,
    required this.onTapTransaction,
    required this.onLongPressTransaction,
  });

  final DayGroup group;
  final List<Category> categories;
  final List<PaymentMethod> methods;
  final String currencyCode;
  final ValueChanged<Transaction> onTapTransaction;
  final ValueChanged<Transaction> onLongPressTransaction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        DayHeader(
          day: group.day,
          netMinor: group.netMinor,
          currencyCode: currencyCode,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            decoration: AppTheme.cardDecoration(context),
            clipBehavior: Clip.antiAlias,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: <Widget>[
                  for (var i = 0; i < group.transactions.length; i++)
                    TransactionTile(
                      transaction: group.transactions[i],
                      category: categories
                          .where(
                              (c) => c.id == group.transactions[i].categoryId)
                          .firstOrNull,
                      paymentMethod: methods
                          .where(
                            (m) =>
                                m.id == group.transactions[i].paymentMethodId,
                          )
                          .firstOrNull,
                      currencyCode: currencyCode,
                      showDivider: i < group.transactions.length - 1,
                      onTap: () => onTapTransaction(group.transactions[i]),
                      onLongPress: () =>
                          onLongPressTransaction(group.transactions[i]),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FilteredSummaryBar extends StatelessWidget {
  const _FilteredSummaryBar({
    required this.incomeMinor,
    required this.expenseMinor,
    required this.savingsMinor,
    required this.showSavings,
    required this.currencyCode,
  });

  final int incomeMinor;
  final int expenseMinor;
  final int savingsMinor;
  final bool showSavings;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final incomeColor = AppTheme.incomeOf(context);
    final expenseColor = theme.colorScheme.error;
    final savingsColor = theme.colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: AppTheme.cardDecoration(context, radius: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _SummaryItem(
                  label: l10n.periodIncome,
                  amount: Money.format(incomeMinor, currencyCode: currencyCode),
                  color: incomeColor,
                  softColor: AppTheme.incomeSoftOf(context),
                  icon: Icons.south_west_rounded,
                ),
              ),
              Container(
                width: 1,
                height: 32,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: theme.dividerColor,
              ),
              Expanded(
                child: _SummaryItem(
                  label: l10n.periodExpense,
                  amount: Money.format(
                    expenseMinor,
                    currencyCode: currencyCode,
                  ),
                  color: expenseColor,
                  softColor: AppTheme.expenseSoftOf(context),
                  icon: Icons.north_east_rounded,
                ),
              ),
            ],
          ),
          if (showSavings) ...<Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, color: theme.dividerColor),
            ),
            _SummaryItem(
              label: l10n.periodSavings,
              amount: Money.format(savingsMinor, currencyCode: currencyCode),
              color: savingsColor,
              softColor: theme.colorScheme.primaryContainer,
              icon: Icons.savings_outlined,
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
    required this.label,
    required this.amount,
    required this.color,
    required this.softColor,
    required this.icon,
  });

  final String label;
  final String amount;
  final Color color;
  final Color softColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: softColor,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  amount,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.periods,
    required this.categories,
    required this.methods,
  });

  final List<FinancialPeriod> periods;
  final List<Category> categories;
  final List<PaymentMethod> methods;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final dateFormat = DateFormat.yMMMd(locale);

    return BlocBuilder<TransactionsCubit, TransactionsState>(
      builder: (BuildContext context, TransactionsState state) {
        final cubit = context.read<TransactionsCubit>();
        final filter = state.filter;
        return Container(
          padding: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            border: Border(
              bottom: BorderSide(
                color: theme.dividerColor.withValues(alpha: 0.7),
              ),
            ),
          ),
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: TextField(
                  inputFormatters: const <TextInputFormatter>[
                    DigitNormalizingFormatter(),
                  ],
                  decoration: InputDecoration(
                    hintText: l10n.transactionsSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                  ),
                  onChanged: cubit.setQuery,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    // Fix: Use recessed dark surface + subtle border in dark
                    // mode so selected type pills stand out cleanly.
                    color: theme.brightness == Brightness.dark
                        ? theme.colorScheme.surface
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                    border: theme.brightness == Brightness.dark
                        ? Border.all(color: theme.colorScheme.outlineVariant)
                        : null,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: _TypePill(
                          label: l10n.commonAll,
                          selected: filter.type == null,
                          activeColor: theme.colorScheme.primary,
                          activeBg: theme.brightness == Brightness.dark
                              ? theme.colorScheme.primaryContainer
                              : theme.colorScheme.surface,
                          onTap: () => cubit.setTypeFilter(null),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _TypePill(
                          label: l10n.transactionsFilterExpense,
                          selected: filter.type == TransactionType.expense,
                          activeColor: theme.colorScheme.error,
                          activeBg: AppTheme.expenseSoftOf(context),
                          onTap: () =>
                              cubit.setTypeFilter(TransactionType.expense),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _TypePill(
                          label: l10n.transactionsFilterIncome,
                          selected: filter.type == TransactionType.income,
                          activeColor: AppTheme.incomeOf(context),
                          activeBg: AppTheme.incomeSoftOf(context),
                          onTap: () =>
                              cubit.setTypeFilter(TransactionType.income),
                        ),
                      ),
                      if (state.transactions.any(
                            (Transaction t) =>
                                t.type == TransactionType.savings,
                          ) ||
                          filter.type == TransactionType.savings) ...<Widget>[
                        const SizedBox(width: 4),
                        Expanded(
                          child: _TypePill(
                            label: l10n.transactionsFilterSavings,
                            selected: filter.type == TransactionType.savings,
                            activeColor: theme.colorScheme.primary,
                            activeBg: theme.colorScheme.primaryContainer,
                            onTap: () =>
                                cubit.setTypeFilter(TransactionType.savings),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: <Widget>[
                    _FilterDropdownPill<int?>(
                      icon: Icons.calendar_today_outlined,
                      value: filter.periodId,
                      isActive: filter.periodId != null,
                      hint: l10n.transactionsFilterPeriod,
                      items: <DropdownMenuItem<int?>>[
                        DropdownMenuItem<int?>(
                          child: Text(
                            l10n.transactionsFilterAllPeriods,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        for (final period in periods)
                          DropdownMenuItem<int?>(
                            value: period.id,
                            child: Text(
                              period.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: cubit.setPeriodFilter,
                    ),
                    const SizedBox(width: 8),
                    (() {
                      final validCategoryId = filter.categoryId != null &&
                              categories.any((c) => c.id == filter.categoryId)
                          ? filter.categoryId
                          : null;
                      return _FilterDropdownPill<int?>(
                        icon: Icons.category_outlined,
                        value: validCategoryId,
                        isActive: validCategoryId != null,
                        hint: l10n.transactionsFilterCategory,
                        items: <DropdownMenuItem<int?>>[
                          DropdownMenuItem<int?>(
                            child: Text(
                              l10n.transactionsFilterCategory,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          for (final category in categories)
                            DropdownMenuItem<int?>(
                              value: category.id,
                              child: Text(
                                category.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: cubit.setCategoryFilter,
                      );
                    })(),
                    const SizedBox(width: 8),
                    (() {
                      final validMethodId = filter.paymentMethodId != null &&
                              methods.any((m) => m.id == filter.paymentMethodId)
                          ? filter.paymentMethodId
                          : null;
                      return _FilterDropdownPill<int?>(
                        icon: Icons.payments_outlined,
                        value: validMethodId,
                        isActive: validMethodId != null,
                        hint: l10n.transactionsFilterPaymentMethod,
                        items: <DropdownMenuItem<int?>>[
                          DropdownMenuItem<int?>(
                            child: Text(
                              l10n.transactionsFilterPaymentMethod,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          for (final method in methods)
                            DropdownMenuItem<int?>(
                              value: method.id,
                              child: Text(
                                method.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: cubit.setPaymentMethodFilter,
                      );
                    })(),
                    const SizedBox(width: 8),
                    _DateRangePill(
                      isActive: filter.from != null,
                      label: filter.from == null
                          ? l10n.transactionsFilterDateFrom
                          : '${AppDates.format(dateFormat, filter.from!)}'
                              ' — ${AppDates.format(dateFormat, filter.to ?? filter.from!)}',
                      onTap: () async {
                        final range = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                          initialDateRange: filter.from != null
                              ? DateTimeRange(
                                  start: filter.from!,
                                  end: filter.to ?? filter.from!,
                                )
                              : null,
                        );
                        if (range != null) {
                          cubit.setDateRange(range.start, range.end);
                        }
                      },
                    ),
                    if (!filter.isEmpty) ...<Widget>[
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: cubit.clearFilters,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: theme.colorScheme.error,
                        ),
                        icon: const Icon(Icons.close_rounded, size: 16),
                        label: Text(l10n.transactionsClearFilters),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TypePill extends StatelessWidget {
  const _TypePill({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.activeBg,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final Color activeBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Material(
      color: selected ? activeBg : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: selected && isDark
              ? activeColor.withValues(alpha: 0.55)
              : Colors.transparent,
          width: 1.1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 36,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color:
                  selected ? activeColor : theme.colorScheme.onSurfaceVariant,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

class _FilterDropdownPill<T> extends StatelessWidget {
  const _FilterDropdownPill({
    required this.icon,
    required this.value,
    required this.isActive,
    required this.hint,
    required this.items,
    required this.onChanged,
  });

  final IconData icon;
  final T value;
  final bool isActive;
  final String hint;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = isActive
        ? theme.colorScheme.primaryContainer
        : theme.colorScheme.surface;
    final border = isActive
        ? theme.colorScheme.primary.withValues(alpha: 0.45)
        : theme.colorScheme.outlineVariant;
    final fg = isActive
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;

    return Container(
      height: 36,
      padding: const EdgeInsetsDirectional.only(start: 10, end: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: fg),
          const SizedBox(width: 6),
          DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isDense: true,
              icon:
                  Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: fg),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
              selectedItemBuilder: (BuildContext context) => <Widget>[
                for (final item in items)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DefaultTextStyle.merge(
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: isActive
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface,
                        fontWeight:
                            isActive ? FontWeight.w700 : FontWeight.w500,
                      ),
                      child: item.child,
                    ),
                  ),
              ],
              hint: Text(
                hint,
                style: theme.textTheme.labelMedium?.copyWith(color: fg),
              ),
              // Fix: Elevate dropdown menu color in dark mode so it separates
              // cleanly from the dark cards directly underneath.
              dropdownColor: theme.brightness == Brightness.dark
                  ? theme.colorScheme.surfaceContainerHighest
                  : theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              items: items,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _DateRangePill extends StatelessWidget {
  const _DateRangePill({
    required this.isActive,
    required this.label,
    required this.onTap,
  });

  final bool isActive;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = isActive
        ? theme.colorScheme.primaryContainer
        : theme.colorScheme.surface;
    final border = isActive
        ? theme.colorScheme.primary.withValues(alpha: 0.45)
        : theme.colorScheme.outlineVariant;
    final fg = isActive
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.date_range_outlined, size: 16, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: isActive
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
