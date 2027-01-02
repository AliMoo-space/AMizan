import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:amizan/l10n/app_localizations.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/category.dart';
import '../../../../domain/entities/payment_method.dart';
import '../../../../domain/entities/transaction.dart';

/// One transaction row: category icon inside a softly tinted rounded badge
/// derived from the category's color, crisp title + metadata subtitle, and
/// signed tabular amount in the Income/Expense semantic token.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.category,
    required this.paymentMethod,
    required this.currencyCode,
    this.onTap,
    this.onLongPress,
    this.showDivider = true,
  });

  final Transaction transaction;
  final Category? category;
  final PaymentMethod? paymentMethod;
  final String currencyCode;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isSavings = transaction.type == TransactionType.savings;
    final amountColor = switch (transaction.type) {
      TransactionType.income => AppTheme.incomeOf(context),
      TransactionType.expense => theme.colorScheme.error,
      TransactionType.savings => theme.colorScheme.primary,
    };
    final amountPrefix = switch (transaction.type) {
      TransactionType.income => '+',
      TransactionType.expense => '−',
      TransactionType.savings => '↗',
    };
    final badgeColor = category != null
        ? AppTheme.categoryColorOf(context, category!.color)
        : theme.colorScheme.primary;
    final badgeBackground = category != null
        ? AppTheme.categorySoftOf(context, category!.color)
        : theme.colorScheme.primaryContainer;

    final categoryName = category?.name ?? l10n.transactionUnknownCategory;
    final showSavingsTag =
        isSavings &&
        categoryName.trim().toLowerCase() !=
            l10n.transactionsFilterSavings.trim().toLowerCase();
    final locale = Localizations.localeOf(context).languageCode;
    final formattedTime = transaction.time == null
        ? null
        : AppDates.formatStoredTime(transaction.time!, locale: locale);
    final metaParts = <String>[
      if (showSavingsTag) l10n.transactionsFilterSavings,
      categoryName,
      if (formattedTime != null) formattedTime,
      if (paymentMethod != null) paymentMethod!.name,
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: badgeBackground,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: badgeColor.withValues(
                        alpha: theme.brightness == Brightness.dark
                            ? 0.34
                            : 0.24,
                      ),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    CategoryIcons.fromName(category?.icon ?? 'circle'),
                    color: badgeColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        transaction.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        metaParts.join(' • '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isSavings
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 136),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (isSavings) ...<Widget>[
                          Icon(
                            Icons.savings_outlined,
                            size: 15,
                            color: amountColor,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          '$amountPrefix '
                          '${Money.format(transaction.amountMinor, currencyCode: currencyCode)}',
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: amountColor,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: 68,
            endIndent: 14,
            color: theme.dividerColor.withValues(alpha: 0.7),
          ),
      ],
    );
  }
}

/// Date group header shown above a day's transaction card.
class DayHeader extends StatelessWidget {
  const DayHeader({
    super.key,
    required this.day,
    required this.netMinor,
    required this.currencyCode,
    this.expenseMinor,
    this.incomeMinor,
  });

  final DateTime day;
  final int netMinor;
  final String currencyCode;
  final int? expenseMinor;
  final int? incomeMinor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final dateFormat = DateFormat.yMMMMEEEEd(locale);
    final theme = Theme.of(context);

    final exp = expenseMinor ?? 0;
    final inc = incomeMinor ?? 0;
    final hasExplicitBreakdown = expenseMinor != null || incomeMinor != null;

    Widget buildPill({
      required String text,
      required Color bg,
      required Color fg,
      bool forceLtr = false,
    }) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        textDirection: forceLtr ? TextDirection.ltr : null,
        style: theme.textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
          fontFeatures: AppTheme.tabularFigures,
        ),
      ),
    );

    final Widget trailing;
    if (hasExplicitBreakdown && exp > 0 && inc > 0) {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          buildPill(
            text: l10n.dailySpendingDayPill(
              Money.format(exp, currencyCode: currencyCode),
            ),
            bg: AppTheme.expenseSoftOf(context),
            fg: theme.colorScheme.error,
          ),
          const SizedBox(width: 6),
          buildPill(
            text: '+${Money.format(inc, currencyCode: currencyCode)}',
            bg: AppTheme.incomeSoftOf(context),
            fg: AppTheme.incomeOf(context),
            forceLtr: true,
          ),
        ],
      );
    } else if (hasExplicitBreakdown && exp > 0 && inc == 0) {
      trailing = buildPill(
        text: l10n.dailySpendingDayPill(
          Money.format(exp, currencyCode: currencyCode),
        ),
        bg: AppTheme.expenseSoftOf(context),
        fg: theme.colorScheme.error,
      );
    } else {
      final isPositive = netMinor > 0;
      final isNegative = netMinor < 0;
      final pillBg = isPositive
          ? AppTheme.incomeSoftOf(context)
          : isNegative
              ? AppTheme.expenseSoftOf(context)
              : theme.colorScheme.surfaceContainerHighest;
      final pillFg = isPositive
          ? AppTheme.incomeOf(context)
          : isNegative
              ? theme.colorScheme.error
              : theme.colorScheme.onSurfaceVariant;
      final formattedNet = isPositive
          ? '+${Money.format(netMinor, currencyCode: currencyCode)}'
          : Money.format(netMinor, currencyCode: currencyCode);
      trailing = buildPill(
        text: formattedNet,
        bg: pillBg,
        fg: pillFg,
        forceLtr: true,
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Expanded(
            child: Text(
              AppDates.format(dateFormat, day),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
  }
}
