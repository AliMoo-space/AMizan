import 'package:amizan/l10n/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/period_summary.dart';
import '../../../../domain/services/period_rules.dart';
import '../../../common/widgets/app_snack_bar.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../statistics/presentation/cubit/statistics_cubit.dart';
import '../../../transactions/presentation/cubit/transactions_cubit.dart';
import '../cubit/periods_cubit.dart';
import '../pages/reset_period_page.dart';
import 'period_error_text.dart';

/// Outcome returned by [showPeriodEndDecisionSheet].
enum PeriodEndDecision { extended, closedAndStartedNew, remindLater }

/// Persists per-day snoozing of the automatic end-of-cycle prompt in
/// [SharedPreferences] so tapping "Remind me later" silences automatic popups
/// for the rest of the calendar day while keeping the Home banner available.
abstract final class PeriodEndPromptSnooze {
  static String _token(int periodId, DateTime day) {
    final d = AppDates.startOfDay(day);
    final m = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '${periodId}_${d.year}-$m-$dd';
  }

  static bool isSnoozedToday(
    SharedPreferences prefs, {
    required int periodId,
    DateTime? now,
  }) {
    final stored = prefs.getString(AppConstants.prefsPeriodEndPromptSnoozedKey);
    return stored == _token(periodId, now ?? DateTime.now());
  }

  static Future<void> snoozeForToday(
    SharedPreferences prefs, {
    required int periodId,
    DateTime? now,
  }) => prefs.setString(
    AppConstants.prefsPeriodEndPromptSnoozedKey,
    _token(periodId, now ?? DateTime.now()),
  );

  static Future<void> clear(SharedPreferences prefs) =>
      prefs.remove(AppConstants.prefsPeriodEndPromptSnoozedKey);
}

/// Shows the end-of-cycle decision sheet (or standalone Extend Period sheet
/// when [isEndAlert] is `false`), letting the user extend the active period
/// by a quick preset, custom date, or open-ended duration, OR close it and
/// start a fresh cycle.
Future<PeriodEndDecision?> showPeriodEndDecisionSheet(
  BuildContext context, {
  required PeriodSummary summary,
  bool isEndAlert = true,
}) async {
  final decision = await showModalBottomSheet<PeriodEndDecision>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) =>
        _PeriodEndDecisionSheet(summary: summary, isEndAlert: isEndAlert),
  );
  if (decision == PeriodEndDecision.closedAndStartedNew && context.mounted) {
    await openResetPeriodFlow(context, summary.period);
  }
  return decision;
}

enum _ExtendPreset { days7, days15, month1, custom, openEnded }

class _PeriodEndDecisionSheet extends StatefulWidget {
  const _PeriodEndDecisionSheet({
    required this.summary,
    required this.isEndAlert,
  });

  final PeriodSummary summary;
  final bool isEndAlert;

  @override
  State<_PeriodEndDecisionSheet> createState() =>
      _PeriodEndDecisionSheetState();
}

class _PeriodEndDecisionSheetState extends State<_PeriodEndDecisionSheet> {
  _ExtendPreset _selectedPreset = _ExtendPreset.days7;
  DateTime? _customEndDate;
  bool _isSaving = false;

  DateTime get _today => AppDates.startOfDay(DateTime.now());

  DateTime? get _effectiveNewEndDate {
    final period = widget.summary.period;
    return switch (_selectedPreset) {
      _ExtendPreset.days7 => PeriodRules.suggestedExtendedEndDate(
        activePeriod: period,
        today: _today,
        addDays: 7,
      ),
      _ExtendPreset.days15 => PeriodRules.suggestedExtendedEndDate(
        activePeriod: period,
        today: _today,
        addDays: 15,
      ),
      _ExtendPreset.month1 => PeriodRules.suggestedExtendedEndDate(
        activePeriod: period,
        today: _today,
        addMonths: 1,
      ),
      _ExtendPreset.custom => _customEndDate,
      _ExtendPreset.openEnded => null,
    };
  }

  Future<void> _pickCustomDate() async {
    final period = widget.summary.period;
    final currentEnd = period.endDate == null
        ? _today
        : AppDates.startOfDay(period.endDate!);
    final firstDate = AppDates.addDays(
      currentEnd.isAfter(period.startDate) ? currentEnd : period.startDate,
      1,
    );
    final initial = _customEndDate != null && !_customEndDate!.isBefore(firstDate)
        ? _customEndDate!
        : PeriodRules.suggestedExtendedEndDate(
            activePeriod: period,
            today: _today,
            addDays: 10,
          );
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(firstDate) ? firstDate : initial,
      firstDate: firstDate,
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        _customEndDate = AppDates.startOfDay(picked);
        _selectedPreset = _ExtendPreset.custom;
      });
    }
  }

  Future<void> _confirmExtend() async {
    if (_isSaving) return;
    if (_selectedPreset == _ExtendPreset.custom && _customEndDate == null) {
      await _pickCustomDate();
      if (_customEndDate == null || !mounted) return;
    }
    setState(() => _isSaving = true);
    final l10n = AppLocalizations.of(context)!;
    final periodsCubit = context.read<PeriodsCubit>();
    final statisticsCubit = context.read<StatisticsCubit>();
    final transactionsCubit = context.read<TransactionsCubit>();

    final ok = await periodsCubit.extendPeriodEndDate(
      periodId: widget.summary.period.id,
      newEndDate: _effectiveNewEndDate,
    );
    if (ok) {
      if (getIt.isRegistered<SharedPreferences>()) {
        await PeriodEndPromptSnooze.clear(getIt<SharedPreferences>());
      }
      await Future.wait<void>(<Future<void>>[
        statisticsCubit.refresh(),
        transactionsCubit.refresh(),
      ]);
    }
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (ok) {
      Navigator.of(context).pop(PeriodEndDecision.extended);
      showSuccessSnackBar(context, l10n.periodExtendedDone);
    } else {
      showErrorSnackBar(
        context,
        periodErrorMessage(l10n, periodsCubit.state.errorCode ?? 'error_generic'),
      );
    }
  }

  void _closeAndStartNew() {
    Navigator.of(context).pop(PeriodEndDecision.closedAndStartedNew);
  }

  Future<void> _remindLater() async {
    if (getIt.isRegistered<SharedPreferences>()) {
      await PeriodEndPromptSnooze.snoozeForToday(
        getIt<SharedPreferences>(),
        periodId: widget.summary.period.id,
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop(PeriodEndDecision.remindLater);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final locale = Localizations.localeOf(context).languageCode;
    final dateFormat = DateFormat.yMMMd(locale);
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    final period = widget.summary.period;

    final daysPast = PeriodRules.daysPastScheduledEnd(
      activePeriod: period,
      today: _today,
    );
    final isOverdue = daysPast > 0;
    final warningColor = isOverdue
        ? theme.colorScheme.error
        : AppTheme.warningOf(context);
    final warningSoft = isOverdue
        ? AppTheme.expenseSoftOf(context)
        : AppTheme.warningSoftOf(context);
    final accentColor = widget.isEndAlert
        ? warningColor
        : theme.colorScheme.primary;
    final accentSoft = widget.isEndAlert
        ? warningSoft
        : theme.colorScheme.primaryContainer;

    final headerTitle = !widget.isEndAlert
        ? l10n.periodExtendTitle
        : isOverdue
            ? l10n.periodEndAlertOverdueTitle
            : l10n.periodEndAlertTodayTitle;

    final headerSubtitle = !widget.isEndAlert
        ? l10n.periodExtendSubtitle
        : isOverdue
            ? l10n.periodEndAlertOverdueBody(daysPast)
            : l10n.periodEndAlertTodayBody;

    final newEnd = _effectiveNewEndDate;
    final previewDateText = _selectedPreset == _ExtendPreset.openEnded
        ? l10n.periodOpenEnded
        : newEnd != null
            ? AppDates.format(dateFormat, newEnd)
            : l10n.periodExtendPickDate;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header badge + title
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: accentSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: accentColor.withValues(alpha: isDark ? 0.42 : 0.28),
                    ),
                  ),
                  child: Icon(
                    widget.isEndAlert
                        ? Icons.event_available_rounded
                        : Icons.date_range_rounded,
                    color: accentColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        headerTitle,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        headerSubtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Period snapshot summary
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? theme.colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.65,
                      )
                    : theme.colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.72,
                      ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          period.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        period.endDate == null
                            ? '${AppDates.format(dateFormat, period.startDate)} — ${l10n.periodOpenEnded}'
                            : '${AppDates.format(dateFormat, period.startDate)} — ${AppDates.format(dateFormat, period.endDate!)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _SnapshotMetric(
                          label: l10n.availableBalance,
                          value: Money.format(
                            widget.summary.availableBalanceMinor,
                            currencyCode: currencyCode,
                          ),
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 30,
                        color: theme.dividerColor,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      Expanded(
                        child: _SnapshotMetric(
                          label: l10n.periodExpense,
                          value: Money.format(
                            widget.summary.totalExpenseMinor,
                            currencyCode: currencyCode,
                          ),
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Quick extension options
            Text(
              l10n.periodExtendChooseDuration,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _PresetChip(
                  label: l10n.periodExtendPlus7Days,
                  selected: _selectedPreset == _ExtendPreset.days7,
                  onTap: () =>
                      setState(() => _selectedPreset = _ExtendPreset.days7),
                ),
                _PresetChip(
                  label: l10n.periodExtendPlus15Days,
                  selected: _selectedPreset == _ExtendPreset.days15,
                  onTap: () =>
                      setState(() => _selectedPreset = _ExtendPreset.days15),
                ),
                _PresetChip(
                  label: l10n.periodExtendPlus1Month,
                  selected: _selectedPreset == _ExtendPreset.month1,
                  onTap: () =>
                      setState(() => _selectedPreset = _ExtendPreset.month1),
                ),
                _PresetChip(
                  label: l10n.periodExtendCustomDate,
                  icon: Icons.calendar_month_rounded,
                  selected: _selectedPreset == _ExtendPreset.custom,
                  onTap: _pickCustomDate,
                ),
                if (period.endDate != null)
                  _PresetChip(
                    label: l10n.periodExtendMakeOpenEnded,
                    icon: Icons.all_inclusive_rounded,
                    selected: _selectedPreset == _ExtendPreset.openEnded,
                    onTap: () => setState(
                      () => _selectedPreset = _ExtendPreset.openEnded,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // New end date preview pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(
                  alpha: isDark ? 0.36 : 0.65,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(
                    alpha: isDark ? 0.42 : 0.25,
                  ),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.event_repeat_rounded,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.periodExtendNewEndDateLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    previewDateText,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Primary action: Confirm Extend
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: _isSaving ? null : _confirmExtend,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.update_rounded, size: 20),
                label: Text(
                  l10n.periodExtendConfirmAction,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),

            if (widget.isEndAlert) ...<Widget>[
              const SizedBox(height: 10),
              SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _isSaving ? null : _closeAndStartNew,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                    side: BorderSide(
                      color: theme.colorScheme.error.withValues(alpha: 0.45),
                    ),
                  ),
                  icon: const Icon(Icons.restart_alt_rounded, size: 20),
                  label: Text(
                    l10n.periodEndAndStartNew,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: _isSaving ? null : _remindLater,
                child: Text(
                  l10n.periodEndAlertRemindLater,
                  style: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SnapshotMetric extends StatelessWidget {
  const _SnapshotMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            textDirection: TextDirection.ltr,
            style: theme.textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ChoiceChip(
      avatar: icon == null
          ? null
          : Icon(
              icon,
              size: 16,
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      selectedColor: theme.colorScheme.primaryContainer,
      backgroundColor: theme.colorScheme.surface,
      side: BorderSide(
        color: selected
            ? theme.colorScheme.primary
            : theme.colorScheme.outlineVariant,
        width: selected ? 1.5 : 1,
      ),
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: selected
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurface,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      onSelected: (_) => onTap(),
    );
  }
}
