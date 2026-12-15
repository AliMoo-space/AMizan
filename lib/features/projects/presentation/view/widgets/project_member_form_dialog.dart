import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';

import '../../../../../core/utils/digits.dart';
import '../../../../../core/utils/money.dart';
import '../../../../common/widgets/app_snack_bar.dart';
import '../../../../periods/presentation/widgets/period_error_text.dart';
import '../../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../domain/entities/project_member.dart';
import '../../manager/projects_cubit.dart';

/// Opens a dialog to add or edit a team member on an active project.
Future<bool?> showProjectMemberFormDialog(
  BuildContext context, {
  required int projectId,
  ProjectMember? existing,
}) {
  return showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) =>
        _ProjectMemberFormDialog(projectId: projectId, existing: existing),
  );
}

class _ProjectMemberFormDialog extends StatefulWidget {
  const _ProjectMemberFormDialog({
    required this.projectId,
    this.existing,
  });

  final int projectId;
  final ProjectMember? existing;

  @override
  State<_ProjectMemberFormDialog> createState() =>
      _ProjectMemberFormDialogState();
}

class _ProjectMemberFormDialogState extends State<_ProjectMemberFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _roleController;
  late final TextEditingController _agreedController;
  bool _submitting = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _roleController = TextEditingController(text: existing?.role ?? '');
    _agreedController = TextEditingController(
      text: existing?.agreedAmountMinor == null
          ? ''
          : Money.formatEditable(existing!.agreedAmountMinor!),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    _agreedController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    final rawAgreed = _agreedController.text.trim();
    final int? agreedMinor = rawAgreed.isEmpty
        ? null
        : Money.tryParseMajorToMinor(rawAgreed);
    setState(() => _submitting = true);

    final cubit = context.read<ProjectsCubit>();
    final l10n = AppLocalizations.of(context)!;
    final bool ok;
    if (_isEditing) {
      ok = await cubit.updateMember(
        projectId: widget.projectId,
        memberId: widget.existing!.id,
        name: _nameController.text,
        role: _roleController.text,
        agreedAmountMinor: agreedMinor,
      );
    } else {
      ok = await cubit.addMember(
        projectId: widget.projectId,
        name: _nameController.text,
        role: _roleController.text,
        agreedAmountMinor: agreedMinor,
      );
    }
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
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    return AlertDialog(
      title: Text(_isEditing ? l10n.projectTeamEdit : l10n.projectTeamAdd),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                maxLength: 120,
                inputFormatters: const <TextInputFormatter>[
                  DigitNormalizingFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: l10n.projectMemberName,
                  hintText: l10n.projectMemberNameHint,
                  counterText: '',
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.errorProjectMemberNameRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _roleController,
                textInputAction: TextInputAction.next,
                maxLength: 120,
                inputFormatters: const <TextInputFormatter>[
                  DigitNormalizingFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: l10n.projectMemberRole,
                  hintText: l10n.projectMemberRoleHint,
                  counterText: '',
                  prefixIcon: const Icon(Icons.badge_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _agreedController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: const <TextInputFormatter>[
                  AmountInputFormatter(),
                ],
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: l10n.projectMemberAgreed,
                  helperText: l10n.projectMemberAgreedHelper,
                  helperMaxLines: 3,
                  suffixText: currencyCode,
                  prefixIcon: const Icon(Icons.payments_outlined),
                ),
                validator: (String? value) {
                  final trimmed = (value ?? '').trim();
                  if (trimmed.isEmpty) return null;
                  final parsed = Money.tryParseMajorToMinor(trimmed);
                  if (parsed == null || parsed <= 0) {
                    return l10n.errorProjectMemberAgreedInvalid;
                  }
                  return null;
                },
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
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
