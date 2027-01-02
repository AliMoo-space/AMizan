import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:amizan/l10n/app_localizations.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/category_icons.dart';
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

/// All transactions, opened from Home's "View all" button.
///
/// Features simplified, effortless expense-tracking filters:
/// 1. Search bar + Filter Sheet button (with active-filter count badge) + Sort.
/// 2. 1-tap Type pills (All / Expense / Income).
/// 3. 1-tap Quick Time Scope chips (This cycle / Today / Last 7 days / All).
/// 4. Removable Active Filter chips for Category, Payment Method, Archived
///    Period, or Custom Date Range.
/// 5. Clear filtered summary card with transaction count, income & expenses.
class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = context.read<TransactionsCubit>().state.filter.query;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    final periodsOverview = context.watch<PeriodsCubit>().state.overview;
    final periods =
        periodsOverview.allSummaries.map((s) => s.period).toList();
    final activePeriodId = periodsOverview.activePeriod?.id;
    final categories = context.watch<CategoriesCubit>().state.categories;
    final methods = context.watch<PaymentMethodsCubit>().state.methods;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.transactionsTitle),
        actions: <Widget>[
          BlocBuilder<TransactionsCubit, TransactionsState>(
            builder: (BuildContext context, TransactionsState state) {
              final extraCount = _countExtraFilters(
                state.filter,
                activePeriodId: activePeriodId,
              );
              return IconButton(
                tooltip: l10n.transactionsFilterButton,
                onPressed: periods.isEmpty
                    ? null
                    : () => _openFilterSheet(
                        context,
                        current: state.filter,
                        periods: periods,
                        activePeriodId: activePeriodId,
                        categories: categories,
                        methods: methods,
                      ),
                icon: Badge(
                  isLabelVisible: extraCount > 0,
                  label: Text('$extraCount'),
                  child: const Icon(Icons.tune_rounded),
                ),
              );
            },
          ),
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
          if (periods.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long_outlined,
              title: l10n.transactionsEmptyTitle,
              body: l10n.transactionsNoPeriod,
            );
          }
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
              _SimplifiedFilterBar(
                searchController: _searchController,
                periods: periods,
                activePeriodId: activePeriodId,
                categories: categories,
                methods: methods,
                onOpenFilterSheet: () => _openFilterSheet(
                  context,
                  current: state.filter,
                  periods: periods,
                  activePeriodId: activePeriodId,
                  categories: categories,
                  methods: methods,
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.search_off_outlined,
                        title: l10n.transactionsNoResults,
                        body: state.filter.isEmpty
                            ? l10n.transactionsEmptyBody
                            : l10n.transactionsClearFilters,
                        action: !state.filter.isEmpty
                            ? OutlinedButton.icon(
                                onPressed: () {
                                  _searchController.clear();
                                  context
                                      .read<TransactionsCubit>()
                                      .clearFilters();
                                },
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                                label: Text(l10n.transactionsClearFilters),
                              )
                            : null,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(top: 6, bottom: 96),
                        itemCount: groups.length + 1,
                        itemBuilder: (BuildContext context, int index) {
                          if (index == 0) {
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                              child: _FilteredSummaryBar(
                                count: filtered.length,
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

  static int _countExtraFilters(
    TransactionFilter filter, {
    required int? activePeriodId,
  }) {
    var count = 0;
    if (filter.categoryId != null) count++;
    if (filter.paymentMethodId != null) count++;
    final isCustomRange = filter.from != null &&
        !_isTodayScope(filter) &&
        !_isLast7DaysScope(filter);
    if (isCustomRange) count++;
    final isArchivedPeriod =
        filter.periodId != null && filter.periodId != activePeriodId;
    if (isArchivedPeriod) count++;
    return count;
  }

  static bool _isTodayScope(TransactionFilter filter) {
    if (filter.from == null || filter.to == null) return false;
    final today = AppDates.startOfDay(DateTime.now());
    return AppDates.isSameDay(filter.from!, today) &&
        AppDates.isSameDay(filter.to!, today);
  }

  static bool _isLast7DaysScope(TransactionFilter filter) {
    if (filter.from == null || filter.to == null) return false;
    final today = AppDates.startOfDay(DateTime.now());
    final weekAgo = AppDates.addDays(today, -6);
    return AppDates.isSameDay(filter.from!, weekAgo) &&
        AppDates.isSameDay(filter.to!, today);
  }

  Future<void> _openFilterSheet(
    BuildContext context, {
    required TransactionFilter current,
    required List<FinancialPeriod> periods,
    required int? activePeriodId,
    required List<Category> categories,
    required List<PaymentMethod> methods,
  }) async {
    final result = await showModalBottomSheet<TransactionFilter>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        final theme = Theme.of(sheetContext);
        final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.86;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Material(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            clipBehavior: Clip.antiAlias,
            child: _TransactionsFilterSheet(
              initial: current,
              periods: periods,
              activePeriodId: activePeriodId,
              categories: categories,
              methods: methods,
            ),
          ),
        );
      },
    );
    if (result != null && context.mounted) {
      context.read<TransactionsCubit>().updateFilter(result);
    }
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
          expenseMinor: group.expenseMinor,
          incomeMinor: group.incomeMinor,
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
                            (c) => c.id == group.transactions[i].categoryId,
                          )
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
    required this.count,
    required this.incomeMinor,
    required this.expenseMinor,
    required this.savingsMinor,
    required this.showSavings,
    required this.currencyCode,
  });

  final int count;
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
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    l10n.transactionsCountLabel(count),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
          ),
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
                  textDirection: TextDirection.ltr,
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

class _SimplifiedFilterBar extends StatelessWidget {
  const _SimplifiedFilterBar({
    required this.searchController,
    required this.periods,
    required this.activePeriodId,
    required this.categories,
    required this.methods,
    required this.onOpenFilterSheet,
  });

  final TextEditingController searchController;
  final List<FinancialPeriod> periods;
  final int? activePeriodId;
  final List<Category> categories;
  final List<PaymentMethod> methods;
  final VoidCallback onOpenFilterSheet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final dateFormat = DateFormat.MMMd(locale);

    return BlocBuilder<TransactionsCubit, TransactionsState>(
      builder: (BuildContext context, TransactionsState state) {
        final cubit = context.read<TransactionsCubit>();
        final filter = state.filter;
        final isToday = _TransactionsPageState._isTodayScope(filter);
        final isLast7 = _TransactionsPageState._isLast7DaysScope(filter);
        final isThisPeriod =
            filter.periodId != null &&
            filter.periodId == activePeriodId &&
            filter.from == null &&
            filter.to == null;
        final isAllPeriods =
            filter.periodId == null && filter.from == null && filter.to == null;

        final selectedCategory = filter.categoryId == null
            ? null
            : categories
                  .where((Category c) => c.id == filter.categoryId)
                  .firstOrNull;
        final selectedMethod = filter.paymentMethodId == null
            ? null
            : methods
                  .where((PaymentMethod m) => m.id == filter.paymentMethodId)
                  .firstOrNull;
        final archivedPeriod =
            filter.periodId != null && filter.periodId != activePeriodId
                ? periods
                      .where((FinancialPeriod p) => p.id == filter.periodId)
                      .firstOrNull
                : null;
        final hasCustomDateRange = filter.from != null && !isToday && !isLast7;

        final hasActiveExtras =
            selectedCategory != null ||
            selectedMethod != null ||
            archivedPeriod != null ||
            hasCustomDateRange;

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // 1. Search bar with quick clear button
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: TextField(
                  controller: searchController,
                  inputFormatters: const <TextInputFormatter>[
                    DigitNormalizingFormatter(),
                  ],
                  decoration: InputDecoration(
                    hintText: l10n.transactionsSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: filter.query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              searchController.clear();
                              cubit.setQuery('');
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                  ),
                  onChanged: cubit.setQuery,
                ),
              ),

              // 2. Type pills (All / Expense / Income)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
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

              // 3. 1-tap quick scope chips + Filter sheet pill
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: <Widget>[
                    if (activePeriodId != null) ...<Widget>[
                      _QuickScopeChip(
                        label: l10n.transactionsQuickThisPeriod,
                        selected: isThisPeriod,
                        onTap: () => cubit.updateFilter(
                          filter.copyWith(
                            periodId: activePeriodId,
                            clearFrom: true,
                            clearTo: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    _QuickScopeChip(
                      label: l10n.transactionsQuickToday,
                      selected: isToday,
                      onTap: () {
                        final today = AppDates.startOfDay(DateTime.now());
                        cubit.updateFilter(
                          filter.copyWith(
                            clearPeriod: true,
                            from: today,
                            to: today,
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 6),
                    _QuickScopeChip(
                      label: l10n.transactionsQuickLast7Days,
                      selected: isLast7,
                      onTap: () {
                        final today = AppDates.startOfDay(DateTime.now());
                        cubit.updateFilter(
                          filter.copyWith(
                            clearPeriod: true,
                            from: AppDates.addDays(today, -6),
                            to: today,
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 6),
                    _QuickScopeChip(
                      label: l10n.transactionsFilterAllPeriods,
                      selected: isAllPeriods,
                      onTap: () => cubit.updateFilter(
                        filter.copyWith(
                          clearPeriod: true,
                          clearFrom: true,
                          clearTo: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(
                        Icons.tune_rounded,
                        size: 16,
                        color: hasActiveExtras
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      label: Text(l10n.transactionsFilterButton),
                      side: BorderSide(
                        color: hasActiveExtras
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                      ),
                      backgroundColor: hasActiveExtras
                          ? theme.colorScheme.primaryContainer
                          : theme.colorScheme.surface,
                      labelStyle: theme.textTheme.labelMedium?.copyWith(
                        color: hasActiveExtras
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                      onPressed: onOpenFilterSheet,
                    ),
                  ],
                ),
              ),

              // 4. Removable active extra filter chips (only when active)
              if (hasActiveExtras) ...<Widget>[
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: <Widget>[
                      if (archivedPeriod != null)
                        _ActiveFilterChip(
                          icon: Icons.calendar_today_rounded,
                          label: archivedPeriod.name,
                          onRemove: () => cubit.setPeriodFilter(activePeriodId),
                        ),
                      if (selectedCategory != null)
                        _ActiveFilterChip(
                          icon: CategoryIcons.fromName(selectedCategory.icon),
                          label: selectedCategory.name,
                          tintColor: AppTheme.categoryColorOf(
                            context,
                            selectedCategory.color,
                          ),
                          onRemove: () => cubit.setCategoryFilter(null),
                        ),
                      if (selectedMethod != null)
                        _ActiveFilterChip(
                          icon: CategoryIcons.paymentMethodIcon(
                            selectedMethod.type.name,
                          ),
                          label: selectedMethod.name,
                          onRemove: () => cubit.setPaymentMethodFilter(null),
                        ),
                      if (hasCustomDateRange)
                        _ActiveFilterChip(
                          icon: Icons.date_range_rounded,
                          label:
                              '${AppDates.format(dateFormat, filter.from!)} — '
                              '${AppDates.format(dateFormat, filter.to ?? filter.from!)}',
                          onRemove: () => cubit.setDateRange(null, null),
                        ),
                      TextButton.icon(
                        onPressed: () {
                          searchController.clear();
                          cubit.clearFilters();
                        },
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: theme.colorScheme.error,
                        ),
                        icon: const Icon(Icons.close_rounded, size: 15),
                        label: Text(l10n.transactionsClearFilters),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _QuickScopeChip extends StatelessWidget {
  const _QuickScopeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      side: BorderSide(
        color: selected
            ? theme.colorScheme.primary
            : theme.colorScheme.outlineVariant,
        width: selected ? 1.4 : 1,
      ),
      backgroundColor: theme.colorScheme.surface,
      selectedColor: theme.colorScheme.primaryContainer,
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: selected
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurfaceVariant,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _ActiveFilterChip extends StatelessWidget {
  const _ActiveFilterChip({
    required this.icon,
    required this.label,
    required this.onRemove,
    this.tintColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onRemove;
  final Color? tintColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = tintColor ?? theme.colorScheme.primary;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6),
      child: InputChip(
        visualDensity: VisualDensity.compact,
        avatar: Icon(icon, size: 15, color: color),
        label: Text(label),
        deleteIcon: Icon(Icons.close_rounded, size: 15, color: color),
        onDeleted: onRemove,
        backgroundColor: color.withValues(
          alpha: theme.brightness == Brightness.dark ? 0.18 : 0.11,
        ),
        side: BorderSide(color: color.withValues(alpha: 0.35)),
        labelStyle: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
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

/// Spacious, organized bottom sheet for choosing Period, Category, Payment
/// Method, and Custom Date Range without cluttered horizontal dropdowns.
class _TransactionsFilterSheet extends StatefulWidget {
  const _TransactionsFilterSheet({
    required this.initial,
    required this.periods,
    required this.activePeriodId,
    required this.categories,
    required this.methods,
  });

  final TransactionFilter initial;
  final List<FinancialPeriod> periods;
  final int? activePeriodId;
  final List<Category> categories;
  final List<PaymentMethod> methods;

  @override
  State<_TransactionsFilterSheet> createState() =>
      _TransactionsFilterSheetState();
}

class _TransactionsFilterSheetState extends State<_TransactionsFilterSheet> {
  late int? _periodId;
  late int? _categoryId;
  late int? _paymentMethodId;
  late DateTime? _from;
  late DateTime? _to;

  @override
  void initState() {
    super.initState();
    _periodId = widget.initial.periodId;
    _categoryId = widget.initial.categoryId;
    _paymentMethodId = widget.initial.paymentMethodId;
    _from = widget.initial.from;
    _to = widget.initial.to;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final dateFormat = DateFormat.yMMMd(locale);

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 2),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 8, 8),
            child: Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.transactionsFilterSheetTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _periodId = widget.activePeriodId;
                    _categoryId = null;
                    _paymentMethodId = null;
                    _from = null;
                    _to = null;
                  }),
                  child: Text(l10n.transactionsFilterReset),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // Period section
                  Text(
                    l10n.transactionsFilterPeriod,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      ChoiceChip(
                        label: Text(l10n.transactionsFilterAllPeriods),
                        selected: _periodId == null,
                        onSelected: (_) => setState(() => _periodId = null),
                      ),
                      for (final period in widget.periods)
                        ChoiceChip(
                          label: Text(period.name),
                          selected: _periodId == period.id,
                          onSelected: (_) =>
                              setState(() => _periodId = period.id),
                        ),
                    ],
                  ),
                  if (widget.categories.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 18),
                    Text(
                      l10n.transactionsFilterCategory,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        ChoiceChip(
                          label: Text(l10n.commonAll),
                          selected: _categoryId == null,
                          onSelected: (_) => setState(() => _categoryId = null),
                        ),
                        for (final cat in widget.categories)
                          (() {
                            final catColor = AppTheme.categoryColorOf(
                              context,
                              cat.color,
                            );
                            final selected = _categoryId == cat.id;
                            return ChoiceChip(
                              avatar: Icon(
                                CategoryIcons.fromName(cat.icon),
                                size: 16,
                                color: catColor,
                              ),
                              label: Text(cat.name),
                              selected: selected,
                              side: BorderSide(
                                color: selected
                                    ? catColor
                                    : theme.colorScheme.outlineVariant,
                              ),
                              onSelected: (_) => setState(
                                () => _categoryId = selected ? null : cat.id,
                              ),
                            );
                          })(),
                      ],
                    ),
                  ],
                  if (widget.methods.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 18),
                    Text(
                      l10n.transactionsFilterPaymentMethod,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        ChoiceChip(
                          label: Text(l10n.commonAll),
                          selected: _paymentMethodId == null,
                          onSelected: (_) =>
                              setState(() => _paymentMethodId = null),
                        ),
                        for (final method in widget.methods)
                          ChoiceChip(
                            avatar: Icon(
                              CategoryIcons.paymentMethodIcon(method.type.name),
                              size: 16,
                            ),
                            label: Text(method.name),
                            selected: _paymentMethodId == method.id,
                            onSelected: (_) => setState(
                              () => _paymentMethodId =
                                  _paymentMethodId == method.id
                                      ? null
                                      : method.id,
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    l10n.transactionsFilterDateRange,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    dense: true,
                    tileColor: theme.inputDecorationTheme.fillColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: theme.colorScheme.outline),
                    ),
                    leading: Icon(
                      Icons.date_range_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(
                      _from == null
                          ? l10n.transactionsFilterPickRange
                          : '${AppDates.format(dateFormat, _from!)} — '
                              '${AppDates.format(dateFormat, _to ?? _from!)}',
                    ),
                    trailing: _from != null
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () => setState(() {
                              _from = null;
                              _to = null;
                            }),
                          )
                        : null,
                    onTap: () async {
                      final range = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                        initialDateRange: _from != null
                            ? DateTimeRange(
                                start: _from!,
                                end: _to ?? _from!,
                              )
                            : null,
                      );
                      if (range != null && mounted) {
                        setState(() {
                          _from = range.start;
                          _to = range.end;
                        });
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(
                  widget.initial.copyWith(
                    periodId: _periodId,
                    clearPeriod: _periodId == null,
                    categoryId: _categoryId,
                    clearCategory: _categoryId == null,
                    paymentMethodId: _paymentMethodId,
                    clearPaymentMethod: _paymentMethodId == null,
                    from: _from,
                    clearFrom: _from == null,
                    to: _to,
                    clearTo: _to == null,
                  ),
                ),
                child: Text(l10n.transactionsFilterApply),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
