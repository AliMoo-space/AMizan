import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/money.dart';
import '../../../common/widgets/app_snack_bar.dart';
import '../../../common/widgets/confirm_delete_dialog.dart';
import '../../../common/widgets/empty_state.dart';
import '../../../periods/presentation/cubit/periods_cubit.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../domain/entities/project_summary.dart';
import '../manager/projects_cubit.dart';
import '../manager/projects_state.dart';
import 'project_details_view.dart';
import 'widgets/project_card.dart';
import 'widgets/project_form_sheet.dart';

enum _ProjectsTabFilter { active, closed }

/// Main Projects tab: shows an isolated overview of all open project cycles,
/// a quick switcher strip for jumping between active projects, Active/Closed
/// filtering, and creation of unlimited concurrent projects.
class ProjectsView extends StatefulWidget {
  const ProjectsView({super.key});

  @override
  State<ProjectsView> createState() => _ProjectsViewState();
}

class _ProjectsViewState extends State<ProjectsView> {
  _ProjectsTabFilter _tabFilter = _ProjectsTabFilter.active;

  Future<void> _createProject(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final created = await showProjectFormSheet(context);
    if (created != null && context.mounted) {
      showSuccessSnackBar(context, l10n.projectSaved);
      setState(() => _tabFilter = _ProjectsTabFilter.active);
      await _openProject(context, created.id);
    }
  }

  Future<void> _confirmDeleteProject(
    BuildContext context,
    ProjectSummary summary,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: l10n.projectDeleteTitle,
      body: l10n.projectDeleteBody,
    );
    if (!confirmed || !context.mounted) return;
    final projectsCubit = context.read<ProjectsCubit>();
    final periodsCubit = context.read<PeriodsCubit>();
    final ok = await projectsCubit.deleteProject(summary.project.id);
    if (!context.mounted) return;
    if (ok) {
      await periodsCubit.refresh();
      if (!context.mounted) return;
      showInfoSnackBar(context, l10n.projectDeleted);
    } else {
      showErrorSnackBar(
        context,
        periodErrorMessage(
          l10n,
          projectsCubit.state.errorCode ?? 'error_generic',
        ),
      );
    }
  }

  Future<void> _openProject(BuildContext context, int projectId) async {
    await context.read<ProjectsCubit>().selectProject(projectId);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProjectDetailsView(projectId: projectId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.projectsTitle)),
      body: BlocBuilder<ProjectsCubit, ProjectsState>(
        builder: (BuildContext context, ProjectsState state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.overview.isEmpty) {
            return EmptyState(
              icon: Icons.work_outline_rounded,
              title: l10n.projectsEmptyTitle,
              body: l10n.projectsEmptyBody,
            );
          }

          final active = state.activeProjects;
          final closed = state.closedProjects;
          final visible = _tabFilter == _ProjectsTabFilter.active
              ? active
              : closed;

          return RefreshIndicator(
            onRefresh: () => context.read<ProjectsCubit>().refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: <Widget>[
                _ProjectsOverviewHero(
                  overview: state.overview,
                  currencyCode: currencyCode,
                ),
                if (active.length > 1) ...<Widget>[
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: <Widget>[
                        for (final summary in active)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: ActionChip(
                              avatar: Icon(
                                Icons.work_outline_rounded,
                                size: 16,
                                color:
                                    state.selectedProjectId ==
                                        summary.project.id
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              label: Text(
                                summary.project.name,
                                style:
                                    state.selectedProjectId ==
                                        summary.project.id
                                    ? theme.textTheme.labelMedium?.copyWith(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.w700,
                                      )
                                    : null,
                              ),
                              backgroundColor:
                                  state.selectedProjectId == summary.project.id
                                  ? theme.colorScheme.primaryContainer
                                  : null,
                              side:
                                  state.selectedProjectId == summary.project.id
                                  ? BorderSide(
                                      color: theme.colorScheme.primary
                                          .withValues(alpha: 0.45),
                                    )
                                  : null,
                              onPressed: () =>
                                  _openProject(context, summary.project.id),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SegmentedButton<_ProjectsTabFilter>(
                  segments: <ButtonSegment<_ProjectsTabFilter>>[
                    ButtonSegment<_ProjectsTabFilter>(
                      value: _ProjectsTabFilter.active,
                      label: Text('${l10n.projectsActiveTab} (${active.length})'),
                    ),
                    ButtonSegment<_ProjectsTabFilter>(
                      value: _ProjectsTabFilter.closed,
                      label: Text('${l10n.projectsClosedTab} (${closed.length})'),
                    ),
                  ],
                  selected: <_ProjectsTabFilter>{_tabFilter},
                  onSelectionChanged: (Set<_ProjectsTabFilter> selection) {
                    setState(() => _tabFilter = selection.first);
                  },
                ),
                const SizedBox(height: 16),
                if (visible.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: EmptyState(
                      icon: _tabFilter == _ProjectsTabFilter.active
                          ? Icons.work_outline_rounded
                          : Icons.inventory_2_outlined,
                      title: _tabFilter == _ProjectsTabFilter.active
                          ? l10n.projectsNoActiveTitle
                          : l10n.projectsNoClosedTitle,
                      body: _tabFilter == _ProjectsTabFilter.active
                          ? l10n.projectsNoActiveBody
                          : l10n.projectsNoClosedBody,
                    ),
                  )
                else
                  for (final summary in visible)
                    ProjectCard(
                      summary: summary,
                      currencyCode: currencyCode,
                      isSelected: state.selectedProjectId == summary.project.id,
                      onTap: () => _openProject(context, summary.project.id),
                      onLongPress: () =>
                          _confirmDeleteProject(context, summary),
                    ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'projects_add_fab',
        onPressed: () => _createProject(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(
          l10n.projectsAddTitle,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _ProjectsOverviewHero extends StatelessWidget {
  const _ProjectsOverviewHero({
    required this.overview,
    required this.currencyCode,
  });

  final ProjectsOverview overview;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final mutedOnHero = Colors.white.withValues(alpha: 0.84);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.heroCardDecoration(context, radius: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.projectsActiveBalanceTotal,
                  style: TextStyle(
                    color: mutedOnHero,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  l10n.projectsActiveCount(overview.activeProjects.length),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            Money.format(
              overview.totalActiveAvailableMinor,
              currencyCode: currencyCode,
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.projectsIsolatedNote,
            style: TextStyle(color: mutedOnHero, fontSize: 12),
          ),
          if (overview.hasAnyTargetAmount ||
              overview.totalTeamRemainingMinor > 0) ...<Widget>[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: <Widget>[
                  if (overview.hasAnyTargetAmount)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.projectsClientRemainingTotal,
                            style: TextStyle(
                              color: mutedOnHero,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            Money.format(
                              overview.totalClientRemainingMinor,
                              currencyCode: currencyCode,
                            ),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (overview.totalTeamRemainingMinor > 0)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.projectsTeamRemainingTotal,
                            style: TextStyle(
                              color: mutedOnHero,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            Money.format(
                              overview.totalTeamRemainingMinor,
                              currencyCode: currencyCode,
                            ),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
