import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/app_dates.dart';
import '../../../../../core/utils/digits.dart';
import '../../../../../core/utils/money.dart';
import '../../../../categories/presentation/cubit/categories_cubit.dart';
import '../../../../common/widgets/app_snack_bar.dart';
import '../../../../periods/presentation/cubit/periods_cubit.dart';
import '../../../../periods/presentation/widgets/period_error_text.dart';
import '../../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../../statistics/presentation/cubit/statistics_cubit.dart';
import '../../../../transactions/presentation/cubit/transactions_cubit.dart';
import '../../../domain/entities/project_entry.dart';
import '../../../domain/entities/project_summary.dart';
import '../../manager/projects_cubit.dart';

/// Opens a dialog allowing the user to transfer cash out of an active
/// project's box into either the active monthly cycle or accumulated savings.
Future<bool?> showProjectTransferDialog(
  BuildContext context, {
  required ProjectSummary summary,
}) {
  return showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) =>
        _ProjectTransferDialog(summary: summary),
  );
}

class _ProjectTransferDialog extends StatefulWidget {
  const _ProjectTransferDialog({required this.summary});

  final ProjectSummary summary;

  @override
  State<_ProjectTransferDialog> createState() => _ProjectTransferDialogState();
}

class _ProjectTransferDialogState extends State<_ProjectTransferDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  ProjectTransferDestination _destination =
      ProjectTransferDestination.monthlyPeriod;
  late final TextEditingController _amountController;
  late final TextEditingController _titleController;
  bool _titleInitialized = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _titleController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_titleInitialized) {
      final l10n = AppLocalizations.of(context)!;
      _titleController.text = l10n.projectTransferDefaultTitle(
        widget.summary.project.name,
      );
      _titleInitialized = true;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    final l10n = AppLocalizations.of(context)!;
    final amountMinor = Money.tryParseMajorToMinor(_amountController.text)!;

    setState(() => _submitting = true);
    final projectsCubit = context.read<ProjectsCubit>();
    final periodsCubit = context.read<PeriodsCubit>();
    final transactionsCubit = context.read<TransactionsCubit>();
    final categoriesCubit = context.read<CategoriesCubit>();
    final statisticsCubit = context.read<StatisticsCubit>();

    final ok = await projectsCubit.transferFunds(
      projectId: widget.summary.project.id,
      destination: _destination,
      amountMinor: amountMinor,
      title: _titleController.text.trim().isEmpty
          ? l10n.projectTransferDefaultTitle(widget.summary.project.name)
          : _titleController.text.trim(),
      categoryName: l10n.projectTransferCategoryName,
      date: AppDates.startOfDay(DateTime.now()),
    );
    if (!mounted) return;
    if (ok) {
      await Future.wait<void>(<Future<void>>[
        periodsCubit.refresh(),
        transactionsCubit.refresh(),
        categoriesCubit.refresh(),
        statisticsCubit.refresh(),
      ]);
      if (mounted) Navigator.of(context).pop(true);
    } else {
      setState(() => _submitting = false);
      showErrorSnackBar(
        context,
        periodErrorMessage(
          l10n,
          projectsCubit.state.errorCode ?? 'error_generic',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    final availableMinor = widget.summary.availableBalanceMinor;

    return AlertDialog(
      title: Text(l10n.projectTransferTitle),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: 0.6,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.projectTransferAvailable(
                          Money.format(
                            availableMinor,
                            currencyCode: currencyCode,
                          ),
                        ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.primary,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _amountController.text = Money.formatEditable(
                          availableMinor,
                        );
                      },
                      child: Text(l10n.projectTransferAll),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.projectTransferDestination,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              RadioGroup<ProjectTransferDestination>(
                groupValue: _destination,
                onChanged: (ProjectTransferDestination? value) {
                  if (value != null) setState(() => _destination = value);
                },
                child: Column(
                  children: <Widget>[
                    RadioListTile<ProjectTransferDestination>(
                      contentPadding: EdgeInsets.zero,
                      value: ProjectTransferDestination.monthlyPeriod,
                      title: Text(l10n.projectTransferToMonthly),
                      subtitle: Text(l10n.projectTransferToMonthlyHint),
                    ),
                    RadioListTile<ProjectTransferDestination>(
                      contentPadding: EdgeInsets.zero,
                      value: ProjectTransferDestination.accumulatedSavings,
                      title: Text(l10n.projectTransferToSavings),
                      subtitle: Text(l10n.projectTransferToSavingsHint),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountController,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: const <TextInputFormatter>[
                  AmountInputFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: l10n.projectEntryAmount,
                  suffixText: currencyCode,
                  prefixIcon: const Icon(Icons.swap_horiz_rounded),
                ),
                validator: (String? value) {
                  final parsed = Money.tryParseMajorToMinor(value ?? '');
                  if (parsed == null || parsed <= 0) {
                    return l10n.errorProjectTransferAmountInvalid;
                  }
                  if (parsed > availableMinor) {
                    return l10n.errorProjectInsufficientBalance;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                maxLength: 200,
                inputFormatters: const <TextInputFormatter>[
                  DigitNormalizingFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: l10n.projectEntryTitle,
                  counterText: '',
                  prefixIcon: const Icon(Icons.title_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(l10n.commonConfirm),
        ),
      ],
    );
  }
}
