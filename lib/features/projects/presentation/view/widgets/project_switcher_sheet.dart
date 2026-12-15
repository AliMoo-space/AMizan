import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/money.dart';
import '../../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../domain/entities/project_summary.dart';
import '../../manager/projects_cubit.dart';
import '../../manager/projects_state.dart';
import 'project_form_sheet.dart';

/// Opens a clean bottom sheet to switch immediately between any active or
/// closed project, or create a brand-new project on the spot.
Future<int?> showProjectSwitcherSheet(
  BuildContext context, {
  required int currentProjectId,
}) {
  return showModalBottomSheet<int?>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) =>
        _ProjectSwitcherSheet(currentProjectId: currentProjectId),
  );
}

class _ProjectSwitcherSheet extends StatelessWidget {
  const _ProjectSwitcherSheet({required this.currentProjectId});

  final int currentProjectId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;

    return BlocBuilder<ProjectsCubit, ProjectsState>(
      builder: (BuildContext context, ProjectsState state) {
        final active = state.activeProjects;
        final closed = state.closedProjects;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.projectsSwitcherTitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      final created = await showProjectFormSheet(context);
                      if (created != null && context.mounted) {
                        Navigator.of(context).pop(created.id);
                      }
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(l10n.projectsAddTitle),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.55,
                ),
                child: ListView(
                  shrinkWrap: true,
                  children: <Widget>[
                    if (active.isNotEmpty) ...<Widget>[
                      _SectionLabel(label: l10n.projectsActiveTab),
                      for (final summary in active)
                        _SwitcherTile(
                          summary: summary,
                          currencyCode: currencyCode,
                          selected: summary.project.id == currentProjectId,
                          onTap: () =>
                              Navigator.of(context).pop(summary.project.id),
                        ),
                    ],
                    if (closed.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 8),
                      _SectionLabel(label: l10n.projectsClosedTab),
                      for (final summary in closed)
                        _SwitcherTile(
                          summary: summary,
                          currencyCode: currencyCode,
                          selected: summary.project.id == currentProjectId,
                          onTap: () =>
                              Navigator.of(context).pop(summary.project.id),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SwitcherTile extends StatelessWidget {
  const _SwitcherTile({
    required this.summary,
    required this.currencyCode,
    required this.selected,
    required this.onTap,
  });

  final ProjectSummary summary;
  final String currencyCode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final project = summary.project;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primaryContainer.withValues(alpha: 0.65)
                : theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.45,
                  ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                project.isActive
                    ? Icons.work_outline_rounded
                    : Icons.inventory_2_outlined,
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      project.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (project.clientName != null)
                      Text(
                        project.clientName!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                Money.format(
                  summary.availableBalanceMinor,
                  currencyCode: currencyCode,
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: summary.availableBalanceMinor < 0
                      ? theme.colorScheme.error
                      : theme.colorScheme.onSurface,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
              if (selected) ...<Widget>[
                const SizedBox(width: 6),
                Icon(
                  Icons.check_circle_rounded,
                  color: theme.colorScheme.primary,
                  size: 18,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
