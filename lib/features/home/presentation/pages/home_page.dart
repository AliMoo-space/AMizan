import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:amizan/l10n/app_localizations.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/financial_period.dart';
import '../../../../domain/entities/period_summary.dart';
import '../../../../domain/entities/transaction.dart';
import '../../../../domain/services/period_rules.dart';
import '../../../../domain/services/transaction_stats.dart';
import '../../../categories/presentation/cubit/categories_cubit.dart';
import '../../../common/widgets/app_about_card.dart';
import '../../../common/widgets/app_snack_bar.dart';
import '../../../common/widgets/confirm_delete_dialog.dart';
import '../../../common/widgets/ledger_section.dart';
import '../../../payment_methods/presentation/cubit/payment_methods_cubit.dart';
import '../../../periods/presentation/cubit/periods_cubit.dart';
import '../../../periods/presentation/cubit/periods_state.dart';
import '../../../periods/presentation/pages/periods_page.dart';
import '../../../periods/presentation/pages/reset_period_page.dart';
import '../../../periods/presentation/widgets/edit_opening_balance_dialog.dart';
import '../../../periods/presentation/widgets/period_end_decision_sheet.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../../../recurring/presentation/cubit/recurring_cubit.dart';
import '../../../savings_goals/presentation/cubit/savings_goals_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../statistics/presentation/cubit/statistics_cubit.dart';
import '../../../suggestions/presentation/manager/suggestions_cubit.dart';
import '../../../transactions/presentation/cubit/transactions_cubit.dart';
import '../../../transactions/presentation/pages/transaction_details_page.dart';
import '../../../transactions/presentation/widgets/add_edit_transaction_sheet.dart';
import '../../../transactions/presentation/widgets/transaction_tile.dart';
import '../widgets/daily_spending_sheet.dart';

/// Simplified Home dashboard — Soft Minimal Obsidian & Sapphire identity.
///
/// Focuses strictly on three high-signal elements:
/// 1. Prominent tappable Available Balance hero card (with edit opening
///    balance affordance and Today's Spending highlight).
/// 2. Compact 2-column summary of active-period Income and Expenses.
/// 3. Short Recent Transactions list with a link to view all transactions.
///
/// Adding any transaction (Expense, Income, or Savings) happens through the
/// single unified central action button in [AppShell] (and the zero-state CTA).
///
/// Supports read-only pull-to-refresh without mutating, resetting, or
/// recreating any financial data.
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.onViewAllTransactions});

  /// Switches the shell to the Transactions tab.
  final VoidCallback? onViewAllTransactions;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Future<void>? _refreshFuture;
  final Set<int> _dismissingIds = <int>{};

  /// Strictly read-only reload of dashboard cubits from local repositories.
  /// Prevents duplicate concurrent refresh operations and never triggers
  /// overdue-period closing or recurring transaction generation.
  Future<void> _handleRefresh() {
    final inFlight = _refreshFuture;
    if (inFlight != null) return inFlight;

    final periodsCubit = context.read<PeriodsCubit>();
    final transactionsCubit = context.read<TransactionsCubit>();
    final categoriesCubit = context.read<CategoriesCubit>();
    final paymentMethodsCubit = context.read<PaymentMethodsCubit>();
    final statisticsCubit = context.read<StatisticsCubit>();
    final savingsGoalsCubit = context.read<SavingsGoalsCubit>();
    final settingsCubit = context.read<SettingsCubit>();
    SuggestionsCubit? suggestionsCubit;
    try {
      suggestionsCubit = context.read<SuggestionsCubit>();
    } catch (_) {
      suggestionsCubit = null;
    }
    RecurringCubit? recurringCubit;
    try {
      recurringCubit = context.read<RecurringCubit>();
    } catch (_) {
      recurringCubit = null;
    }

    final future = Future.wait<void>(<Future<void>>[
      periodsCubit.refresh(),
      transactionsCubit.refresh(),
      categoriesCubit.refresh(),
      paymentMethodsCubit.refresh(),
      statisticsCubit.refresh(),
      savingsGoalsCubit.refresh(),
      settingsCubit.refresh(),
      if (suggestionsCubit != null) suggestionsCubit.refresh(),
      if (recurringCubit != null) recurringCubit.refresh(),
    ]);
    _refreshFuture = future;
    future.whenComplete(() {
      if (identical(_refreshFuture, future)) {
        _refreshFuture = null;
      }
    });
    return future;
  }

  Future<void> _editOpeningBalance(
    BuildContext context, {
    required int? periodId,
    required int currentOpeningBalanceMinor,
    required String currencyCode,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final newOpening = await showEditOpeningBalanceDialog(
      context,
      currentOpeningBalanceMinor: currentOpeningBalanceMinor,
      currencyCode: currencyCode,
    );
    if (newOpening == null || !context.mounted) return;

    final periodsCubit = context.read<PeriodsCubit>();
    final settingsCubit = context.read<SettingsCubit>();
    final transactionsCubit = context.read<TransactionsCubit>();
    final statisticsCubit = context.read<StatisticsCubit>();

    final bool ok;
    if (periodId != null) {
      ok = await periodsCubit.updateActivePeriodOpeningBalance(
        periodId: periodId,
        openingBalanceMinor: newOpening,
      );
      if (ok) {
        await settingsCubit.refresh();
        await statisticsCubit.refresh();
      }
    } else {
      final start = AppDates.startOfDay(DateTime.now());
      ok = await periodsCubit.startFirstPeriod(
        startDate: start,
        endDate: PeriodRules.defaultEndDateFor(start),
        openingBalanceMinor: newOpening,
      );
      if (ok) {
        await settingsCubit.setDefaultOpeningBalance(newOpening);
        await Future.wait<void>(<Future<void>>[
          transactionsCubit.refresh(),
          statisticsCubit.refresh(),
        ]);
      }
    }
    if (!context.mounted) return;
    if (ok) {
      showSuccessSnackBar(context, l10n.periodOpeningBalanceUpdated);
    } else {
      showErrorSnackBar(
        context,
        periodErrorMessage(
          l10n,
          periodsCubit.state.errorCode ?? 'error_generic',
        ),
      );
    }
  }

  Future<void> _openAddTransaction(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final saved = await showAddEditTransactionSheet(context);
    if (saved == true && context.mounted) {
      showSuccessSnackBar(context, l10n.transactionsSaved);
    }
  }

  Future<void> _confirmLongPressDeleteTransaction(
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
    await _deleteRecentTransaction(context, transaction);
  }

  Future<void> _deleteRecentTransaction(
    BuildContext context,
    Transaction transaction,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final transactionsCubit = context.read<TransactionsCubit>();

    setState(() => _dismissingIds.add(transaction.id));
    final deleted = await transactionsCubit.deleteTransaction(transaction.id);
    if (mounted) {
      setState(() => _dismissingIds.remove(transaction.id));
    }
    if (!context.mounted) return;

    hideCurrentAppSnackBar();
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final settingsState = context.watch<SettingsCubit>().state;
    final currencyCode = settingsState.currencyCode;
    final hideBalance = settingsState.hideBalance;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemOverlayStyleOf(context),
      child: Scaffold(
        body: BlocBuilder<PeriodsCubit, PeriodsState>(
          builder: (BuildContext context, PeriodsState state) {
            final txCubit = context.watch<TransactionsCubit>();
            if (state.isLoading || txCubit.state.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            final overview = state.overview;
            final active = overview.activePeriod;
            final summary = overview.activeSummary;

            final categories =
                context.watch<CategoriesCubit>().state.categories;
            final paymentMethods =
                context.watch<PaymentMethodsCubit>().state.methods;
            final today = AppDates.startOfDay(DateTime.now());
            final activePeriodTxs = active == null
                ? const <Transaction>[]
                : txCubit.transactionsForPeriod(active.id);
            final recent = active == null
                ? const <Transaction>[]
                : txCubit
                    .recentForPeriod(active.id, limit: 5)
                    .where((Transaction t) => !_dismissingIds.contains(t.id))
                    .toList();
            final todayExpenseMinor = txCubit.expenseForDay(
              excludeIds: _dismissingIds,
            );
            final todayDailySummary = TransactionStats.dailySpendingSummary(
              periodTransactions: activePeriodTxs,
              categories: categories,
              day: today,
              activePeriod: active,
              availableBalanceMinor: overview.availableBalanceMinor,
              today: today,
              excludeIds: _dismissingIds,
            );
            final showPeriodEndBanner =
                active != null &&
                summary != null &&
                PeriodRules.isAtOrPastScheduledEnd(
                  activePeriod: active,
                  today: today,
                );
            final daysPastEnd = active == null
                ? 0
                : PeriodRules.daysPastScheduledEnd(
                    activePeriod: active,
                    today: today,
                  );
            final locale = Localizations.localeOf(context).languageCode;
            final shortDateFormat = DateFormat.MMMd(locale);
            final periodRangeText = active == null
                ? null
                : _formatPeriodRange(active, shortDateFormat, l10n);
            final periodStatusText = active == null
                ? null
                : _formatPeriodStatus(active, shortDateFormat, l10n);

            return SafeArea(
              bottom: false,
              child: RefreshIndicator(
                onRefresh: _handleRefresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
                  children: <Widget>[
                    _HomeHeader(
                      l10n: l10n,
                      hasActivePeriod: active != null,
                      activePeriodName: active?.name ?? l10n.periodsTitle,
                      periodSubtitle: periodRangeText,
                      periodStatusBadge: periodStatusText,
                      onTapBrand: () => showAppAboutSheet(context),
                      onTapPeriod: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PeriodsPage(),
                        ),
                      ),
                      onEndPeriod: active == null
                          ? null
                          : () => openResetPeriodFlow(context, active),
                    ),
                    if (showPeriodEndBanner) ...<Widget>[
                      const SizedBox(height: 14),
                      _PeriodEndAlertBanner(
                        summary: summary,
                        daysPastEnd: daysPastEnd,
                        scheduledEndText: AppDates.format(
                          shortDateFormat,
                          active.endDate!,
                        ),
                        onExtend: () => showPeriodEndDecisionSheet(
                          context,
                          summary: summary,
                          isEndAlert: true,
                        ),
                        onCloseAndNew: () => openResetPeriodFlow(
                          context,
                          active,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),

                    // 1. Prominent tappable Available Balance card with interactive today's spending.
                    _BalanceHeroCard(
                      label: l10n.availableBalance,
                      editHint: l10n.homeEditOpeningBalanceHint,
                      amountText: Money.format(
                        overview.availableBalanceMinor,
                        currencyCode: currencyCode,
                      ),
                      todayExpenseLabel: l10n.homeSpentToday,
                      todayExpenseText: Money.format(
                        todayExpenseMinor,
                        currencyCode: currencyCode,
                      ),
                      dailySummary: active == null ? null : todayDailySummary,
                      currencyCode: currencyCode,
                      hidden: hideBalance,
                      toggleTooltip: hideBalance
                          ? l10n.homeShowBalance
                          : l10n.homeHideBalance,
                      onTap: () => _editOpeningBalance(
                        context,
                        periodId: active?.id,
                        currentOpeningBalanceMinor:
                            summary?.openingBalanceMinor ??
                                settingsState.defaultOpeningBalanceMinor,
                        currencyCode: currencyCode,
                      ),
                      onTapDailySpending: active == null
                          ? null
                          : () => showDailySpendingSheet(context),
                      onToggleHidden: () =>
                          context.read<SettingsCubit>().toggleHideBalance(),
                    ),
                    const SizedBox(height: 14),

                    // 2. Compact summary of active-period Income and Expenses.
                    _CompactPeriodSummary(
                      incomeLabel: l10n.periodIncome,
                      incomeMinor: summary?.totalIncomeMinor ?? 0,
                      expenseLabel: l10n.periodExpense,
                      expenseMinor: summary?.totalExpenseMinor ?? 0,
                      currencyCode: currencyCode,
                      hidden: hideBalance,
                    ),
                    const SizedBox(height: 18),

                    // 3. Short Recent Transactions list (or clean zero state).
                    if (recent.isEmpty)
                      _ZeroTransactionsCard(
                        activePeriodName: active?.name,
                        periodRangeText: periodRangeText,
                        openingBalanceMinor: summary?.openingBalanceMinor ?? 0,
                        currencyCode: currencyCode,
                        hidden: hideBalance,
                        hasPastTransactions:
                            txCubit.state.transactions.isNotEmpty,
                        onAddTransaction: () => _openAddTransaction(context),
                        onEditOpeningBalance: () => _editOpeningBalance(
                          context,
                          periodId: active?.id,
                          currentOpeningBalanceMinor:
                              summary?.openingBalanceMinor ??
                                  settingsState.defaultOpeningBalanceMinor,
                          currencyCode: currencyCode,
                        ),
                        onViewAllTransactions: widget.onViewAllTransactions,
                      )
                    else
                      LedgerSection(
                        title: l10n.homeRecentTransactions,
                        padding: EdgeInsets.zero,
                        trailing: TextButton(
                          onPressed: widget.onViewAllTransactions,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                          ),
                          child: Text(l10n.homeViewAll),
                        ),
                        child: Column(
                          children: <Widget>[
                            for (var i = 0; i < recent.length; i++)
                              Dismissible(
                                key: ValueKey<int>(recent[i].id),
                                direction: DismissDirection.endToStart,
                                background: _SwipeDeleteBackground(
                                  alignment: AlignmentDirectional.centerEnd,
                                  label: l10n.commonDelete,
                                ),
                                onDismissed: (_) => _deleteRecentTransaction(
                                    context, recent[i]),
                                child: Material(
                                  color: Theme.of(context).colorScheme.surface,
                                  child: TransactionTile(
                                    transaction: recent[i],
                                    category: categories
                                        .where(
                                          (c) => c.id == recent[i].categoryId,
                                        )
                                        .firstOrNull,
                                    paymentMethod:
                                        recent[i].paymentMethodId == null
                                            ? null
                                            : paymentMethods
                                                .where(
                                                  (m) =>
                                                      m.id ==
                                                      recent[i].paymentMethodId,
                                                )
                                                .firstOrNull,
                                    currencyCode: currencyCode,
                                    showDivider: i < recent.length - 1,
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => TransactionDetailsPage(
                                          transaction: recent[i],
                                        ),
                                      ),
                                    ),
                                    onLongPress: () =>
                                        _confirmLongPressDeleteTransaction(
                                      context,
                                      recent[i],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _formatPeriodRange(
    FinancialPeriod period,
    DateFormat dateFormat,
    AppLocalizations l10n,
  ) {
    final start = AppDates.format(dateFormat, period.startDate);
    if (period.endDate == null) {
      return '$start — ${l10n.periodOpenEnded}';
    }
    return '$start — ${AppDates.format(dateFormat, period.endDate!)}';
  }

  String? _formatPeriodStatus(
    FinancialPeriod period,
    DateFormat dateFormat,
    AppLocalizations l10n,
  ) {
    final today = AppDates.startOfDay(DateTime.now());
    final start = AppDates.startOfDay(period.startDate);
    if (today.isBefore(start)) {
      return l10n.homePeriodStartsOn(AppDates.format(dateFormat, start));
    }
    final end =
        period.endDate == null ? null : AppDates.startOfDay(period.endDate!);
    if (end == null) return null;
    final remaining = end.difference(today).inDays;
    if (remaining == 0) return l10n.homePeriodEndsToday;
    if (remaining > 0) return l10n.homePeriodDaysLeft(remaining);
    return l10n.homePeriodOverdueDays(-remaining);
  }
}

/// Persistent end-of-cycle banner shown on Home when the active period has
/// reached or passed its scheduled end date, letting the user decide whether
/// to extend the current cycle or close it and start a new one.
class _PeriodEndAlertBanner extends StatelessWidget {
  const _PeriodEndAlertBanner({
    required this.summary,
    required this.daysPastEnd,
    required this.scheduledEndText,
    required this.onExtend,
    required this.onCloseAndNew,
  });

  final PeriodSummary summary;
  final int daysPastEnd;
  final String scheduledEndText;
  final VoidCallback onExtend;
  final VoidCallback onCloseAndNew;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isOverdue = daysPastEnd > 0;
    final accent =
        isOverdue ? theme.colorScheme.error : AppTheme.warningOf(context);
    final softBg = isOverdue
        ? AppTheme.expenseSoftOf(context)
        : AppTheme.warningSoftOf(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? Color.alphaBlend(
                accent.withValues(alpha: 0.14),
                theme.colorScheme.surface,
              )
            : Color.alphaBlend(
                accent.withValues(alpha: 0.08),
                theme.colorScheme.surface,
              ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.50 : 0.36),
          width: 1.25,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: softBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  isOverdue
                      ? Icons.event_busy_rounded
                      : Icons.event_available_rounded,
                  size: 20,
                  color: accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      isOverdue
                          ? l10n.periodEndAlertOverdueTitle
                          : l10n.periodEndAlertTodayTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isOverdue
                          ? l10n.periodEndBannerOverdueBody(
                              summary.period.name,
                              scheduledEndText,
                            )
                          : l10n.periodEndBannerTodayBody(summary.period.name),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: onExtend,
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                  ),
                  icon: const Icon(Icons.update_rounded, size: 17),
                  label: Text(
                    l10n.periodExtendAction,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onCloseAndNew,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accent,
                    side: BorderSide(color: accent.withValues(alpha: 0.50)),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                  ),
                  icon: const Icon(Icons.restart_alt_rounded, size: 17),
                  label: Text(
                    l10n.periodEndCloseShort,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Compact top greeting header with brand tag and optional active-period chip.
class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.l10n,
    this.hasActivePeriod = false,
    this.activePeriodName,
    this.periodSubtitle,
    this.periodStatusBadge,
    this.onTapBrand,
    this.onTapPeriod,
    this.onEndPeriod,
  });

  final AppLocalizations l10n;
  final bool hasActivePeriod;
  final String? activePeriodName;
  final String? periodSubtitle;
  final String? periodStatusBadge;
  final VoidCallback? onTapBrand;
  final VoidCallback? onTapPeriod;
  final VoidCallback? onEndPeriod;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final incomeColor = AppTheme.incomeOf(context);
    final greeting = DateTime.now().hour < 12
        ? l10n.homeGreetingMorning
        : l10n.homeGreetingEvening;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Tooltip(
                  message: l10n.aboutSheetTooltip,
                  child: InkWell(
                    onTap: onTapBrand,
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(2, 2, 6, 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          // Fix: Paint the icon border in foregroundDecoration so
                          // the opaque app icon image does not clip its corners.
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            foregroundDecoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: theme.colorScheme.outlineVariant
                                    .withValues(alpha: 0.7),
                                width: 0.8,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(
                              'assets/icons/app_icon.png',
                              fit: BoxFit.cover,
                              errorBuilder: (
                                BuildContext context,
                                Object error,
                                StackTrace? stackTrace,
                              ) =>
                                  Icon(
                                Icons.account_balance_wallet_rounded,
                                size: 15,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  l10n.appTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w800,
                                    height: 1.1,
                                  ),
                                ),
                                Text(
                                  l10n.aboutDeveloperByline,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontSize: 10.5,
                                    height: 1.15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (activePeriodName != null && onTapPeriod != null) ...<Widget>[
              const SizedBox(width: 8),
              Material(
                color: theme.colorScheme.surfaceContainerHighest,
                shape: StadiumBorder(
                  side: BorderSide(color: theme.dividerColor, width: 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTapPeriod,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      10,
                      5,
                      6,
                      5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (hasActivePeriod)
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: incomeColor,
                              shape: BoxShape.circle,
                            ),
                          )
                        else
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 13,
                            color: theme.colorScheme.primary,
                          ),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 118),
                          child: Text(
                            activePeriodName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Text(
          greeting,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                periodSubtitle == null
                    ? l10n.homeSummaryTitle
                    : periodStatusBadge == null
                        ? periodSubtitle!
                        : '$periodSubtitle • $periodStatusBadge',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (onEndPeriod != null) ...<Widget>[
              const SizedBox(width: 8),
              Material(
                color: theme.colorScheme.primaryContainer,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: theme.colorScheme.primary.withValues(alpha: 0.22),
                    width: 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onEndPeriod,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.restart_alt_rounded,
                          size: 14,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          l10n.periodEndAction,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Tappable Sapphire hero card showing Available Balance (with an edit
/// opening balance affordance) and an interactive Today's Spending panel.
class _BalanceHeroCard extends StatelessWidget {
  const _BalanceHeroCard({
    required this.label,
    required this.editHint,
    required this.amountText,
    required this.todayExpenseLabel,
    required this.todayExpenseText,
    required this.dailySummary,
    required this.currencyCode,
    required this.hidden,
    required this.toggleTooltip,
    required this.onTap,
    required this.onTapDailySpending,
    required this.onToggleHidden,
  });

  final String label;
  final String editHint;
  final String amountText;
  final String todayExpenseLabel;
  final String todayExpenseText;
  final DailySpendingSummary? dailySummary;
  final String currencyCode;
  final bool hidden;
  final String toggleTooltip;
  final VoidCallback onTap;
  final VoidCallback? onTapDailySpending;
  final VoidCallback onToggleHidden;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      decoration: AppTheme.heroCardDecoration(context, radius: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            splashColor: Colors.white.withValues(alpha: 0.12),
            highlightColor: Colors.white.withValues(alpha: 0.06),
            child: Stack(
              children: <Widget>[
                PositionedDirectional(
                  top: -36,
                  end: -28,
                  child: Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(
                        alpha: isDark ? 0.05 : 0.10,
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  bottom: -48,
                  start: -24,
                  child: Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(
                        alpha: isDark ? 0.03 : 0.06,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 16, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.account_balance_rounded,
                            size: 16,
                            color: Colors.white.withValues(alpha: 0.84),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Flexible(
                            flex: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    Icons.edit_outlined,
                                    size: 14,
                                    color: Colors.white.withValues(alpha: 0.92),
                                  ),
                                  const SizedBox(width: 4),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 110,
                                    ),
                                    child: Text(
                                      editHint,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: Colors.white.withValues(
                                          alpha: 0.92,
                                        ),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                            clipBehavior: Clip.antiAlias,
                            child: IconButton(
                              onPressed: onToggleHidden,
                              tooltip: toggleTooltip,
                              style: IconButton.styleFrom(
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
                              padding: const EdgeInsets.all(6),
                              icon: Icon(
                                hidden
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 19,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          hidden ? '••••••' : amountText,
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.displaySmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: hidden ? 3 : null,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _TodaySpendingHeroStrip(
                        label: todayExpenseLabel,
                        amountText: todayExpenseText,
                        dailySummary: dailySummary,
                        currencyCode: currencyCode,
                        hidden: hidden,
                        onTap: onTapDailySpending,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive Today's Spending strip inside the Balance hero card showing
/// today's total, transaction count, safe daily limit progress, and remaining
/// allowance — tapping opens the full Daily Spending Breakdown sheet.
class _TodaySpendingHeroStrip extends StatelessWidget {
  const _TodaySpendingHeroStrip({
    required this.label,
    required this.amountText,
    required this.dailySummary,
    required this.currencyCode,
    required this.hidden,
    required this.onTap,
  });

  final String label;
  final String amountText;
  final DailySpendingSummary? dailySummary;
  final String currencyCode;
  final bool hidden;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final summary = dailySummary;
    final safeLimit = summary?.safeDailyAllowanceMinor;
    final remaining = summary?.remainingAllowanceMinor;
    final ratio = (summary?.allowanceUsageRatio ?? 0).clamp(0.0, 1.0);

    final Color progressColor = switch (summary?.status) {
      DailySpendingStatus.overLimit => const Color(0xFFFDA4AF),
      DailySpendingStatus.nearLimit => const Color(0xFFFCD34D),
      _ => const Color(0xFF6EE7B7),
    };

    return Material(
      color: Colors.white.withValues(alpha: isDark ? 0.08 : 0.14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.20),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.white.withValues(alpha: 0.14),
        highlightColor: Colors.white.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.today_rounded,
                      size: 16,
                      color: Colors.white.withValues(alpha: 0.94),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (!hidden &&
                            summary != null &&
                            summary.transactionCount > 0) ...<Widget>[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${summary.transactionCount}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        hidden ? '••••' : amountText,
                        textDirection: TextDirection.ltr,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: hidden ? 2 : null,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ),
                  if (onTap != null) ...<Widget>[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: Colors.white.withValues(alpha: 0.80),
                    ),
                  ],
                ],
              ),
              if (!hidden && summary != null) ...<Widget>[
                if (safeLimit != null) ...<Widget>[
                  const SizedBox(height: 9),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 5,
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.dailySpendingSafeLimitShort(
                            Money.format(safeLimit, currencyCode: currencyCode),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.86),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (remaining != null) ...<Widget>[
                        const SizedBox(width: 8),
                        Text(
                          remaining >= 0
                              ? l10n.dailySpendingRemainingShort(
                                  Money.format(
                                    remaining,
                                    currencyCode: currencyCode,
                                  ),
                                )
                              : l10n.dailySpendingOverShort(
                                  Money.format(
                                    -remaining,
                                    currencyCode: currencyCode,
                                  ),
                                ),
                          maxLines: 1,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: progressColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ],
                  ),
                ] else if (summary.averageDailyExpenseMinor > 0) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    l10n.dailySpendingAverageShort(
                      Money.format(
                        summary.averageDailyExpenseMinor,
                        currencyCode: currencyCode,
                      ),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.84),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Dual tinted summary cards for active-period Income (emerald) and
/// Expenses (crimson), giving clear at-a-glance visual separation.
class _CompactPeriodSummary extends StatelessWidget {
  const _CompactPeriodSummary({
    required this.incomeLabel,
    required this.incomeMinor,
    required this.expenseLabel,
    required this.expenseMinor,
    required this.currencyCode,
    required this.hidden,
  });

  final String incomeLabel;
  final int incomeMinor;
  final String expenseLabel;
  final int expenseMinor;
  final String currencyCode;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final incomeColor = AppTheme.incomeOf(context);
    final incomeSoft = AppTheme.incomeSoftOf(context);
    final expenseColor = theme.colorScheme.error;
    final expenseSoft = AppTheme.expenseSoftOf(context);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _SummaryMetricCard(
              label: incomeLabel,
              amount: hidden
                  ? '••••'
                  : Money.format(incomeMinor, currencyCode: currencyCode),
              color: incomeColor,
              softColor: incomeSoft,
              surfaceColor: isDark
                  ? Color.alphaBlend(
                      incomeColor.withValues(alpha: 0.08),
                      theme.colorScheme.surface,
                    )
                  : Color.alphaBlend(
                      incomeColor.withValues(alpha: 0.05),
                      theme.colorScheme.surface,
                    ),
              borderColor: incomeColor.withValues(alpha: isDark ? 0.34 : 0.28),
              icon: Icons.south_west_rounded,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _SummaryMetricCard(
              label: expenseLabel,
              amount: hidden
                  ? '••••'
                  : Money.format(expenseMinor, currencyCode: currencyCode),
              color: expenseColor,
              softColor: expenseSoft,
              surfaceColor: isDark
                  ? Color.alphaBlend(
                      expenseColor.withValues(alpha: 0.08),
                      theme.colorScheme.surface,
                    )
                  : Color.alphaBlend(
                      expenseColor.withValues(alpha: 0.05),
                      theme.colorScheme.surface,
                    ),
              borderColor: expenseColor.withValues(alpha: isDark ? 0.34 : 0.28),
              icon: Icons.north_east_rounded,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetricCard extends StatelessWidget {
  const _SummaryMetricCard({
    required this.label,
    required this.amount,
    required this.color,
    required this.softColor,
    required this.surfaceColor,
    required this.borderColor,
    required this.icon,
  });

  final String label;
  final String amount;
  final Color color;
  final Color softColor;
  final Color surfaceColor;
  final Color borderColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: AppTheme.cardDecoration(
        context,
        radius: 18,
        color: surfaceColor,
        borderColor: borderColor,
        borderWidth: 1.25,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: softColor,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 15, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              amount,
              textDirection: TextDirection.ltr,
              style: theme.textTheme.titleMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Designed zero-transactions state when the active period has no entries yet.
class _ZeroTransactionsCard extends StatelessWidget {
  const _ZeroTransactionsCard({
    this.activePeriodName,
    this.periodRangeText,
    required this.openingBalanceMinor,
    required this.currencyCode,
    required this.hidden,
    this.hasPastTransactions = false,
    required this.onAddTransaction,
    this.onEditOpeningBalance,
    this.onViewAllTransactions,
  });

  final String? activePeriodName;
  final String? periodRangeText;
  final int openingBalanceMinor;
  final String currencyCode;
  final bool hidden;
  final bool hasPastTransactions;
  final VoidCallback onAddTransaction;
  final VoidCallback? onEditOpeningBalance;
  final VoidCallback? onViewAllTransactions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final incomeColor = AppTheme.incomeOf(context);
    final formattedOpening = hidden
        ? '••••'
        : Money.format(openingBalanceMinor, currencyCode: currencyCode);
    final cardDecoration = AppTheme.cardDecoration(context, radius: 22);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: cardDecoration.color,
        borderRadius: cardDecoration.borderRadius,
        boxShadow: cardDecoration.boxShadow,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: cardDecoration.borderRadius,
        border: cardDecoration.border,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          PositionedDirectional(
            top: -42,
            end: -32,
            child: Container(
              width: 132,
              height: 132,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.primary.withValues(
                  alpha: isDark ? 0.08 : 0.05,
                ),
              ),
            ),
          ),
          PositionedDirectional(
            bottom: -46,
            start: -30,
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: incomeColor.withValues(
                  alpha: isDark ? 0.06 : 0.045,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            child: Column(
              children: <Widget>[
                if (activePeriodName != null) ...<Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.incomeSoftOf(context),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: incomeColor.withValues(
                          alpha: isDark ? 0.30 : 0.24,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.flag_rounded,
                          size: 14,
                          color: incomeColor,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            periodRangeText == null
                                ? l10n.homeNewPeriodReadyBadge
                                : '${l10n.homeNewPeriodReadyBadge} • $periodRangeText',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: incomeColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                SizedBox(
                  width: 68,
                  height: 68,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer.withValues(
                            alpha: isDark ? 0.45 : 0.65,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: theme.colorScheme.primary.withValues(
                              alpha: isDark ? 0.28 : 0.18,
                            ),
                          ),
                        ),
                        child: Icon(
                          Icons.receipt_long_rounded,
                          size: 30,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      PositionedDirectional(
                        bottom: 0,
                        end: 0,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.colorScheme.surface,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            Icons.add_rounded,
                            size: 14,
                            color: theme.colorScheme.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.homeZeroTransactionsTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: Text(
                    l10n.homeZeroTransactionsBody(formattedOpening),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onAddTransaction,
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.colorScheme.primaryContainer,
                      foregroundColor: isDark
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onPrimaryContainer,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      side: BorderSide(
                        color: theme.colorScheme.primary.withValues(
                          alpha: isDark ? 0.34 : 0.24,
                        ),
                        width: 1.1,
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 19),
                    label: Text(
                      l10n.homeAddFirstTransaction,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                if (onEditOpeningBalance != null) ...<Widget>[
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: onEditOpeningBalance,
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.primary,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(
                      l10n.periodEditOpeningBalanceTitle,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
                if (hasPastTransactions &&
                    onViewAllTransactions != null) ...<Widget>[
                  const SizedBox(height: 2),
                  TextButton.icon(
                    onPressed: onViewAllTransactions,
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.onSurfaceVariant,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.history_rounded, size: 16),
                    label: Text(
                      l10n.homeViewHistory,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Destructive swipe background revealed behind a recent transaction row
/// as the user drags it horizontally to delete.
class _SwipeDeleteBackground extends StatelessWidget {
  const _SwipeDeleteBackground({
    required this.alignment,
    required this.label,
  });

  final AlignmentGeometry alignment;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.error,
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.delete_outline_rounded,
            color: theme.colorScheme.onError,
            size: 22,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onError,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
