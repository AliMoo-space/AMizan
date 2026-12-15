import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';

import '../../../../../core/utils/app_dates.dart';
import '../../../../../core/utils/digits.dart';
import '../../../../../core/utils/money.dart';
import '../../../../common/widgets/app_snack_bar.dart';
import '../../../../periods/presentation/widgets/period_error_text.dart';
import '../../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../domain/entities/project.dart';
import '../../manager/projects_cubit.dart';

/// Opens a modal bottom sheet to create a new open project or edit an
/// existing active one. Returns the created/updated [Project], or null if
/// cancelled.
Future<Project?> showProjectFormSheet(
  BuildContext context, {
  Project? existing,
}) {
  return showModalBottomSheet<Project?>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) =>
        _ProjectFormSheet(existing: existing),
  );
}

class _ProjectFormSheet extends StatefulWidget {
  const _ProjectFormSheet({this.existing});

  final Project? existing;

  @override
  State<_ProjectFormSheet> createState() => _ProjectFormSheetState();
}

class _ProjectFormSheetState extends State<_ProjectFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _clientController;
  late final TextEditingController _targetController;
  late final TextEditingController _notesController;
  late DateTime _startDate;
  bool _submitting = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _clientController = TextEditingController(text: existing?.clientName ?? '');
    _targetController = TextEditingController(
      text: existing?.targetAmountMinor == null
          ? ''
          : Money.formatEditable(existing!.targetAmountMinor!),
    );
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _startDate = existing?.startDate ?? AppDates.startOfDay(DateTime.now());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _clientController.dispose();
    _targetController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _startDate = AppDates.startOfDay(picked));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    final rawTarget = _targetController.text.trim();
    final int? targetMinor = rawTarget.isEmpty
        ? null
        : Money.tryParseMajorToMinor(rawTarget);
    setState(() => _submitting = true);

    final cubit = context.read<ProjectsCubit>();
    final l10n = AppLocalizations.of(context)!;

    if (_isEditing) {
      final ok = await cubit.updateProject(
        id: widget.existing!.id,
        name: _nameController.text,
        clientName: _clientController.text,
        targetAmountMinor: targetMinor,
        startDate: _startDate,
        notes: _notesController.text,
      );
      if (!mounted) return;
      if (ok) {
        final updated = cubit.state.selectedDetails?.project ?? widget.existing;
        Navigator.of(context).pop(updated);
      } else {
        setState(() => _submitting = false);
        showErrorSnackBar(
          context,
          periodErrorMessage(l10n, cubit.state.errorCode ?? 'error_generic'),
        );
      }
      return;
    }

    final created = await cubit.createProject(
      name: _nameController.text,
      clientName: _clientController.text,
      targetAmountMinor: targetMinor,
      startDate: _startDate,
      notes: _notesController.text,
    );
    if (!mounted) return;
    if (created != null) {
      Navigator.of(context).pop(created);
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
                _isEditing ? l10n.projectsEditTitle : l10n.projectsAddTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                maxLength: 120,
                inputFormatters: const <TextInputFormatter>[
                  DigitNormalizingFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: l10n.projectNameLabel,
                  hintText: l10n.projectNameHint,
                  counterText: '',
                  prefixIcon: const Icon(Icons.work_outline_rounded),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.errorProjectNameRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _clientController,
                textInputAction: TextInputAction.next,
                maxLength: 120,
                inputFormatters: const <TextInputFormatter>[
                  DigitNormalizingFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: l10n.projectClientLabel,
                  hintText: l10n.projectClientHint,
                  counterText: '',
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _targetController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: const <TextInputFormatter>[
                  AmountInputFormatter(),
                ],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.projectTargetLabel,
                  hintText: l10n.projectTargetHint,
                  helperText: l10n.projectTargetHelper,
                  helperMaxLines: 3,
                  prefixIcon: const Icon(Icons.flag_outlined),
                  suffixText: currencyCode,
                ),
                validator: (String? value) {
                  final trimmed = (value ?? '').trim();
                  if (trimmed.isEmpty) return null;
                  final parsed = Money.tryParseMajorToMinor(trimmed);
                  if (parsed == null || parsed <= 0) {
                    return l10n.errorProjectTargetInvalid;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: _pickStartDate,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: l10n.projectStartDate,
                    prefixIcon: const Icon(Icons.calendar_today_outlined),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(AppDates.format(dateFmt, _startDate)),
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
                          : () => Navigator.of(context).pop(),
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
