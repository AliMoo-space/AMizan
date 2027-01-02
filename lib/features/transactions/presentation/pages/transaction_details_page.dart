import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:amizan/l10n/app_localizations.dart';
import '../../../common/widgets/app_snack_bar.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/transaction.dart';
import '../../../categories/presentation/cubit/categories_cubit.dart';
import '../../../payment_methods/presentation/cubit/payment_methods_cubit.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../cubit/transactions_cubit.dart';
import '../widgets/add_edit_transaction_sheet.dart';

/// Read-only details of one transaction, with edit and delete
/// actions. Deleting asks for confirmation first. Pops with `true`
/// when the transaction was deleted or edited, so the caller can show
/// feedback (the cubits already reloaded by then).
class TransactionDetailsPage extends StatelessWidget {
  const TransactionDetailsPage({super.key, required this.transaction});

  final Transaction transaction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final dateFormat = DateFormat.yMMMMEEEEd(locale);
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    final category = context
        .watch<CategoriesCubit>()
        .state
        .categories
        .where((c) => c.id == transaction.categoryId)
        .firstOrNull;
    final paymentMethod = transaction.paymentMethodId == null
        ? null
        : context
            .watch<PaymentMethodsCubit>()
            .state
            .methods
            .where((m) => m.id == transaction.paymentMethodId)
            .firstOrNull;
    final typeLabel = switch (transaction.type) {
      TransactionType.income => l10n.transactionsFilterIncome,
      TransactionType.expense => l10n.transactionsFilterExpense,
      TransactionType.savings => l10n.transactionsFilterSavings,
    };
    final amountPrefix = switch (transaction.type) {
      TransactionType.income => '+',
      TransactionType.expense => '−',
      TransactionType.savings => '↗',
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.transactionDetailsTitle),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: l10n.commonEdit,
            onPressed: () async {
              final edited = await showAddEditTransactionSheet(
                context,
                existing: transaction,
              );
              if (edited == true && context.mounted) {
                showSuccessSnackBar(context, l10n.transactionsUpdated);
                Navigator.of(context).pop(true);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: l10n.commonDelete,
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: <Widget>[
          Builder(
            builder: (BuildContext context) {
              final theme = Theme.of(context);
              final badgeColor = category != null
                  ? AppTheme.categoryColorOf(context, category.color)
                  : theme.colorScheme.primary;
              final badgeBackground = category != null
                  ? AppTheme.categorySoftOf(context, category.color)
                  : theme.colorScheme.primaryContainer;
              final amountColor = switch (transaction.type) {
                TransactionType.income => AppTheme.incomeOf(context),
                TransactionType.expense => theme.colorScheme.error,
                TransactionType.savings => theme.colorScheme.primary,
              };
              final amountSoft = switch (transaction.type) {
                TransactionType.income => AppTheme.incomeSoftOf(context),
                TransactionType.expense => AppTheme.expenseSoftOf(context),
                TransactionType.savings => theme.colorScheme.primaryContainer,
              };
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                decoration: AppTheme.cardDecoration(context),
                child: Column(
                  children: <Widget>[
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: badgeBackground,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        CategoryIcons.fromName(category?.icon ?? 'circle'),
                        color: badgeColor,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      transaction.title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: amountSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$amountPrefix '
                        '${Money.format(transaction.amountMinor, currencyCode: currencyCode)}',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: amountColor,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: AppTheme.cardDecoration(context),
            child: Column(
              children: <Widget>[
                _Row(
                  label: l10n.transactionType,
                  value: typeLabel,
                  color: switch (transaction.type) {
                    TransactionType.income => AppTheme.incomeOf(context),
                    TransactionType.expense => Theme.of(context).colorScheme.error,
                    TransactionType.savings => Theme.of(context).colorScheme.primary,
                  },
                ),
                const Divider(height: 1),
                _Row(
                  label: l10n.transactionCategory,
                  value: category?.name ?? l10n.transactionUnknownCategory,
                ),
                const Divider(height: 1),
                _Row(
                  label: l10n.transactionDate,
                  value: AppDates.format(dateFormat, transaction.date),
                ),
                if (transaction.time != null) ...<Widget>[
                  const Divider(height: 1),
                  _Row(
                    label: l10n.transactionTime,
                    value: AppDates.formatStoredTime(
                      transaction.time!,
                      locale: locale,
                    ),
                  ),
                ],
                const Divider(height: 1),
                _Row(
                  label: l10n.transactionPaymentMethod,
                  value:
                      paymentMethod?.name ?? l10n.transactionPaymentMethodNone,
                ),
                if (transaction.description != null &&
                    transaction.description!.isNotEmpty) ...<Widget>[
                  const Divider(height: 1),
                  _Row(
                    label: l10n.transactionDescription,
                    value: transaction.description!,
                  ),
                ],
                if (transaction.notes != null &&
                    transaction.notes!.isNotEmpty) ...<Widget>[
                  const Divider(height: 1),
                  _Row(label: l10n.transactionNotes, value: transaction.notes!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.transactionsDeleteTitle),
        content: Text(l10n.transactionsDeleteBody),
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
    final deleted = await context
        .read<TransactionsCubit>()
        .deleteTransaction(transaction.id);
    if (!context.mounted) return;
    if (deleted) {
      Navigator.of(context).pop(true);
    } else {
      showErrorSnackBar(
        context,
        periodErrorMessage(
          l10n,
          context.read<TransactionsCubit>().state.errorCode ?? 'error_generic',
        ),
      );
    }
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: color,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
