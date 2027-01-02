import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:amizan/l10n/app_localizations.dart';
import '../../../common/widgets/app_snack_bar.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../domain/entities/payment_method.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../../../common/widgets/empty_state.dart';
import '../../../recurring/presentation/cubit/recurring_cubit.dart';
import '../../../transactions/presentation/cubit/transactions_cubit.dart';
import '../cubit/payment_methods_cubit.dart';
import '../cubit/payment_methods_state.dart';
import '../widgets/payment_method_form_dialog.dart';

/// Manage payment methods: add, rename, change type, enable/disable, or
/// permanently delete (safely keeping linked transactions intact or optionally
/// moving them to another method). No real banking integration.
class PaymentMethodsPage extends StatelessWidget {
  const PaymentMethodsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.paymentMethodsTitle),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: l10n.commonAdd,
            onPressed: () => _showFormDialog(context),
          ),
        ],
      ),
      body: BlocListener<PaymentMethodsCubit, PaymentMethodsState>(
        listener: (BuildContext context, PaymentMethodsState state) {
          if (state.errorCode != null) {
            showErrorSnackBar(
              context,
              periodErrorMessage(l10n, state.errorCode!),
            );
            context.read<PaymentMethodsCubit>().clearError();
          }
        },
        child: BlocBuilder<PaymentMethodsCubit, PaymentMethodsState>(
          builder: (BuildContext context, PaymentMethodsState state) {
            if (state.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.methods.isEmpty) {
              return EmptyState(
                icon: Icons.payments_outlined,
                title: l10n.paymentMethodsEmptyTitle,
                body: l10n.paymentMethodsEmptyBody,
                action: FilledButton.icon(
                  onPressed: () => _showFormDialog(context),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.paymentMethodsAddTitle),
                ),
              );
            }
            final theme = Theme.of(context);
            final allTransactions =
                context.watch<TransactionsCubit>().state.transactions;
            var allRecurring = const <dynamic>[];
            try {
              allRecurring = context.watch<RecurringCubit>().state.rules;
            } catch (_) {
              allRecurring = const <dynamic>[];
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: <Widget>[
                Container(
                  decoration: AppTheme.cardDecoration(context, radius: 18),
                  clipBehavior: Clip.antiAlias,
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      children: <Widget>[
                        for (
                          var i = 0;
                          i < state.methods.length;
                          i++
                        ) ...<Widget>[
                          Builder(
                            builder: (BuildContext context) {
                              final method = state.methods[i];
                              final muted = !method.isActive;
                              final usedByTx = allTransactions
                                  .where((t) => t.paymentMethodId == method.id)
                                  .length;
                              final usedByRecurring = allRecurring
                                  .where(
                                    (dynamic r) =>
                                        r.paymentMethodId == method.id,
                                  )
                                  .length;
                              final totalUsage = usedByTx + usedByRecurring;
                              final subtitleParts = <String>[
                                paymentMethodTypeLabel(l10n, method.type),
                                if (totalUsage > 0)
                                  l10n.categoriesUsedBy(totalUsage),
                                if (!method.isActive)
                                  l10n.paymentMethodsDisabled,
                              ];
                              return ListTile(
                                contentPadding: const EdgeInsetsDirectional.fromSTEB(
                                  14,
                                  6,
                                  8,
                                  6,
                                ),
                                onLongPress: () {
                                  HapticFeedback.mediumImpact();
                                  _confirmDelete(
                                    context,
                                    method: method,
                                    otherMethods: state.methods
                                        .where((m) => m.id != method.id)
                                        .toList(),
                                    usageCount: totalUsage,
                                  );
                                },
                                leading: Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: muted
                                        ? theme
                                              .colorScheme
                                              .surfaceContainerHighest
                                        : AppTheme.categorySoftOf(
                                            context,
                                            CategoryIcons.paymentMethodColor(
                                              method.type.name,
                                            ),
                                          ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: (muted
                                              ? theme.colorScheme.outlineVariant
                                              : AppTheme.categoryColorOf(
                                                  context,
                                                  CategoryIcons
                                                      .paymentMethodColor(
                                                    method.type.name,
                                                  ),
                                                ))
                                          .withValues(alpha: 0.34),
                                    ),
                                  ),
                                  child: Icon(
                                    CategoryIcons.paymentMethodIcon(
                                      method.type.name,
                                    ),
                                    size: 21,
                                    color: muted
                                        ? theme.colorScheme.onSurfaceVariant
                                        : AppTheme.categoryColorOf(
                                            context,
                                            CategoryIcons.paymentMethodColor(
                                              method.type.name,
                                            ),
                                          ),
                                  ),
                                ),
                                title: Text(
                                  method.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: muted
                                        ? theme.colorScheme.onSurfaceVariant
                                        : theme.colorScheme.onSurface,
                                  ),
                                ),
                                subtitle: Text(
                                  subtitleParts.join(' • '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 20,
                                      ),
                                      tooltip: l10n.commonEdit,
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _showFormDialog(
                                        context,
                                        existing: method,
                                      ),
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20,
                                        color: theme.colorScheme.error,
                                      ),
                                      tooltip: l10n.commonDelete,
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _confirmDelete(
                                        context,
                                        method: method,
                                        otherMethods: state.methods
                                            .where((m) => m.id != method.id)
                                            .toList(),
                                        usageCount: totalUsage,
                                      ),
                                    ),
                                    Transform.scale(
                                      scale: 0.86,
                                      child: Switch(
                                        value: method.isActive,
                                        onChanged: (bool value) => context
                                            .read<PaymentMethodsCubit>()
                                            .setActive(method.id, value),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          if (i < state.methods.length - 1)
                            const Divider(height: 1, indent: 68, endIndent: 16),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _showFormDialog(
    BuildContext context, {
    PaymentMethod? existing,
  }) async {
    final saved = await showPaymentMethodFormDialog(
      context,
      existing: existing,
    );
    if (saved == true && context.mounted) {
      showSuccessSnackBar(
        context,
        AppLocalizations.of(context)!.paymentMethodsSaved,
      );
    }
  }

  Future<void> _confirmDelete(
    BuildContext context, {
    required PaymentMethod method,
    required List<PaymentMethod> otherMethods,
    required int usageCount,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    int? reassignToId;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setDialogState) =>
            AlertDialog(
              title: Text(l10n.paymentMethodsDeleteTitle),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    usageCount > 0
                        ? l10n.paymentMethodsDeleteWithUsage(usageCount)
                        : l10n.paymentMethodsDeleteBody(method.name),
                  ),
                  if (usageCount > 0 && otherMethods.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int?>(
                      key: ValueKey<int?>(reassignToId),
                      initialValue: reassignToId,
                      decoration: InputDecoration(
                        labelText: l10n.paymentMethodsMoveTo,
                      ),
                      items: <DropdownMenuItem<int?>>[
                        DropdownMenuItem<int?>(
                          child: Text(l10n.paymentMethodsKeepUnassigned),
                        ),
                        for (final other in otherMethods)
                          DropdownMenuItem<int?>(
                            value: other.id,
                            child: Text(other.name),
                          ),
                      ],
                      onChanged: (int? value) =>
                          setDialogState(() => reassignToId = value),
                    ),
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
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final cubit = context.read<PaymentMethodsCubit>();
    final transactionsCubit = context.read<TransactionsCubit>();
    RecurringCubit? recurringCubit;
    try {
      recurringCubit = context.read<RecurringCubit>();
    } catch (_) {
      recurringCubit = null;
    }

    final ok = await cubit.deletePaymentMethod(
      method.id,
      reassignToId: reassignToId,
    );
    if (!context.mounted) return;
    if (ok) {
      await transactionsCubit.refresh();
      transactionsCubit.pruneDeletedPaymentMethodFilter(
        cubit.state.methods.map((m) => m.id).toSet(),
      );
      if (recurringCubit != null) {
        await recurringCubit.refresh();
      }
      if (context.mounted) {
        showInfoSnackBar(context, l10n.paymentMethodsDeleted);
      }
    }
  }
}
