import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';
import '../../../common/widgets/app_snack_bar.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/digits.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/financial_period.dart';
import '../../../../domain/services/period_rules.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../statistics/presentation/cubit/statistics_cubit.dart';
import '../../../transactions/presentation/cubit/transactions_cubit.dart';
import '../cubit/periods_cubit.dart';
import '../cubit/periods_state.dart';
import '../widgets/early_close_warning_dialog.dart';
import '../widgets/period_error_text.dart';

/// Launches the manual period-closing flow for [activePeriod].
///
/// Shows the early-closing warning dialog when today is before the period's
/// scheduled end date, then navigates to [ResetPeriodPage].
Future<void> openResetPeriodFlow(
  BuildContext context,
  FinancialPeriod activePeriod,
) async {
  if (PeriodRules.isEarlyClosing(
    activePeriod: activePeriod,
    today: DateTime.now(),
  )) {
    final proceed = await showEarlyCloseWarningDialog(
      context,
      scheduledEndDate: activePeriod.endDate!,
    );
    if (proceed != true || !context.mounted) return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const ResetPeriodPage()),
  );
}

/// Manual reset / closing screen.
///
/// Preselects today's date as the active period's closing end date, lets
/// the user edit the closing date, next start/end dates, and the new period's
/// opening balance (pre-filled from the latest saved default starting balance),
/// displays a live-updating preview with period statistics, preserved
/// accumulated savings, new Available Balance, and Total Funds, and requires
/// explicit final confirmation before committing.
class ResetPeriodPage extends StatefulWidget {
  const ResetPeriodPage({super.key, this.initialNow});

  /// Optional clock override used in tests for deterministic date preselection.
  final DateTime? initialNow;

  @override
  State<ResetPeriodPage> createState() => _ResetPeriodPageState();
}

class _ResetPeriodPageState extends State<ResetPeriodPage> {
  final _nameController = TextEditingController();
  late final TextEditingController _openingBalanceController;
  final _notesController = TextEditingController();

  DateTime? _closingEndDate;
  DateTime? _newStartDate;
  DateTime? _newEndDate;
  bool _newEndDateManuallyCleared = false;
  bool _newEndDateManuallyEdited = false;
  bool _updateDefaultOpeningBalance = false;
  bool _initializedDates = false;

  @override
  void initState() {
    super.initState();
    final defaultOpeningMinor =
        context.read<SettingsCubit>().state.defaultOpeningBalanceMinor;
    _openingBalanceController = TextEditingController(
      text: Money.formatEditable(defaultOpeningMinor),
    );
    _initDatesIfNeeded();
  }

  void _initDatesIfNeeded() {
    if (_initializedDates) return;
    final active = context.read<PeriodsCubit>().state.overview.activePeriod;
    if (active == null) return;
    final now = widget.initialNow ?? DateTime.now();
    final closing = PeriodRules.defaultClosingEndDate(
      activePeriod: active,
      today: now,
    );
    final nextStart = PeriodRules.nextStartDateAfter(closing);
    _closingEndDate = closing;
    _newStartDate = nextStart;
    _newEndDate = PeriodRules.defaultEndDateFor(nextStart);
    _initializedDates = true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _openingBalanceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final dateFormat = DateFormat.yMMMd(locale);
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    final cubit = context.read<PeriodsCubit>();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.resetPeriodTitle)),
      body: BlocListener<PeriodsCubit, PeriodsState>(
        listener: (BuildContext context, PeriodsState state) {
          if (state.errorCode != null) {
            showErrorSnackBar(
              context,
              periodErrorMessage(l10n, state.errorCode!),
            );
            context.read<PeriodsCubit>().clearError();
          }
        },
        child: BlocBuilder<PeriodsCubit, PeriodsState>(
          builder: (BuildContext context, PeriodsState state) {
            final overview = state.overview;
            final active = overview.activePeriod;
            final summary = overview.activeSummary;
            if (active == null || summary == null) {
              return Center(child: Text(l10n.errorPeriodNoActive));
            }
            if (!_initializedDates) {
              _initDatesIfNeeded();
            }
            final closingEnd =
                _closingEndDate ??
                PeriodRules.defaultClosingEndDate(
                  activePeriod: active,
                  today: widget.initialNow ?? DateTime.now(),
                );
            final effectiveStart =
                _newStartDate ?? PeriodRules.nextStartDateAfter(closingEnd);
            final effectiveEnd = _newEndDateManuallyCleared
                ? null
                : (_newEndDate ?? PeriodRules.defaultEndDateFor(effectiveStart));

            final activeTxs = context
                .read<TransactionsCubit>()
                .transactionsForPeriod(active.id);
            final latestTxDate = activeTxs.isEmpty ? null : activeTxs.first.date;

            final parsedOpening = Money.tryParseMajorToMinor(
              _openingBalanceController.text,
            );
            ResetPreview? preview;
            String? previewError;
            if (parsedOpening == null || parsedOpening < 0) {
              previewError = 'period_opening_balance_negative';
            } else {
              try {
                preview = cubit.buildResetPreview(
                  closingEndDate: closingEnd,
                  newStartDate: effectiveStart,
                  newEndDate: effectiveEnd,
                  newOpeningBalanceMinor: parsedOpening,
                  latestActiveTransactionDate: latestTxDate,
                );
              } on Failure catch (failure) {
                previewError = failure.message;
              }
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: <Widget>[
                Text(
                  l10n.resetPeriodBody,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                _StepHeading(title: l10n.resetStepCloseCurrent),
                const SizedBox(height: 10),
                _SummaryCard(
                  title: active.name,
                  openingBalanceMinor: summary.openingBalanceMinor,
                  incomeMinor: summary.totalIncomeMinor,
                  expenseMinor: summary.totalExpenseMinor,
                  savingsMinor: summary.totalSavingsMinor,
                  availableMinor: summary.availableBalanceMinor,
                  transactionCount: summary.transactionCount,
                  currencyCode: currencyCode,
                  l10n: l10n,
                ),
                const SizedBox(height: 12),
                ListTile(
                  tileColor: Theme.of(context).inputDecorationTheme.fillColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  title: Text(l10n.resetClosingEndDate),
                  subtitle: Text(AppDates.format(dateFormat, closingEnd)),
                  trailing: Icon(
                    Icons.calendar_today_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: closingEnd,
                      firstDate: AppDates.startOfDay(active.startDate),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null && mounted) {
                      final newClose = AppDates.startOfDay(picked);
                      final suggestedNextStart = PeriodRules.nextStartDateAfter(
                        newClose,
                      );
                      setState(() {
                        _closingEndDate = newClose;
                        _newStartDate = suggestedNextStart;
                        if (!_newEndDateManuallyCleared &&
                            !_newEndDateManuallyEdited) {
                          _newEndDate = PeriodRules.defaultEndDateFor(
                            suggestedNextStart,
                          );
                        } else if (_newEndDate != null &&
                            _newEndDate!.isBefore(suggestedNextStart)) {
                          _newEndDate = PeriodRules.defaultEndDateFor(
                            suggestedNextStart,
                          );
                          _newEndDateManuallyEdited = false;
                        }
                      });
                    }
                  },
                ),
                const SizedBox(height: 24),
                _StepHeading(title: l10n.resetStepNewPeriod),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _nameController,
                  maxLength: 120,
                  inputFormatters: const <TextInputFormatter>[
                    DigitNormalizingFormatter(),
                  ],
                  decoration: InputDecoration(
                    labelText: l10n.periodName,
                    hintText: PeriodRules.defaultNameFor(effectiveStart),
                  ),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                ListTile(
                  tileColor: Theme.of(context).inputDecorationTheme.fillColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  title: Text(l10n.resetNewStartDate),
                  subtitle: Text(AppDates.format(dateFormat, effectiveStart)),
                  trailing: Icon(
                    Icons.calendar_today_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  onTap: () async {
                    final earliestNext = PeriodRules.nextStartDateAfter(
                      closingEnd,
                    );
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: effectiveStart.isBefore(earliestNext)
                          ? earliestNext
                          : effectiveStart,
                      firstDate: earliestNext,
                      lastDate: DateTime(2100),
                    );
                    if (picked != null && mounted) {
                      final nextStart = AppDates.startOfDay(picked);
                      setState(() {
                        _newStartDate = nextStart;
                        if (!_newEndDateManuallyCleared &&
                            !_newEndDateManuallyEdited) {
                          _newEndDate = PeriodRules.defaultEndDateFor(
                            nextStart,
                          );
                        } else if (_newEndDate != null &&
                            _newEndDate!.isBefore(nextStart)) {
                          _newEndDate = PeriodRules.defaultEndDateFor(
                            nextStart,
                          );
                          _newEndDateManuallyEdited = false;
                        }
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                ListTile(
                  tileColor: Theme.of(context).inputDecorationTheme.fillColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  title: Text(l10n.resetNewEndDate),
                  subtitle: Text(
                    effectiveEnd == null
                        ? l10n.periodOpenEnded
                        : AppDates.format(dateFormat, effectiveEnd),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (effectiveEnd != null)
                        IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () => setState(() {
                            _newEndDate = null;
                            _newEndDateManuallyCleared = true;
                            _newEndDateManuallyEdited = true;
                          }),
                        ),
                      Icon(
                        Icons.calendar_today_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate:
                          effectiveEnd ??
                          PeriodRules.defaultEndDateFor(effectiveStart),
                      firstDate: effectiveStart,
                      lastDate: DateTime(2100),
                    );
                    if (picked != null && mounted) {
                      setState(() {
                        _newEndDate = AppDates.startOfDay(picked);
                        _newEndDateManuallyCleared = false;
                        _newEndDateManuallyEdited = true;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _openingBalanceController,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.resetNewPeriodOpeningBalance,
                    suffixText: currencyCode,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: const <TextInputFormatter>[
                    AmountInputFormatter(),
                  ],
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 4),
                CheckboxListTile(
                  value: _updateDefaultOpeningBalance,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(l10n.resetUpdateDefaultOpeningBalance),
                  onChanged: (bool? value) {
                    setState(
                      () => _updateDefaultOpeningBalance = value ?? false,
                    );
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  inputFormatters: const <TextInputFormatter>[
                    DigitNormalizingFormatter(),
                  ],
                  decoration: InputDecoration(labelText: l10n.periodNotes),
                  maxLines: 3,
                ),
                const SizedBox(height: 24),
                _StepHeading(title: l10n.resetStepReview),
                const SizedBox(height: 10),
                if (previewError != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      periodErrorMessage(l10n, previewError),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  )
                else if (preview != null)
                  _ImpactCard(
                    preview: preview,
                    currencyCode: currencyCode,
                    l10n: l10n,
                    dateFormat: dateFormat,
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: state.isSaving || preview == null
                      ? null
                      : () => _confirmAndReset(
                          context,
                          oldPeriodName: active.name,
                          preview: preview!,
                          dateFormat: dateFormat,
                          currencyCode: currencyCode,
                          l10n: l10n,
                        ),
                  child: state.isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.resetConfirm),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmAndReset(
    BuildContext context, {
    required String oldPeriodName,
    required ResetPreview preview,
    required DateFormat dateFormat,
    required String currencyCode,
    required AppLocalizations l10n,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.resetFinalConfirmTitle),
        content: Text(
          l10n.resetFinalConfirmBody(
            AppDates.format(dateFormat, preview.closingEndDate),
            AppDates.format(dateFormat, preview.nextStartDate),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final periodsCubit = context.read<PeriodsCubit>();
    final settingsCubit = context.read<SettingsCubit>();
    final transactionsCubit = context.read<TransactionsCubit>();
    final statisticsCubit = context.read<StatisticsCubit>();

    final ok = await periodsCubit.resetPeriod(
      name: _nameController.text,
      closingEndDate: preview.closingEndDate,
      newStartDate: preview.nextStartDate,
      newEndDate: preview.nextEndDate,
      newOpeningBalanceMinor: preview.newPeriodOpeningBalanceMinor,
      notes: _notesController.text,
    );
    if (!ok) return;

    periodsCubit.clearJustReset();
    if (_updateDefaultOpeningBalance) {
      await settingsCubit.setDefaultOpeningBalance(
        preview.newPeriodOpeningBalanceMinor,
      );
    }
    await Future.wait<void>(<Future<void>>[
      transactionsCubit.load(),
      statisticsCubit.load(),
    ]);
    if (!context.mounted) return;

    final newActive = periodsCubit.state.overview.activePeriod;
    final newName =
        newActive?.name ?? PeriodRules.defaultNameFor(preview.nextStartDate);
    final durationText = preview.nextEndDate == null
        ? '${AppDates.format(dateFormat, preview.nextStartDate)} — ${l10n.periodOpenEnded}'
        : '${AppDates.format(dateFormat, preview.nextStartDate)} — '
              '${AppDates.format(dateFormat, preview.nextEndDate!)}';

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        final theme = Theme.of(dialogContext);
        final incomeColor = AppTheme.incomeOf(dialogContext);
        return AlertDialog(
          contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppTheme.incomeSoftOf(dialogContext),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: incomeColor,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.resetSuccessTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.resetSuccessArchived(oldPeriodName),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: <Widget>[
                      _TextRow(label: l10n.periodName, value: newName),
                      _TextRow(
                        label: l10n.resetSuccessDuration,
                        value: durationText,
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Divider(height: 1),
                      ),
                      _AmountRow(
                        label: l10n.periodOpeningBalance,
                        minor: preview.newPeriodOpeningBalanceMinor,
                        currencyCode: currencyCode,
                        bold: true,
                      ),
                      _AmountRow(
                        label: l10n.accumulatedSavings,
                        minor: preview.accumulatedSavingsMinor,
                        currencyCode: currencyCode,
                        color: theme.colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.resetSuccessCta),
              ),
            ),
          ],
        );
      },
    );

    if (!context.mounted) return;
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
  }
}

class _StepHeading extends StatelessWidget {
  const _StepHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      title,
      style: theme.textTheme.titleSmall?.copyWith(
        color: theme.colorScheme.primary,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.openingBalanceMinor,
    required this.incomeMinor,
    required this.expenseMinor,
    required this.savingsMinor,
    required this.availableMinor,
    required this.transactionCount,
    required this.currencyCode,
    required this.l10n,
  });

  final String title;
  final int openingBalanceMinor;
  final int incomeMinor;
  final int expenseMinor;
  final int savingsMinor;
  final int availableMinor;
  final int transactionCount;
  final String currencyCode;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _AmountRow(
            label: l10n.periodOpeningBalance,
            minor: openingBalanceMinor,
            currencyCode: currencyCode,
          ),
          _AmountRow(
            label: l10n.periodIncome,
            minor: incomeMinor,
            currencyCode: currencyCode,
            color: AppTheme.incomeOf(context),
          ),
          _AmountRow(
            label: l10n.periodExpense,
            minor: expenseMinor,
            currencyCode: currencyCode,
            color: theme.colorScheme.error,
          ),
          if (savingsMinor > 0)
            _AmountRow(
              label: l10n.periodSavings,
              minor: savingsMinor,
              currencyCode: currencyCode,
              color: theme.colorScheme.primary,
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Divider(height: 1),
          ),
          _AmountRow(
            label: l10n.availableBalance,
            minor: availableMinor,
            currencyCode: currencyCode,
            bold: true,
          ),
          const SizedBox(height: 6),
          Text(
            '${l10n.periodTransactionCount}: $transactionCount',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ImpactCard extends StatelessWidget {
  const _ImpactCard({
    required this.preview,
    required this.currencyCode,
    required this.l10n,
    required this.dateFormat,
  });

  final ResetPreview preview;
  final String currencyCode;
  final AppLocalizations l10n;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.resetImpactTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _TextRow(
            label: l10n.resetImpactPreviousEnd,
            value: AppDates.format(dateFormat, preview.closingEndDate),
          ),
          _TextRow(
            label: l10n.resetImpactNextStartDate,
            value: AppDates.format(dateFormat, preview.nextStartDate),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Divider(height: 1),
          ),
          _AmountRow(
            label: l10n.resetImpactPeriodSavings,
            minor: preview.currentSavingsMinor,
            currencyCode: currencyCode,
          ),
          _AmountRow(
            label: l10n.resetImpactAccumulatedSavings,
            minor: preview.accumulatedSavingsMinor,
            currencyCode: currencyCode,
            color: AppTheme.incomeOf(context),
          ),
          _AmountRow(
            label: l10n.resetImpactNewOpening,
            minor: preview.newPeriodOpeningBalanceMinor,
            currencyCode: currencyCode,
          ),
          _AmountRow(
            label: l10n.resetImpactAvailableAfter,
            minor: preview.newAvailableBalanceMinor,
            currencyCode: currencyCode,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Divider(height: 1),
          ),
          _AmountRow(
            label: l10n.resetImpactTotalFundsAfter,
            minor: preview.newTotalFundsMinor,
            currencyCode: currencyCode,
            bold: true,
          ),
        ],
      ),
    );
  }
}

class _TextRow extends StatelessWidget {
  const _TextRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: style?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: style?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.minor,
    required this.currencyCode,
    this.bold = false,
    this.color,
  });

  final String label;
  final int minor;
  final String currencyCode;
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Expanded(child: Text(label, style: style)),
          Text(
            Money.format(minor, currencyCode: currencyCode),
            style: style?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
