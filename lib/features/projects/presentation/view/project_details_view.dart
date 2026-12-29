import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:amizan/l10n/app_localizations.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/money.dart';
import '../../../common/widgets/app_snack_bar.dart';
import '../../../periods/presentation/cubit/periods_cubit.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../statistics/presentation/cubit/statistics_cubit.dart';
import '../../../transactions/presentation/cubit/transactions_cubit.dart';
import '../../domain/entities/project_entry.dart';
import '../../domain/entities/project_member.dart';
import '../../domain/entities/project_summary.dart';
import '../manager/projects_cubit.dart';
import '../manager/projects_state.dart';
import 'widgets/close_project_sheet.dart';
import 'widgets/edit_project_target_sheet.dart';
import 'widgets/project_entry_form_sheet.dart';
import 'widgets/project_form_sheet.dart';
import 'widgets/project_member_form_dialog.dart';
import 'widgets/project_switcher_sheet.dart';
import 'widgets/project_transfer_dialog.dart';

enum _LedgerFilter { all, income, expense, team, transfers }

/// Detailed view of a single project cycle: financial summary, optional client
/// collection progress, team members & payouts, transfers to personal funds,
/// closing settlement, and an instant AppBar project switcher.
class ProjectDetailsView extends StatefulWidget {
  const ProjectDetailsView({super.key, required this.projectId});

  final int projectId;

  @override
  State<ProjectDetailsView> createState() => _ProjectDetailsViewState();
}

class _ProjectDetailsViewState extends State<ProjectDetailsView> {
  _LedgerFilter _filter = _LedgerFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProjectsCubit>().selectProject(widget.projectId);
    });
  }

  Future<void> _openSwitcher(BuildContext context, int currentId) async {
    final chosenId = await showProjectSwitcherSheet(
      context,
      currentProjectId: currentId,
    );
    if (chosenId != null && chosenId != currentId && context.mounted) {
      setState(() => _filter = _LedgerFilter.all);
      await context.read<ProjectsCubit>().selectProject(chosenId);
    }
  }

  Future<void> _editProject(BuildContext context, ProjectDetails details) async {
    final l10n = AppLocalizations.of(context)!;
    final updated = await showProjectFormSheet(
      context,
      existing: details.project,
    );
    if (updated != null && context.mounted) {
      showSuccessSnackBar(context, l10n.projectSaved);
    }
  }

  Future<void> _editProjectTarget(
    BuildContext context,
    ProjectDetails details,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await showEditProjectTargetSheet(
      context,
      summary: details.summary,
    );
    if (result == null || !context.mounted) return;
    showSuccessSnackBar(
      context,
      result == ProjectTargetEditResult.cleared
          ? l10n.projectTargetCleared
          : l10n.projectTargetUpdated,
    );
  }

  Future<void> _deleteProject(
    BuildContext context,
    ProjectDetails details,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.projectDeleteTitle),
        content: Text(l10n.projectDeleteBody),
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
    final projectsCubit = context.read<ProjectsCubit>();
    final periodsCubit = context.read<PeriodsCubit>();
    final ok = await projectsCubit.deleteProject(details.project.id);
    if (!context.mounted) return;
    if (ok) {
      await periodsCubit.refresh();
      if (!context.mounted) return;
      showInfoSnackBar(context, l10n.projectDeleted);
      Navigator.of(context).pop();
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

  Future<void> _addMember(BuildContext context, int projectId) async {
    final l10n = AppLocalizations.of(context)!;
    final saved = await showProjectMemberFormDialog(
      context,
      projectId: projectId,
    );
    if (saved == true && context.mounted) {
      showSuccessSnackBar(context, l10n.projectMemberSaved);
    }
  }

  Future<void> _editMember(
    BuildContext context,
    int projectId,
    ProjectMember member,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final saved = await showProjectMemberFormDialog(
      context,
      projectId: projectId,
      existing: member,
    );
    if (saved == true && context.mounted) {
      showSuccessSnackBar(context, l10n.projectMemberSaved);
    }
  }

  Future<void> _deleteMember(
    BuildContext context,
    int projectId,
    ProjectMember member,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.projectMemberDeleteTitle),
        content: Text(l10n.projectMemberDeleteBody),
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
    final cubit = context.read<ProjectsCubit>();
    final ok = await cubit.deleteMember(
      projectId: projectId,
      memberId: member.id,
    );
    if (!context.mounted) return;
    if (ok) {
      showInfoSnackBar(context, l10n.projectMemberDeleted);
    } else {
      showErrorSnackBar(
        context,
        periodErrorMessage(l10n, cubit.state.errorCode ?? 'error_generic'),
      );
    }
  }

  Future<void> _addEntry(
    BuildContext context,
    ProjectDetails details,
    ProjectEntryType type, {
    int? memberId,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final saved = await showProjectEntryFormSheet(
      context,
      projectId: details.project.id,
      initialType: type,
      members: details.members,
      initialMemberId: memberId,
      clientRemainingMinor: details.summary.unpaidClientMinor,
    );
    if (saved == true && context.mounted) {
      showSuccessSnackBar(context, l10n.projectEntrySaved);
    }
  }

  Future<void> _deleteEntry(
    BuildContext context,
    ProjectDetails details,
    ProjectEntry entry,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final hasLinkedTx = entry.linkedTransactionId != null;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.projectEntryDeleteTitle),
        content: Text(
          hasLinkedTx
              ? l10n.projectEntryDeleteLinkedBody
              : l10n.projectEntryDeleteBody,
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
    );
    if (confirmed != true || !context.mounted) return;
    final projectsCubit = context.read<ProjectsCubit>();
    final periodsCubit = context.read<PeriodsCubit>();
    final transactionsCubit = context.read<TransactionsCubit>();
    final statisticsCubit = context.read<StatisticsCubit>();

    final ok = await projectsCubit.deleteEntry(
      projectId: details.project.id,
      entryId: entry.id,
    );
    if (!context.mounted) return;
    if (ok && entry.type.isTransferOut) {
      await Future.wait<void>(<Future<void>>[
        periodsCubit.refresh(),
        transactionsCubit.refresh(),
        statisticsCubit.refresh(),
      ]);
    }
    if (!context.mounted) return;
    if (ok) {
      showInfoSnackBar(context, l10n.projectEntryDeleted);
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

  Future<void> _transferFunds(
    BuildContext context,
    ProjectDetails details,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    if (details.summary.availableBalanceMinor <= 0) {
      showWarningSnackBar(context, l10n.projectTransferNoFunds);
      return;
    }
    final ok = await showProjectTransferDialog(
      context,
      summary: details.summary,
    );
    if (ok == true && context.mounted) {
      showSuccessSnackBar(context, l10n.projectTransferDone);
    }
  }

  Future<void> _closeProject(
    BuildContext context,
    ProjectDetails details,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showCloseProjectSheet(context, details: details);
    if (ok == true && context.mounted) {
      showSuccessSnackBar(context, l10n.projectClosedDone);
    }
  }

  List<ProjectEntry> _filteredEntries(List<ProjectEntry> entries) =>
      switch (_filter) {
        _LedgerFilter.all => entries,
        _LedgerFilter.income =>
          entries
              .where((ProjectEntry e) => e.type == ProjectEntryType.income)
              .toList(),
        _LedgerFilter.expense =>
          entries
              .where((ProjectEntry e) => e.type == ProjectEntryType.expense)
              .toList(),
        _LedgerFilter.team =>
          entries
              .where(
                (ProjectEntry e) => e.type == ProjectEntryType.memberPayout,
              )
              .toList(),
        _LedgerFilter.transfers =>
          entries.where((ProjectEntry e) => e.type.isTransferOut).toList(),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    final locale = Localizations.localeOf(context).toString();
    final dateFmt = DateFormat.yMMMd(locale);

    return BlocBuilder<ProjectsCubit, ProjectsState>(
      builder: (BuildContext context, ProjectsState state) {
        final details = state.selectedDetails;
        if (state.isLoadingDetails && details == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.projectsTitle)),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (details == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.projectsTitle)),
            body: Center(child: Text(l10n.errorProjectNotFound)),
          );
        }

        final project = details.project;
        final summary = details.summary;
        final canSwitch = state.allProjects.length > 1;
        final filtered = _filteredEntries(details.entries);
        final memberNames = <int, String>{
          for (final m in details.members) m.member.id: m.member.name,
        };

        return Scaffold(
          appBar: AppBar(
            title: InkWell(
              onTap: () => _openSwitcher(context, project.id),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        project.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      canSwitch
                          ? Icons.keyboard_arrow_down_rounded
                          : Icons.add_circle_outline_rounded,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            actions: <Widget>[
              if (project.isActive)
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: l10n.commonEdit,
                  onPressed: () => _editProject(context, details),
                ),
              PopupMenuButton<String>(
                onSelected: (String value) {
                  if (value == 'switch') {
                    _openSwitcher(context, project.id);
                  } else if (value == 'close') {
                    _closeProject(context, details);
                  } else if (value == 'delete') {
                    _deleteProject(context, details);
                  }
                },
                itemBuilder: (BuildContext menuContext) =>
                    <PopupMenuEntry<String>>[
                      PopupMenuItem<String>(
                        value: 'switch',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.swap_horiz_rounded),
                          title: Text(l10n.projectsSwitchProject),
                        ),
                      ),
                      if (project.isActive)
                        PopupMenuItem<String>(
                          value: 'close',
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.check_circle_outline),
                            title: Text(l10n.projectCloseAction),
                          ),
                        ),
                      PopupMenuItem<String>(
                        value: 'delete',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.delete_outline_rounded,
                            color: theme.colorScheme.error,
                          ),
                          title: Text(
                            l10n.commonDelete,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ),
                      ),
                    ],
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () => context.read<ProjectsCubit>().refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
              children: <Widget>[
                if (!project.isActive) ...<Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 18,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.projectClosedReadOnlyNote,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                _HeroBalanceCard(
                  summary: summary,
                  currencyCode: currencyCode,
                  dateFmt: dateFmt,
                ),
                const SizedBox(height: 14),
                _BreakdownGrid(summary: summary, currencyCode: currencyCode),
                if (project.targetAmountMinor != null) ...<Widget>[
                  const SizedBox(height: 14),
                  _ClientTargetCard(
                    summary: summary,
                    currencyCode: currencyCode,
                    onEdit: project.isActive
                        ? () => _editProjectTarget(context, details)
                        : null,
                  ),
                ] else if (project.isActive) ...<Widget>[
                  const SizedBox(height: 14),
                  _SetTargetPromptCard(
                    onTap: () => _editProjectTarget(context, details),
                  ),
                ],
                if (project.isActive) ...<Widget>[
                  const SizedBox(height: 16),
                  _QuickActionsRow(
                    hasTransferableFunds: summary.availableBalanceMinor > 0,
                    onAddPayment: () => _addEntry(
                      context,
                      details,
                      ProjectEntryType.income,
                    ),
                    onAddExpense: () => _addEntry(
                      context,
                      details,
                      ProjectEntryType.expense,
                    ),
                    onTransfer: () => _transferFunds(context, details),
                    onClose: () => _closeProject(context, details),
                  ),
                ],
                const SizedBox(height: 22),
                _TeamSection(
                  details: details,
                  currencyCode: currencyCode,
                  onAddMember: () => _addMember(context, project.id),
                  onPayMember: (ProjectMember member) => _addEntry(
                    context,
                    details,
                    ProjectEntryType.memberPayout,
                    memberId: member.id,
                  ),
                  onEditMember: (ProjectMember member) =>
                      _editMember(context, project.id, member),
                  onDeleteMember: (ProjectMember member) =>
                      _deleteMember(context, project.id, member),
                ),
                const SizedBox(height: 22),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.projectLedgerSection,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${filtered.length}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <Widget>[
                      for (final option in _LedgerFilter.values)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: ChoiceChip(
                            label: Text(_filterLabel(l10n, option)),
                            selected: _filter == option,
                            onSelected: (_) => setState(() => _filter = option),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (filtered.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: AppTheme.cardDecoration(context, radius: 18),
                    child: Text(
                      l10n.projectLedgerEmpty,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  Container(
                    decoration: AppTheme.cardDecoration(context, radius: 18),
                    clipBehavior: Clip.antiAlias,
                    child: Material(
                      type: MaterialType.transparency,
                      child: Column(
                        children: <Widget>[
                          for (var i = 0; i < filtered.length; i++) ...<Widget>[
                            _EntryTile(
                              entry: filtered[i],
                              memberName: filtered[i].memberId == null
                                  ? null
                                  : memberNames[filtered[i].memberId!],
                              currencyCode: currencyCode,
                              dateFmt: dateFmt,
                              canDelete: project.isActive,
                              onDelete: () =>
                                  _deleteEntry(context, details, filtered[i]),
                            ),
                            if (i < filtered.length - 1)
                              const Divider(
                                height: 1,
                                indent: 60,
                                endIndent: 16,
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _filterLabel(AppLocalizations l10n, _LedgerFilter filter) =>
      switch (filter) {
        _LedgerFilter.all => l10n.projectFilterAll,
        _LedgerFilter.income => l10n.projectFilterIncome,
        _LedgerFilter.expense => l10n.projectFilterExpense,
        _LedgerFilter.team => l10n.projectFilterTeam,
        _LedgerFilter.transfers => l10n.projectFilterTransfers,
      };
}

class _HeroBalanceCard extends StatelessWidget {
  const _HeroBalanceCard({
    required this.summary,
    required this.currencyCode,
    required this.dateFmt,
  });

  final ProjectSummary summary;
  final String currencyCode;
  final DateFormat dateFmt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final mutedOnHero = Colors.white.withValues(alpha: 0.84);
    final project = summary.project;
    final daysRunning =
        (AppDates.daysBetween(
          project.startDate,
          project.endDate ?? DateTime.now(),
        )).clamp(0, 99999) +
        1;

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
                  l10n.projectAvailableBox,
                  style: TextStyle(
                    color: mutedOnHero,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    project.isActive
                        ? l10n.projectDaysRunning(daysRunning)
                        : l10n.projectStatusClosed,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              Money.format(
                summary.availableBalanceMinor,
                currencyCode: currencyCode,
              ),
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w700,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.projectNetProfit,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: mutedOnHero,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          Money.format(
                            summary.netProfitMinor,
                            currencyCode: currencyCode,
                          ),
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        l10n.projectStartedOn(
                          AppDates.format(dateFmt, project.startDate),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: mutedOnHero,
                          fontSize: 11,
                        ),
                      ),
                      if (project.clientName != null) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          project.clientName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (project.notes != null && project.notes!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              project.notes!,
              style: TextStyle(color: mutedOnHero, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _BreakdownGrid extends StatelessWidget {
  const _BreakdownGrid({required this.summary, required this.currencyCode});

  final ProjectSummary summary;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: _StatTile(
                label: l10n.projectIncome,
                value: Money.format(
                  summary.totalIncomeMinor,
                  currencyCode: currencyCode,
                ),
                icon: Icons.arrow_downward_rounded,
                color: AppTheme.incomeOf(context),
                softColor: AppTheme.incomeSoftOf(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(
                label: l10n.projectExpenses,
                value: Money.format(
                  summary.totalExpenseMinor,
                  currencyCode: currencyCode,
                ),
                icon: Icons.arrow_upward_rounded,
                color: theme.colorScheme.error,
                softColor: AppTheme.expenseSoftOf(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _StatTile(
                label: l10n.projectTeamPaid,
                value: Money.format(
                  summary.totalMemberPayoutsMinor,
                  currencyCode: currencyCode,
                ),
                icon: Icons.groups_outlined,
                color: theme.colorScheme.secondary,
                softColor: AppTheme.warningSoftOf(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(
                label: l10n.projectTransferredOut,
                value: Money.format(
                  summary.totalTransferredMinor,
                  currencyCode: currencyCode,
                ),
                icon: Icons.swap_horiz_rounded,
                color: theme.colorScheme.primary,
                softColor: theme.colorScheme.primaryContainer,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.softColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color softColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(context, radius: 18),
      child: Row(
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: softColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClientTargetCard extends StatelessWidget {
  const _ClientTargetCard({
    required this.summary,
    required this.currencyCode,
    this.onEdit,
  });

  final ProjectSummary summary;
  final String currencyCode;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ratio = (summary.collectionRatio ?? 0.0).clamp(0.0, 1.0);
    final percent = ((summary.collectionRatio ?? 0.0) * 100).round();
    final remaining = summary.remainingFromClientMinor ?? 0;
    final isComplete = remaining <= 0;
    final color = isComplete
        ? AppTheme.incomeOf(context)
        : theme.colorScheme.primary;
    final cardDecoration = AppTheme.cardDecoration(context, radius: 18);

    final statusText = remaining > 0
        ? l10n.projectClientRemaining(
            Money.format(remaining, currencyCode: currencyCode),
          )
        : (remaining == 0
              ? l10n.projectClientPaidFull
              : l10n.projectClientOverCollected(
                  Money.format(-remaining, currencyCode: currencyCode),
                ));

    final content = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.flag_outlined, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.projectClientProgress,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
              if (onEdit != null) ...<Widget>[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer.withValues(
                      alpha: 0.7,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.edit_outlined,
                        size: 13,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l10n.commonEdit,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.projectCollectedOf(
              Money.format(summary.totalIncomeMinor, currencyCode: currencyCode),
              Money.format(
                summary.project.targetAmountMinor!,
                currencyCode: currencyCode,
              ),
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            statusText,
            style: theme.textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: cardDecoration.color,
        borderRadius: cardDecoration.borderRadius,
        boxShadow: cardDecoration.boxShadow,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: cardDecoration.borderRadius,
        border: cardDecoration.border,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: onEdit == null
            ? content
            : InkWell(onTap: onEdit, child: content),
      ),
    );
  }
}

class _SetTargetPromptCard extends StatelessWidget {
  const _SetTargetPromptCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final cardDecoration = AppTheme.cardDecoration(context, radius: 18);

    return Container(
      decoration: BoxDecoration(
        color: cardDecoration.color,
        borderRadius: cardDecoration.borderRadius,
        boxShadow: cardDecoration.boxShadow,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: cardDecoration.borderRadius,
        border: cardDecoration.border,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.flag_outlined,
                    size: 19,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.projectTargetSetTitle,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.projectTargetSetPrompt,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.projectTargetSetAction,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({
    required this.hasTransferableFunds,
    required this.onAddPayment,
    required this.onAddExpense,
    required this.onTransfer,
    required this.onClose,
  });

  final bool hasTransferableFunds;
  final VoidCallback onAddPayment;
  final VoidCallback onAddExpense;
  final VoidCallback onTransfer;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: FilledButton.icon(
                onPressed: onAddPayment,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.projectAddPayment),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onAddExpense,
                icon: const Icon(Icons.remove_rounded, size: 18),
                label: Text(l10n.projectAddExpense),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: hasTransferableFunds ? onTransfer : null,
                icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                label: Text(l10n.projectTransferFunds),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onClose,
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                label: Text(l10n.projectCloseAction),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TeamSection extends StatelessWidget {
  const _TeamSection({
    required this.details,
    required this.currencyCode,
    required this.onAddMember,
    required this.onPayMember,
    required this.onEditMember,
    required this.onDeleteMember,
  });

  final ProjectDetails details;
  final String currencyCode;
  final VoidCallback onAddMember;
  final void Function(ProjectMember member) onPayMember;
  final void Function(ProjectMember member) onEditMember;
  final void Function(ProjectMember member) onDeleteMember;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isActive = details.project.isActive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.projectTeamSection,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (isActive)
              TextButton.icon(
                onPressed: onAddMember,
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                label: Text(l10n.projectTeamAdd),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (details.members.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.cardDecoration(context, radius: 18),
            child: Text(
              l10n.projectTeamEmpty,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          Column(
            children: <Widget>[
              for (final memberSummary in details.members)
                _MemberCard(
                  summary: memberSummary,
                  currencyCode: currencyCode,
                  isProjectActive: isActive,
                  onPay: () => onPayMember(memberSummary.member),
                  onEdit: () => onEditMember(memberSummary.member),
                  onDelete: () => onDeleteMember(memberSummary.member),
                ),
            ],
          ),
      ],
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.summary,
    required this.currencyCode,
    required this.isProjectActive,
    required this.onPay,
    required this.onEdit,
    required this.onDelete,
  });

  final ProjectMemberSummary summary;
  final String currencyCode;
  final bool isProjectActive;
  final VoidCallback onPay;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final member = summary.member;
    final agreed = member.agreedAmountMinor;
    final remaining = summary.remainingMinor;
    final initial = member.name.trim().isEmpty
        ? '?'
        : member.name.trim().characters.first.toUpperCase();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: AppTheme.cardDecoration(context, radius: 18),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onLongPress: isProjectActive
                ? () {
                    HapticFeedback.mediumImpact();
                    onDelete();
                  }
                : null,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 19,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  foregroundColor: theme.colorScheme.primary,
                  child: Text(
                    initial,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        member.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (member.role != null)
                        Text(
                          member.role!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                if (isProjectActive) ...<Widget>[
                  FilledButton.tonal(
                    onPressed: onPay,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(l10n.projectMemberPayoutAction),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (String value) {
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (_) => <PopupMenuEntry<String>>[
                      PopupMenuItem<String>(
                        value: 'edit',
                        child: Text(l10n.commonEdit),
                      ),
                      PopupMenuItem<String>(
                        value: 'delete',
                        child: Text(
                          l10n.commonDelete,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '${l10n.projectMemberPaid}: ${Money.format(summary.paidMinor, currencyCode: currencyCode)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
                if (agreed != null)
                  Text(
                    remaining! > 0
                        ? '${l10n.projectMemberRemaining}: ${Money.format(remaining, currencyCode: currencyCode)}'
                        : (remaining == 0
                              ? l10n.projectMemberFullyPaid
                              : l10n.projectMemberOverpaid(
                                  Money.format(
                                    -remaining,
                                    currencyCode: currencyCode,
                                  ),
                                )),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: remaining > 0
                          ? theme.colorScheme.secondary
                          : AppTheme.incomeOf(context),
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
              ],
            ),
            if (summary.progressRatio != null) ...<Widget>[
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: summary.progressRatio!.clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  color: summary.isFullyPaid
                      ? AppTheme.incomeOf(context)
                      : theme.colorScheme.secondary,
                ),
              ),
            ],
          ],
        ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.entry,
    required this.memberName,
    required this.currencyCode,
    required this.dateFmt,
    required this.canDelete,
    required this.onDelete,
  });

  final ProjectEntry entry;
  final String? memberName;
  final String currencyCode;
  final DateFormat dateFmt;
  final bool canDelete;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final (IconData icon, Color color, Color softColor, String sign, String badge) =
        switch (entry.type) {
          ProjectEntryType.income => (
            Icons.arrow_downward_rounded,
            AppTheme.incomeOf(context),
            AppTheme.incomeSoftOf(context),
            '+',
            l10n.projectEntryPayment,
          ),
          ProjectEntryType.expense => (
            Icons.arrow_upward_rounded,
            theme.colorScheme.error,
            AppTheme.expenseSoftOf(context),
            '-',
            l10n.projectEntryExpense,
          ),
          ProjectEntryType.memberPayout => (
            Icons.groups_outlined,
            theme.colorScheme.secondary,
            AppTheme.warningSoftOf(context),
            '-',
            memberName ?? l10n.projectEntryMemberPayout,
          ),
          ProjectEntryType.transferToMonthly => (
            Icons.account_balance_wallet_outlined,
            theme.colorScheme.primary,
            theme.colorScheme.primaryContainer,
            '-',
            l10n.projectEntryTransferMonthly,
          ),
          ProjectEntryType.transferToSavings => (
            Icons.savings_outlined,
            theme.colorScheme.primary,
            theme.colorScheme.primaryContainer,
            '-',
            l10n.projectEntryTransferSavings,
          ),
        };

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      onLongPress: canDelete
          ? () {
              HapticFeedback.mediumImpact();
              onDelete();
            }
          : null,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: softColor,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: color, size: 19),
      ),
      title: Text(
        entry.title,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '$badge • ${AppDates.format(dateFmt, entry.date)}',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '$sign${Money.format(entry.amountMinor, currencyCode: currencyCode)}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
          if (canDelete) ...<Widget>[
            const SizedBox(width: 4),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, size: 19),
              tooltip: l10n.commonDelete,
              visualDensity: VisualDensity.compact,
              onPressed: onDelete,
            ),
          ],
        ],
      ),
    );
  }
}
