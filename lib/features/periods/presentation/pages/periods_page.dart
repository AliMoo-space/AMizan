import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:amizan/l10n/app_localizations.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/period_summary.dart';
import '../../../common/widgets/app_snack_bar.dart';
import '../../../common/widgets/empty_state.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../statistics/presentation/cubit/statistics_cubit.dart';
import '../../../transactions/presentation/cubit/transactions_cubit.dart';
import '../../presentation/cubit/periods_cubit.dart';
import '../cubit/periods_state.dart';
import '../widgets/edit_opening_balance_dialog.dart';
import '../widgets/period_end_decision_sheet.dart';
import '../widgets/period_error_text.dart';
import '../widgets/rename_period_dialog.dart';
import 'reset_period_page.dart';
import 'start_first_period_page.dart';

/// Financial history: every period with its income, expenses, net
/// movement and transaction count. Past periods stay reviewable
/// forever; nothing here is editable, so history is never rewritten.
class PeriodsPage extends StatelessWidget {
  const PeriodsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final dateFormat = DateFormat.yMMMd(locale);
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    final activePeriod = context
        .watch<PeriodsCubit>()
        .state
        .overview
        .activePeriod;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.periodHistoryTitle),
        actions: <Widget>[
          if (activePeriod != null)
            IconButton(
              icon: const Icon(Icons.restart_alt_rounded),
              tooltip: l10n.periodEndAndStartNew,
              onPressed: () => openResetPeriodFlow(context, activePeriod),
            ),
        ],
      ),
      body: BlocBuilder<PeriodsCubit, PeriodsState>(
        builder: (BuildContext context, PeriodsState state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final summaries = state.overview.allSummaries;
          if (summaries.isEmpty) {
            return EmptyState(
              icon: Icons.history_outlined,
              title: l10n.periodsEmptyTitle,
              body: l10n.periodsEmptyBody,
              action: FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const StartFirstPeriodPage(),
                  ),
                ),
                icon: const Icon(Icons.play_arrow_outlined),
                label: Text(l10n.homeStartPeriodButton),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: summaries.length,
            itemBuilder: (BuildContext context, int index) {
              final summary = summaries[index];
              return _PeriodTile(
                summary: summary,
                currencyCode: currencyCode,
                l10n: l10n,
                dateFormat: dateFormat,
              );
            },
          );
        },
      ),
    );
  }
}

class _PeriodTile extends StatelessWidget {
  const _PeriodTile({
    required this.summary,
    required this.currencyCode,
    required this.l10n,
    required this.dateFormat,
  });

  final PeriodSummary summary;
  final String currencyCode;
  final AppLocalizations l10n;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final period = summary.period;
    final range = period.endDate == null
        ? '${AppDates.format(dateFormat, period.startDate)} — ${l10n.periodOpenEnded}'
        : '${AppDates.format(dateFormat, period.startDate)} — '
              '${AppDates.format(dateFormat, period.endDate!)}';
    final badgeBg = period.isActive
        ? AppTheme.incomeSoftOf(context)
        : theme.colorScheme.surfaceContainerHighest;
    final badgeFg = period.isActive
        ? AppTheme.incomeOf(context)
        : theme.colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: AppTheme.cardDecoration(context),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onLongPress: () {
              HapticFeedback.mediumImpact();
              _deletePeriod(context);
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        period.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        range,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    period.isActive ? l10n.periodActive : l10n.periodClosed,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: badgeFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert),
                  onSelected: (String value) {
                    if (value == 'extend_period') {
                      showPeriodEndDecisionSheet(
                        context,
                        summary: summary,
                        isEndAlert: false,
                      );
                    } else if (value == 'end_period') {
                      openResetPeriodFlow(context, period);
                    } else if (value == 'edit_opening_balance') {
                      _editOpeningBalance(context);
                    } else if (value == 'rename') {
                      _renamePeriod(context);
                    } else if (value == 'delete') {
                      _deletePeriod(context);
                    }
                  },
                  itemBuilder: (BuildContext context) =>
                      <PopupMenuEntry<String>>[
                        if (period.isActive) ...<PopupMenuEntry<String>>[
                          PopupMenuItem<String>(
                            value: 'extend_period',
                            child: Row(
                              children: <Widget>[
                                const Icon(Icons.date_range_rounded),
                                const SizedBox(width: 12),
                                Expanded(child: Text(l10n.periodExtendAction)),
                              ],
                            ),
                          ),
                          PopupMenuItem<String>(
                            value: 'end_period',
                            child: Row(
                              children: <Widget>[
                                const Icon(Icons.restart_alt_rounded),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(l10n.periodEndAndStartNew),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuItem<String>(
                            value: 'edit_opening_balance',
                            child: Row(
                              children: <Widget>[
                                const Icon(
                                  Icons.account_balance_wallet_outlined,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    l10n.periodEditOpeningBalanceTitle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        PopupMenuItem<String>(
                          value: 'rename',
                          child: Row(
                            children: <Widget>[
                              const Icon(Icons.edit_outlined),
                              const SizedBox(width: 12),
                              Expanded(child: Text(l10n.periodRenameTitle)),
                            ],
                          ),
                        ),
                        PopupMenuItem<String>(
                          value: 'delete',
                          child: Row(
                            children: <Widget>[
                              const Icon(Icons.delete_outline),
                              const SizedBox(width: 12),
                              Expanded(child: Text(l10n.commonDelete)),
                            ],
                          ),
                        ),
                      ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: <Widget>[
                  _Row(
                    label: l10n.periodOpeningBalance,
                    value: Money.format(
                      summary.openingBalanceMinor,
                      currencyCode: currencyCode,
                    ),
                  ),
                  _Row(
                    label: l10n.periodIncome,
                    value: Money.format(
                      summary.totalIncomeMinor,
                      currencyCode: currencyCode,
                    ),
                    color: AppTheme.incomeOf(context),
                  ),
                  _Row(
                    label: l10n.periodExpense,
                    value: Money.format(
                      summary.totalExpenseMinor,
                      currencyCode: currencyCode,
                    ),
                    color: theme.colorScheme.error,
                  ),
                  if (!period.isActive || summary.effectiveSavingsMinor > 0)
                    _Row(
                      label: l10n.periodSavings,
                      value: Money.format(
                        summary.effectiveSavingsMinor,
                        currencyCode: currencyCode,
                      ),
                      color: theme.colorScheme.primary,
                    ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Divider(height: 1),
                  ),
                  _Row(
                    label: l10n.availableBalance,
                    value: Money.format(
                      summary.availableBalanceMinor,
                      currencyCode: currencyCode,
                    ),
                    bold: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${l10n.periodTransactionCount}: ${summary.transactionCount}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (period.isActive) ...<Widget>[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => showPeriodEndDecisionSheet(
                    context,
                    summary: summary,
                    isEndAlert: false,
                  ),
                  icon: const Icon(Icons.date_range_rounded, size: 18),
                  label: Text(l10n.periodExtendAction),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () => openResetPeriodFlow(context, period),
                  icon: const Icon(Icons.restart_alt_rounded, size: 18),
                  label: Text(l10n.periodEndAndStartNew),
                ),
              ),
            ],
          ],
        ),
            ),
          ),
        ),
      ),
    );
  }

  /// Edits the active period's opening balance and updates the saved
  /// default starting balance without touching archived periods,
  /// transactions, or savings.
  Future<void> _editOpeningBalance(BuildContext context) async {
    final newOpening = await showEditOpeningBalanceDialog(
      context,
      currentOpeningBalanceMinor: summary.openingBalanceMinor,
      currencyCode: currencyCode,
    );
    if (newOpening == null || !context.mounted) return;
    final cubit = context.read<PeriodsCubit>();
    final settingsCubit = context.read<SettingsCubit>();
    final statisticsCubit = context.read<StatisticsCubit>();
    final ok = await cubit.updateActivePeriodOpeningBalance(
      periodId: summary.period.id,
      openingBalanceMinor: newOpening,
    );
    if (ok) {
      await settingsCubit.refresh();
      await statisticsCubit.refresh();
    }
    if (!context.mounted) return;
    if (ok) {
      showSuccessSnackBar(context, l10n.periodOpeningBalanceUpdated);
    } else {
      showErrorSnackBar(
        context,
        periodErrorMessage(l10n, cubit.state.errorCode ?? 'error_generic'),
      );
    }
  }

  /// Renames the period (name only — dates are never edited).
  Future<void> _renamePeriod(BuildContext context) async {
    final newName = await showRenamePeriodDialog(
      context,
      currentName: summary.period.name,
    );
    if (newName == null || !context.mounted) return;
    final cubit = context.read<PeriodsCubit>();
    final ok = await cubit.renamePeriod(
      periodId: summary.period.id,
      name: newName,
    );
    if (!context.mounted) return;
    if (ok) {
      showSuccessSnackBar(context, l10n.periodRenamed);
    } else {
      showErrorSnackBar(
        context,
        periodErrorMessage(l10n, cubit.state.errorCode ?? 'error_generic'),
      );
    }
  }

  /// Deletes the period, in two steps. A period with transactions
  /// cannot be deleted at all: the dialog explains why instead of
  /// offering a confirm button, because transactions are never
  /// deleted with a period. An empty period gets a confirmation
  /// dialog naming exactly what goes (the period and its budgets),
  /// and an active period additionally warns that the app will be
  /// left with no active period.
  Future<void> _deletePeriod(BuildContext context) async {
    final period = summary.period;
    if (summary.transactionCount > 0) {
      await showDialog<void>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: Text(l10n.periodDeleteBlockedTitle),
          content: Text(
            l10n.periodDeleteBlockedBody(summary.transactionCount),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.commonClose),
            ),
          ],
        ),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.periodDeleteTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.periodDeleteBody),
            if (period.isActive) ...<Widget>[
              const SizedBox(height: 12),
              Text(l10n.periodDeleteActiveNote),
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
    );
    if (confirmed != true || !context.mounted) return;
    final cubit = context.read<PeriodsCubit>();
    final ok = await cubit.deletePeriod(period.id);
    if (!context.mounted) return;
    if (ok) {
      // Statistics and transactions cache the period list and the
      // selected period; reload them so no screen keeps showing the
      // deleted period. The cubits are read before the awaits so no
      // BuildContext is used across an async gap.
      final statisticsCubit = context.read<StatisticsCubit>();
      final transactionsCubit = context.read<TransactionsCubit>();
      await statisticsCubit.load();
      await transactionsCubit.load();
    }
    if (!context.mounted) return;
    if (ok) {
      showInfoSnackBar(context, l10n.periodDeleted);
    } else {
      showErrorSnackBar(
        context,
        periodErrorMessage(l10n, cubit.state.errorCode ?? 'error_generic'),
      );
    }
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    this.bold = false,
    this.color,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.bold,
              fontFeatures: AppTheme.tabularFigures,
            )
        : Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontFeatures: AppTheme.tabularFigures,
            );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Expanded(child: Text(label, style: style)),
          Text(value, style: style?.copyWith(color: color)),
        ],
      ),
    );
  }
}
