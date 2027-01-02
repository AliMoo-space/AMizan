import 'package:amizan/l10n/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/category.dart';
import '../../../../domain/entities/payment_method.dart';
import '../../../../domain/entities/transaction.dart';
import '../../../../domain/services/transaction_stats.dart';
import '../../../categories/presentation/cubit/categories_cubit.dart';
import '../../../payment_methods/presentation/cubit/payment_methods_cubit.dart';
import '../../../periods/presentation/cubit/periods_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../transactions/presentation/cubit/transactions_cubit.dart';
import '../../../transactions/presentation/pages/transaction_details_page.dart';
import '../../../transactions/presentation/widgets/transaction_tile.dart';

/// Opens the interactive Daily Spending Breakdown sheet from the Home
/// dashboard, displaying today's total, safe daily limit & formula, a 7-day
/// tappable bar strip, per-category shares, and that day's expense entries.
Future<void> showDailySpendingSheet(
  BuildContext context, {
  DateTime? initialDay,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Theme.of(context).colorScheme.surface,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (_) => _DailySpendingSheet(
    initialDay: AppDates.startOfDay(initialDay ?? DateTime.now()),
  ),
);

class _DailySpendingSheet extends StatefulWidget {
  const _DailySpendingSheet({required this.initialDay});

  final DateTime initialDay;

  @override
  State<_DailySpendingSheet> createState() => _DailySpendingSheetState();
}

class _DailySpendingSheetState extends State<_DailySpendingSheet> {
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = widget.initialDay;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final locale = Localizations.localeOf(context).languageCode;
    final fullDateFormat = DateFormat.yMMMEd(locale);
    final shortWeekdayFormat = DateFormat.E(locale);

    final settings = context.watch<SettingsCubit>().state;
    final currencyCode = settings.currencyCode;
    final overview = context.watch<PeriodsCubit>().state.overview;
    final activePeriod = overview.activePeriod;
    final txCubit = context.watch<TransactionsCubit>();
    final categories = context.watch<CategoriesCubit>().state.categories;
    final methods = context.watch<PaymentMethodsCubit>().state.methods;

    final today = AppDates.startOfDay(DateTime.now());
    final periodTxs = activePeriod == null
        ? txCubit.state.transactions
        : txCubit.transactionsForPeriod(activePeriod.id);

    final summary = TransactionStats.dailySpendingSummary(
      periodTransactions: periodTxs,
      categories: categories,
      day: _selectedDay,
      activePeriod: activePeriod,
      availableBalanceMinor: overview.availableBalanceMinor,
      today: today,
    );
    final last7Days = TransactionStats.recentDaysExpenses(
      transactions: periodTxs,
      endDay: today,
      days: 7,
    );

    final isTodaySelected = AppDates.isSameDay(_selectedDay, today);
    final isYesterdaySelected = AppDates.isSameDay(
      _selectedDay,
      AppDates.addDays(today, -1),
    );
    final selectedDayTitle = isTodaySelected
        ? '${l10n.dailySpendingTodayLabel} • ${AppDates.format(fullDateFormat, _selectedDay)}'
        : isYesterdaySelected
            ? '${l10n.dailySpendingYesterdayLabel} • ${AppDates.format(fullDateFormat, _selectedDay)}'
            : AppDates.format(fullDateFormat, _selectedDay);

    final (statusLabel, statusColor, statusBg) = switch (summary.status) {
      DailySpendingStatus.noSpending => (
        l10n.dailySpendingStatusNone,
        theme.colorScheme.onSurfaceVariant,
        theme.colorScheme.surfaceContainerHighest,
      ),
      DailySpendingStatus.safe => (
        l10n.dailySpendingStatusSafe,
        AppTheme.incomeOf(context),
        AppTheme.incomeSoftOf(context),
      ),
      DailySpendingStatus.nearLimit => (
        l10n.dailySpendingStatusNearLimit,
        AppTheme.warningOf(context),
        AppTheme.warningSoftOf(context),
      ),
      DailySpendingStatus.overLimit => (
        l10n.dailySpendingStatusOverLimit,
        theme.colorScheme.error,
        AppTheme.expenseSoftOf(context),
      ),
      DailySpendingStatus.noAllowance => (
        l10n.transactionsCountLabel(summary.transactionCount),
        theme.colorScheme.primary,
        theme.colorScheme.primaryContainer,
      ),
    };

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.84,
      minChildSize: 0.55,
      maxChildSize: 0.94,
      builder: (BuildContext context, ScrollController scrollController) {
        return Column(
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
              padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 10, 8),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.today_rounded,
                      size: 21,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.dailySpendingTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          selectedDayTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                children: <Widget>[
                  // 1. Selected-day metric + safe daily limit card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppTheme.cardDecoration(
                      context,
                      radius: 20,
                      color: isDark
                          ? theme.colorScheme.surfaceContainerHigh
                          : theme.colorScheme.surface,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    isTodaySelected
                                        ? l10n.homeSpentToday
                                        : l10n.dailySpendingDayTotalLabel,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: theme
                                              .colorScheme
                                              .onSurfaceVariant,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Text(
                                      Money.format(
                                        summary.totalExpenseMinor,
                                        currencyCode: currencyCode,
                                      ),
                                      textDirection: TextDirection.ltr,
                                      style: theme.textTheme.headlineMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: summary.totalExpenseMinor > 0
                                                ? theme.colorScheme.error
                                                : theme.colorScheme.onSurface,
                                            fontFeatures:
                                                AppTheme.tabularFigures,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: statusBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                statusLabel,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: statusColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (summary.safeDailyAllowanceMinor != null) ...<Widget>[
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: (summary.allowanceUsageRatio ?? 0).clamp(
                                0.0,
                                1.0,
                              ),
                              minHeight: 8,
                              backgroundColor:
                                  theme.colorScheme.surfaceContainerHighest,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                summary.status == DailySpendingStatus.overLimit
                                    ? theme.colorScheme.error
                                    : summary.status ==
                                            DailySpendingStatus.nearLimit
                                        ? AppTheme.warningOf(context)
                                        : AppTheme.incomeOf(context),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  l10n.dailySpendingSafeLimitLine(
                                    Money.format(
                                      summary.safeDailyAllowanceMinor!,
                                      currencyCode: currencyCode,
                                    ),
                                  ),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              if (summary.remainingAllowanceMinor != null)
                                Text(
                                  summary.remainingAllowanceMinor! >= 0
                                      ? l10n.dailySpendingRemainingToday(
                                          Money.format(
                                            summary.remainingAllowanceMinor!,
                                            currencyCode: currencyCode,
                                          ),
                                        )
                                      : l10n.dailySpendingOverBy(
                                          Money.format(
                                            -summary.remainingAllowanceMinor!,
                                            currencyCode: currencyCode,
                                          ),
                                        ),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color:
                                        summary.remainingAllowanceMinor! >= 0
                                            ? AppTheme.incomeOf(context)
                                            : theme.colorScheme.error,
                                  ),
                                ),
                            ],
                          ),
                          if (summary.remainingDaysInPeriod != null) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              l10n.dailySpendingFormulaNote(
                                summary.remainingDaysInPeriod!,
                              ),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: isDark ? 0.55 : 0.72),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Icons.insights_rounded,
                                size: 16,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n.dailySpendingAverageLine(
                                    Money.format(
                                      summary.averageDailyExpenseMinor,
                                      currencyCode: currencyCode,
                                    ),
                                    summary.elapsedDaysInPeriod,
                                  ),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Interactive 7-day mini bar strip
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: AppTheme.cardDecoration(context, radius: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                l10n.dailySpendingLast7DaysTitle,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              l10n.dailySpendingTapDayHint,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _SevenDayBarStrip(
                          points: last7Days,
                          selectedDay: _selectedDay,
                          safeLimitMinor: summary.safeDailyAllowanceMinor,
                          weekdayFormat: shortWeekdayFormat,
                          onSelectDay: (DateTime day) {
                            setState(() => _selectedDay = day);
                          },
                        ),
                      ],
                    ),
                  ),

                  // 3. Selected day category breakdown
                  if (summary.categoryBreakdown.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: AppTheme.cardDecoration(context, radius: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.dailySpendingCategoriesTitle,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          for (var i = 0;
                              i < summary.categoryBreakdown.length;
                              i++) ...<Widget>[
                            _DayCategoryRow(
                              entry: summary.categoryBreakdown[i],
                              currencyCode: currencyCode,
                            ),
                            if (i < summary.categoryBreakdown.length - 1)
                              const SizedBox(height: 10),
                          ],
                        ],
                      ),
                    ),
                  ],

                  // 4. Selected day's expense transactions
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.dailySpendingTransactionsTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          l10n.transactionsCountLabel(summary.transactionCount),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (summary.expenseTransactions.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 22,
                      ),
                      decoration: AppTheme.cardDecoration(context, radius: 18),
                      child: Column(
                        children: <Widget>[
                          Icon(
                            Icons.check_circle_outline_rounded,
                            size: 32,
                            color: AppTheme.incomeOf(context),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.dailySpendingEmptyDay,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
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
                            for (var i = 0;
                                i < summary.expenseTransactions.length;
                                i++)
                              (() {
                                final Transaction tx =
                                    summary.expenseTransactions[i];
                                final Category? cat = categories
                                    .where((c) => c.id == tx.categoryId)
                                    .firstOrNull;
                                final PaymentMethod? pm =
                                    tx.paymentMethodId == null
                                        ? null
                                        : methods
                                            .where(
                                              (m) => m.id == tx.paymentMethodId,
                                            )
                                            .firstOrNull;
                                return TransactionTile(
                                  transaction: tx,
                                  category: cat,
                                  paymentMethod: pm,
                                  currencyCode: currencyCode,
                                  showDivider:
                                      i < summary.expenseTransactions.length - 1,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => TransactionDetailsPage(
                                        transaction: tx,
                                      ),
                                    ),
                                  ),
                                );
                              })(),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SevenDayBarStrip extends StatelessWidget {
  const _SevenDayBarStrip({
    required this.points,
    required this.selectedDay,
    required this.safeLimitMinor,
    required this.weekdayFormat,
    required this.onSelectDay,
  });

  final List<DayExpensePoint> points;
  final DateTime selectedDay;
  final int? safeLimitMinor;
  final DateFormat weekdayFormat;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    var maxValue = safeLimitMinor ?? 0;
    for (final p in points) {
      if (p.totalExpenseMinor > maxValue) {
        maxValue = p.totalExpenseMinor;
      }
    }
    if (maxValue <= 0) maxValue = 1;

    return SizedBox(
      height: 112,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          for (final point in points)
            Expanded(
              child: _DayBarColumn(
                point: point,
                selected: AppDates.isSameDay(point.day, selectedDay),
                fraction: (point.totalExpenseMinor / maxValue).clamp(0.0, 1.0),
                isOverLimit:
                    safeLimitMinor != null &&
                    safeLimitMinor! > 0 &&
                    point.totalExpenseMinor > safeLimitMinor!,
                weekdayLabel: AppDates.format(weekdayFormat, point.day),
                onTap: () => onSelectDay(point.day),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayBarColumn extends StatelessWidget {
  const _DayBarColumn({
    required this.point,
    required this.selected,
    required this.fraction,
    required this.isOverLimit,
    required this.weekdayLabel,
    required this.onTap,
  });

  final DayExpensePoint point;
  final bool selected;
  final double fraction;
  final bool isOverLimit;
  final String weekdayLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final barColor = isOverLimit
        ? theme.colorScheme.error
        : selected
            ? theme.colorScheme.primary
            : theme.colorScheme.primary.withValues(alpha: isDark ? 0.55 : 0.45);
    final barHeight = point.totalExpenseMinor <= 0
        ? 4.0
        : (64.0 * fraction).clamp(8.0, 64.0);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primaryContainer.withValues(
                  alpha: isDark ? 0.45 : 0.65,
                )
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: selected
              ? Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.45),
                )
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: selected ? 18 : 14,
                  height: barHeight,
                  decoration: BoxDecoration(
                    color: point.totalExpenseMinor <= 0
                        ? theme.colorScheme.outlineVariant.withValues(
                            alpha: 0.55,
                          )
                        : barColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${point.day.day}',
              maxLines: 1,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface,
                fontFeatures: AppTheme.tabularFigures,
                fontSize: 11,
              ),
            ),
            Text(
              weekdayLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 9.5,
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayCategoryRow extends StatelessWidget {
  const _DayCategoryRow({required this.entry, required this.currencyCode});

  final CategoryExpense entry;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final catColor = AppTheme.categoryColorOf(context, entry.category.color);
    final catSoft = AppTheme.categorySoftOf(context, entry.category.color);
    final pct = (entry.share * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: catSoft,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                CategoryIcons.fromName(entry.category.icon),
                size: 16,
                color: catColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                entry.category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              Money.format(entry.totalMinor, currencyCode: currencyCode),
              textDirection: TextDirection.ltr,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: catSoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$pct%',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: catColor,
                  fontWeight: FontWeight.w800,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: entry.share.clamp(0.0, 1.0),
            minHeight: 5,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(catColor),
          ),
        ),
      ],
    );
  }
}
