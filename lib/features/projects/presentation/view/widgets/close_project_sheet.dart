import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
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
import '../../../domain/entities/project_summary.dart';
import '../../manager/projects_cubit.dart';

enum _CloseSettlementMode { monthly, savings, split, archiveOnly }

/// Opens a modal bottom sheet to close an active project, showing a reminder
/// if any team member still has an unpaid agreed balance and offering
/// settlement options for any remaining balance in the project box.
Future<bool?> showCloseProjectSheet(
  BuildContext context, {
  required ProjectDetails details,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) => _CloseProjectSheet(details: details),
  );
}

class _CloseProjectSheet extends StatefulWidget {
  const _CloseProjectSheet({required this.details});

  final ProjectDetails details;

  @override
  State<_CloseProjectSheet> createState() => _CloseProjectSheetState();
}

class _CloseProjectSheetState extends State<_CloseProjectSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late DateTime _endDate;
  late _CloseSettlementMode _mode;
  late final TextEditingController _splitMonthlyController;
  late final TextEditingController _splitSavingsController;
  bool _submitting = false;

  int get _availableMinor => widget.details.summary.availableBalanceMinor;
  bool get _hasPositiveBalance => _availableMinor > 0;

  @override
  void initState() {
    super.initState();
    final today = AppDates.startOfDay(DateTime.now());
    final start = AppDates.startOfDay(widget.details.project.startDate);
    _endDate = today.isBefore(start) ? start : today;
    _mode = _hasPositiveBalance
        ? _CloseSettlementMode.monthly
        : _CloseSettlementMode.archiveOnly;
    _splitMonthlyController = TextEditingController();
    _splitSavingsController = TextEditingController();
  }

  @override
  void dispose() {
    _splitMonthlyController.dispose();
    _splitSavingsController.dispose();
    super.dispose();
  }

  Future<void> _pickEndDate() async {
    final start = AppDates.startOfDay(widget.details.project.startDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate,
      firstDate: start,
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _endDate = AppDates.startOfDay(picked));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    final l10n = AppLocalizations.of(context)!;

    int toMonthly = 0;
    int toSavings = 0;
    if (_hasPositiveBalance) {
      switch (_mode) {
        case _CloseSettlementMode.monthly:
          toMonthly = _availableMinor;
        case _CloseSettlementMode.savings:
          toSavings = _availableMinor;
        case _CloseSettlementMode.split:
          final mText = _splitMonthlyController.text.trim();
          final sText = _splitSavingsController.text.trim();
          toMonthly = mText.isEmpty ? 0 : (Money.tryParseMajorToMinor(mText) ?? 0);
          toSavings = sText.isEmpty ? 0 : (Money.tryParseMajorToMinor(sText) ?? 0);
          if (toMonthly + toSavings > _availableMinor) {
            showErrorSnackBar(context, l10n.projectCloseSplitMismatch);
            return;
          }
        case _CloseSettlementMode.archiveOnly:
          break;
      }
    }

    setState(() => _submitting = true);
    final projectsCubit = context.read<ProjectsCubit>();
    final periodsCubit = context.read<PeriodsCubit>();
    final transactionsCubit = context.read<TransactionsCubit>();
    final categoriesCubit = context.read<CategoriesCubit>();
    final statisticsCubit = context.read<StatisticsCubit>();

    final ok = await projectsCubit.closeProject(
      projectId: widget.details.project.id,
      endDate: _endDate,
      transferToMonthlyMinor: toMonthly,
      transferToSavingsMinor: toSavings,
      transferTitle: l10n.projectTransferDefaultTitle(
        widget.details.project.name,
      ),
      categoryName: l10n.projectTransferCategoryName,
    );
    if (!mounted) return;
    if (ok) {
      if (toMonthly > 0 || toSavings > 0) {
        await Future.wait<void>(<Future<void>>[
          periodsCubit.refresh(),
          transactionsCubit.refresh(),
          categoriesCubit.refresh(),
          statisticsCubit.refresh(),
        ]);
      }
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
    final dateFmt = DateFormat.yMMMd(Localizations.localeOf(context).toString());
    final unpaidMembers = widget.details.unpaidMembers;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.projectCloseTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              if (unpaidMembers.isNotEmpty) ...<Widget>[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.warningSoftOf(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: theme.colorScheme.secondary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.warning_amber_rounded,
                            color: theme.colorScheme.secondary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.projectCloseUnpaidTeamWarning,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.secondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (final member in unpaidMembers)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            '• ${member.member.name}: ${Money.format(member.unpaidRemainingMinor, currencyCode: currencyCode)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              InkWell(
                onTap: _pickEndDate,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: l10n.projectEndDate,
                    prefixIcon: const Icon(Icons.event_available_outlined),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(AppDates.format(dateFmt, _endDate)),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.projectCloseSettlementTitle,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              if (!_hasPositiveBalance)
                Text(
                  l10n.projectCloseSettlementNone,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else ...<Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.incomeSoftOf(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    l10n.projectTransferAvailable(
                      Money.format(_availableMinor, currencyCode: currencyCode),
                    ),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.incomeOf(context),
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                RadioGroup<_CloseSettlementMode>(
                  groupValue: _mode,
                  onChanged: (_CloseSettlementMode? value) {
                    if (value != null) setState(() => _mode = value);
                  },
                  child: Column(
                    children: <Widget>[
                      RadioListTile<_CloseSettlementMode>(
                        contentPadding: EdgeInsets.zero,
                        value: _CloseSettlementMode.monthly,
                        title: Text(l10n.projectCloseModeMonthly),
                      ),
                      RadioListTile<_CloseSettlementMode>(
                        contentPadding: EdgeInsets.zero,
                        value: _CloseSettlementMode.savings,
                        title: Text(l10n.projectCloseModeSavings),
                      ),
                      RadioListTile<_CloseSettlementMode>(
                        contentPadding: EdgeInsets.zero,
                        value: _CloseSettlementMode.split,
                        title: Text(l10n.projectCloseModeSplit),
                      ),
                      RadioListTile<_CloseSettlementMode>(
                        contentPadding: EdgeInsets.zero,
                        value: _CloseSettlementMode.archiveOnly,
                        title: Text(l10n.projectCloseModeArchiveOnly),
                      ),
                    ],
                  ),
                ),
                if (_mode == _CloseSettlementMode.split) ...<Widget>[
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextFormField(
                          controller: _splitMonthlyController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: const <TextInputFormatter>[
                            AmountInputFormatter(),
                          ],
                          decoration: InputDecoration(
                            labelText: l10n.projectCloseSplitMonthly,
                            suffixText: currencyCode,
                          ),
                          validator: (String? value) {
                            final trimmed = (value ?? '').trim();
                            if (trimmed.isEmpty) return null;
                            final parsed = Money.tryParseMajorToMinor(trimmed);
                            if (parsed == null || parsed < 0) {
                              return l10n.errorProjectTransferAmountInvalid;
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _splitSavingsController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: const <TextInputFormatter>[
                            AmountInputFormatter(),
                          ],
                          decoration: InputDecoration(
                            labelText: l10n.projectCloseSplitSavings,
                            suffixText: currencyCode,
                          ),
                          validator: (String? value) {
                            final trimmed = (value ?? '').trim();
                            if (trimmed.isEmpty) return null;
                            final parsed = Money.tryParseMajorToMinor(trimmed);
                            if (parsed == null || parsed < 0) {
                              return l10n.errorProjectTransferAmountInvalid;
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ],
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _submitting
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: Text(l10n.commonCancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: _submitting ? null : _submit,
                      child: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.projectCloseConfirm),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
