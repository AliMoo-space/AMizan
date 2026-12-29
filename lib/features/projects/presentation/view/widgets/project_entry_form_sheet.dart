import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/l10n/app_localizations.dart';

import '../../../../../core/utils/app_dates.dart';
import '../../../../../core/utils/digits.dart';
import '../../../../../core/utils/money.dart';
import '../../../../common/widgets/app_snack_bar.dart';
import '../../../../periods/presentation/widgets/period_error_text.dart';
import '../../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../domain/entities/project_entry.dart';
import '../../../domain/entities/project_member.dart';
import '../../manager/projects_cubit.dart';

/// Opens a modal bottom sheet to record a client payment, project expense,
/// or payout to a team member.
Future<bool?> showProjectEntryFormSheet(
  BuildContext context, {
  required int projectId,
  required ProjectEntryType initialType,
  required List<ProjectMemberSummary> members,
  int? initialMemberId,
  int clientRemainingMinor = 0,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) => _ProjectEntryFormSheet(
      projectId: projectId,
      initialType: initialType,
      members: members,
      initialMemberId: initialMemberId,
      clientRemainingMinor: clientRemainingMinor,
    ),
  );
}

class _ProjectEntryFormSheet extends StatefulWidget {
  const _ProjectEntryFormSheet({
    required this.projectId,
    required this.initialType,
    required this.members,
    this.initialMemberId,
    this.clientRemainingMinor = 0,
  });

  final int projectId;
  final ProjectEntryType initialType;
  final List<ProjectMemberSummary> members;
  final int? initialMemberId;
  final int clientRemainingMinor;

  @override
  State<_ProjectEntryFormSheet> createState() => _ProjectEntryFormSheetState();
}

class _ProjectEntryFormSheetState extends State<_ProjectEntryFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late ProjectEntryType _type;
  int? _memberId;
  late final TextEditingController _amountController;
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late DateTime _date;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _memberId =
        widget.initialMemberId ?? widget.members.firstOrNull?.member.id;
    _amountController = TextEditingController();
    _titleController = TextEditingController();
    _notesController = TextEditingController();
    _date = AppDates.startOfDay(DateTime.now());
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  ProjectMemberSummary? get _selectedMember => _memberId == null
      ? null
      : widget.members
            .where((ProjectMemberSummary m) => m.member.id == _memberId)
            .firstOrNull;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _date = AppDates.startOfDay(picked));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    final l10n = AppLocalizations.of(context)!;
    final amountMinor = Money.tryParseMajorToMinor(_amountController.text)!;
    final rawTitle = _titleController.text.trim();
    final String resolvedTitle;
    if (rawTitle.isNotEmpty) {
      resolvedTitle = rawTitle;
    } else if (_type == ProjectEntryType.memberPayout &&
        _selectedMember != null) {
      resolvedTitle =
          '${l10n.projectEntryMemberPayout}: ${_selectedMember!.member.name}';
    } else if (_type == ProjectEntryType.income) {
      resolvedTitle = l10n.projectEntryPayment;
    } else {
      resolvedTitle = l10n.projectEntryExpense;
    }

    setState(() => _submitting = true);
    final cubit = context.read<ProjectsCubit>();
    final ok = await cubit.addEntry(
      projectId: widget.projectId,
      type: _type,
      amountMinor: amountMinor,
      title: resolvedTitle,
      memberId: _type == ProjectEntryType.memberPayout ? _memberId : null,
      date: _date,
      notes: _notesController.text,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _submitting = false);
      showErrorSnackBar(
        context,
        periodErrorMessage(l10n, cubit.state.errorCode ?? 'error_generic'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    final dateFmt = DateFormat.yMMMd(Localizations.localeOf(context).toString());
    final selectedMember = _selectedMember;
    final hasMembers = widget.members.isNotEmpty;

    final titleLabel = switch (_type) {
      ProjectEntryType.income => l10n.projectAddPayment,
      ProjectEntryType.expense => l10n.projectAddExpense,
      ProjectEntryType.memberPayout => l10n.projectEntryMemberPayout,
      _ => l10n.projectAddPayment,
    };
    final titleHint = switch (_type) {
      ProjectEntryType.income => l10n.projectEntryTitleHintPayment,
      ProjectEntryType.expense => l10n.projectEntryTitleHintExpense,
      ProjectEntryType.memberPayout => l10n.projectEntryTitleHintPayout,
      _ => l10n.projectEntryTitleHintPayment,
    };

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
                titleLabel,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (widget.initialType != ProjectEntryType.memberPayout) ...<Widget>[
                const SizedBox(height: 14),
                SegmentedButton<ProjectEntryType>(
                  segments: <ButtonSegment<ProjectEntryType>>[
                    ButtonSegment<ProjectEntryType>(
                      value: ProjectEntryType.income,
                      label: Text(l10n.projectFilterIncome),
                      icon: const Icon(Icons.arrow_downward_rounded, size: 16),
                    ),
                    ButtonSegment<ProjectEntryType>(
                      value: ProjectEntryType.expense,
                      label: Text(l10n.projectFilterExpense),
                      icon: const Icon(Icons.arrow_upward_rounded, size: 16),
                    ),
                  ],
                  selected: <ProjectEntryType>{_type},
                  onSelectionChanged: (Set<ProjectEntryType> selection) {
                    setState(() => _type = selection.first);
                  },
                ),
              ],
              if (_type == ProjectEntryType.memberPayout && hasMembers) ...<Widget>[
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  initialValue: _memberId,
                  decoration: InputDecoration(
                    labelText: l10n.projectEntryMember,
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                  ),
                  items: <DropdownMenuItem<int>>[
                    for (final memberSummary in widget.members)
                      DropdownMenuItem<int>(
                        value: memberSummary.member.id,
                        child: Text(
                          memberSummary.unpaidRemainingMinor > 0
                              ? '${memberSummary.member.name} (${l10n.projectMemberRemaining}: ${Money.format(memberSummary.unpaidRemainingMinor, currencyCode: currencyCode)})'
                              : memberSummary.member.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (int? value) => setState(() => _memberId = value),
                  validator: (int? value) =>
                      value == null ? l10n.errorProjectMemberNotFound : null,
                ),
                if (selectedMember != null &&
                    selectedMember.unpaidRemainingMinor > 0) ...<Widget>[
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: ActionChip(
                      avatar: Icon(
                        Icons.flash_on_rounded,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                      backgroundColor: theme.colorScheme.primaryContainer,
                      side: BorderSide(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.35,
                        ),
                      ),
                      label: Text(
                        l10n.projectEntryUseRemaining(
                          Money.format(
                            selectedMember.unpaidRemainingMinor,
                            currencyCode: currencyCode,
                          ),
                        ),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: () {
                        _amountController.text = Money.formatEditable(
                          selectedMember.unpaidRemainingMinor,
                        );
                      },
                    ),
                  ),
                ],
              ],
              if (_type == ProjectEntryType.income &&
                  widget.clientRemainingMinor > 0) ...<Widget>[
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ActionChip(
                    avatar: Icon(
                      Icons.flash_on_rounded,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    backgroundColor: theme.colorScheme.primaryContainer,
                    side: BorderSide(
                      color: theme.colorScheme.primary.withValues(alpha: 0.35),
                    ),
                    label: Text(
                      l10n.projectEntryUseRemaining(
                        Money.format(
                          widget.clientRemainingMinor,
                          currencyCode: currencyCode,
                        ),
                      ),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () {
                      final formatted = Money.formatEditable(
                        widget.clientRemainingMinor,
                      );
                      _amountController.value = TextEditingValue(
                        text: formatted,
                        selection: TextSelection.collapsed(
                          offset: formatted.length,
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 14),
              TextFormField(
                controller: _amountController,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: const <TextInputFormatter>[
                  AmountInputFormatter(),
                ],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.projectEntryAmount,
                  suffixText: currencyCode,
                  prefixIcon: const Icon(Icons.payments_outlined),
                ),
                validator: (String? value) {
                  final parsed = Money.tryParseMajorToMinor(value ?? '');
                  if (parsed == null || parsed <= 0) {
                    return l10n.errorProjectEntryAmountInvalid;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                maxLength: 200,
                inputFormatters: const <TextInputFormatter>[
                  DigitNormalizingFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: l10n.projectEntryTitle,
                  hintText: titleHint,
                  counterText: '',
                  prefixIcon: const Icon(Icons.title_rounded),
                ),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: l10n.transactionDate,
                    prefixIcon: const Icon(Icons.calendar_today_outlined),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(AppDates.format(dateFmt, _date)),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                textInputAction: TextInputAction.done,
                inputFormatters: const <TextInputFormatter>[
                  DigitNormalizingFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: l10n.projectNotesLabel,
                  prefixIcon: const Icon(Icons.notes_outlined),
                ),
              ),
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
                          : Text(l10n.commonSave),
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
