import '../../../../core/errors/failures.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/money.dart';
import '../../../../data/database/app_database.dart' as db;
import '../../domain/entities/project.dart';
import '../../domain/entities/project_entry.dart';
import '../../domain/entities/project_member.dart';
import '../../domain/entities/project_summary.dart';
import '../../domain/repo/projects_repository.dart';
import '../datasource/projects_local_datasource.dart';

/// Implementation of [ProjectsRepository] using [ProjectsLocalDataSource].
class ProjectsRepositoryImpl implements ProjectsRepository {
  ProjectsRepositoryImpl(this._dataSource);

  final ProjectsLocalDataSource _dataSource;

  @override
  Future<ProjectsOverview> getProjectsOverview() async {
    final projects = await _dataSource.getAllProjects();
    final members = await _dataSource.getAllMembers();
    final entries = await _dataSource.getAllEntries();

    final membersByProject = <int, List<db.ProjectMember>>{};
    for (final member in members) {
      membersByProject
          .putIfAbsent(member.projectId, () => <db.ProjectMember>[])
          .add(member);
    }
    final entriesByProject = <int, List<db.ProjectEntry>>{};
    for (final entry in entries) {
      entriesByProject
          .putIfAbsent(entry.projectId, () => <db.ProjectEntry>[])
          .add(entry);
    }

    final active = <ProjectSummary>[];
    final closed = <ProjectSummary>[];
    for (final row in projects) {
      final project = _toProject(row);
      final summary = _buildSummary(
        project: project,
        members: (membersByProject[project.id] ?? const <db.ProjectMember>[])
            .map(_toMember)
            .toList(),
        entries: (entriesByProject[project.id] ?? const <db.ProjectEntry>[])
            .map(_toEntry)
            .toList(),
      );
      if (project.isActive) {
        active.add(summary);
      } else {
        closed.add(summary);
      }
    }
    return ProjectsOverview(activeProjects: active, closedProjects: closed);
  }

  @override
  Future<ProjectDetails> getProjectDetails(int projectId) async {
    final bundle = await _dataSource.loadProjectBundle(projectId);
    final project = _toProject(bundle.project);
    final members = bundle.members.map(_toMember).toList();
    final entries = bundle.entries.map(_toEntry).toList();
    final memberSummaries = _buildMemberSummaries(members, entries);
    final summary = _buildSummary(
      project: project,
      members: members,
      entries: entries,
      memberSummaries: memberSummaries,
    );
    return ProjectDetails(
      summary: summary,
      members: memberSummaries,
      entries: entries,
    );
  }

  @override
  Future<Project> createProject({
    required String name,
    String? clientName,
    int? targetAmountMinor,
    required DateTime startDate,
    String? notes,
  }) async {
    final trimmedName = _validateProjectName(name);
    _validateOptionalPositiveAmount(
      targetAmountMinor,
      invalidCode: 'project_target_invalid',
    );
    final row = await _dataSource.insertProject(
      name: trimmedName,
      clientName: _nullableTrim(clientName),
      targetAmountMinor: targetAmountMinor,
      startDate: AppDates.startOfDay(startDate),
      notes: _nullableTrim(notes),
    );
    return _toProject(row);
  }

  @override
  Future<Project> updateProject({
    required int id,
    required String name,
    String? clientName,
    int? targetAmountMinor,
    required DateTime startDate,
    String? notes,
  }) async {
    final trimmedName = _validateProjectName(name);
    _validateOptionalPositiveAmount(
      targetAmountMinor,
      invalidCode: 'project_target_invalid',
    );
    final row = await _dataSource.updateProject(
      id: id,
      name: trimmedName,
      clientName: _nullableTrim(clientName),
      targetAmountMinor: targetAmountMinor,
      startDate: AppDates.startOfDay(startDate),
      notes: _nullableTrim(notes),
    );
    return _toProject(row);
  }

  @override
  Future<void> deleteProject(int projectId) =>
      _dataSource.deleteProject(projectId);

  @override
  Future<ProjectMember> addMember({
    required int projectId,
    required String name,
    String? role,
    int? agreedAmountMinor,
  }) async {
    final trimmedName = _validateMemberName(name);
    _validateOptionalPositiveAmount(
      agreedAmountMinor,
      invalidCode: 'project_member_agreed_invalid',
    );
    final row = await _dataSource.insertMember(
      projectId: projectId,
      name: trimmedName,
      role: _nullableTrim(role),
      agreedAmountMinor: agreedAmountMinor,
    );
    return _toMember(row);
  }

  @override
  Future<ProjectMember> updateMember({
    required int id,
    required String name,
    String? role,
    int? agreedAmountMinor,
  }) async {
    final trimmedName = _validateMemberName(name);
    _validateOptionalPositiveAmount(
      agreedAmountMinor,
      invalidCode: 'project_member_agreed_invalid',
    );
    final row = await _dataSource.updateMember(
      id: id,
      name: trimmedName,
      role: _nullableTrim(role),
      agreedAmountMinor: agreedAmountMinor,
    );
    return _toMember(row);
  }

  @override
  Future<void> deleteMember(int memberId) =>
      _dataSource.deleteMember(memberId);

  @override
  Future<ProjectEntry> addEntry({
    required int projectId,
    required ProjectEntryType type,
    required int amountMinor,
    required String title,
    int? memberId,
    required DateTime date,
    String? notes,
  }) async {
    if (type.isTransferOut) {
      throw const ValidationFailure('project_entry_type_invalid');
    }
    _validateRequiredPositiveAmount(
      amountMinor,
      invalidCode: 'project_entry_amount_invalid',
    );
    final trimmedTitle = _validateEntryTitle(title);
    if (type == ProjectEntryType.memberPayout && memberId == null) {
      throw const ValidationFailure('project_member_not_found');
    }
    final row = await _dataSource.insertEntry(
      projectId: projectId,
      type: type.storageValue,
      amountMinor: amountMinor,
      title: trimmedTitle,
      memberId: type == ProjectEntryType.memberPayout ? memberId : null,
      date: AppDates.startOfDay(date),
      notes: _nullableTrim(notes),
    );
    return _toEntry(row);
  }

  @override
  Future<void> deleteEntry(int entryId) => _dataSource.deleteEntry(entryId);

  @override
  Future<ProjectEntry> transferFunds({
    required int projectId,
    required ProjectTransferDestination destination,
    required int amountMinor,
    required String title,
    required String categoryName,
    required DateTime date,
    String? notes,
  }) async {
    _validateRequiredPositiveAmount(
      amountMinor,
      invalidCode: 'project_transfer_amount_invalid',
    );
    final trimmedTitle = _validateEntryTitle(title);
    final row = switch (destination) {
      ProjectTransferDestination.monthlyPeriod =>
        await _dataSource.transferToMonthly(
          projectId: projectId,
          amountMinor: amountMinor,
          title: trimmedTitle,
          categoryName: categoryName,
          date: AppDates.startOfDay(date),
          notes: _nullableTrim(notes),
        ),
      ProjectTransferDestination.accumulatedSavings =>
        await _dataSource.transferToSavings(
          projectId: projectId,
          amountMinor: amountMinor,
          title: trimmedTitle,
          date: AppDates.startOfDay(date),
          notes: _nullableTrim(notes),
        ),
    };
    return _toEntry(row);
  }

  @override
  Future<Project> closeProject({
    required int projectId,
    required DateTime endDate,
    int transferToMonthlyMinor = 0,
    int transferToSavingsMinor = 0,
    required String transferTitle,
    required String categoryName,
    String? notes,
  }) async {
    if (transferToMonthlyMinor < 0 || transferToSavingsMinor < 0) {
      throw const ValidationFailure('project_transfer_amount_invalid');
    }
    if (transferToMonthlyMinor > Money.maxAmountMinor ||
        transferToSavingsMinor > Money.maxAmountMinor) {
      throw const ValidationFailure('amount_too_large');
    }
    final trimmedTitle = transferTitle.trim().isEmpty
        ? 'Project settlement'
        : transferTitle.trim();
    final row = await _dataSource.closeProject(
      projectId: projectId,
      endDate: AppDates.startOfDay(endDate),
      transferToMonthlyMinor: transferToMonthlyMinor,
      transferToSavingsMinor: transferToSavingsMinor,
      transferTitle: trimmedTitle,
      categoryName: categoryName,
      notes: _nullableTrim(notes),
    );
    return _toProject(row);
  }

  static String _validateProjectName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationFailure('project_name_required');
    }
    if (trimmed.length > 120) {
      throw const ValidationFailure('project_name_too_long');
    }
    return trimmed;
  }

  static String _validateMemberName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationFailure('project_member_name_required');
    }
    if (trimmed.length > 120) {
      throw const ValidationFailure('project_member_name_too_long');
    }
    return trimmed;
  }

  static String _validateEntryTitle(String title) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw const ValidationFailure('project_entry_title_required');
    }
    if (trimmed.length > 200) {
      return trimmed.substring(0, 200);
    }
    return trimmed;
  }

  static void _validateOptionalPositiveAmount(
    int? amountMinor, {
    required String invalidCode,
  }) {
    if (amountMinor == null) return;
    _validateRequiredPositiveAmount(amountMinor, invalidCode: invalidCode);
  }

  static void _validateRequiredPositiveAmount(
    int amountMinor, {
    required String invalidCode,
  }) {
    if (amountMinor <= 0) {
      throw ValidationFailure(invalidCode);
    }
    if (amountMinor > Money.maxAmountMinor) {
      throw const ValidationFailure('amount_too_large');
    }
  }

  static String? _nullableTrim(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static List<ProjectMemberSummary> _buildMemberSummaries(
    List<ProjectMember> members,
    List<ProjectEntry> entries,
  ) {
    final paidByMember = <int, int>{};
    final countByMember = <int, int>{};
    for (final entry in entries) {
      if (entry.type == ProjectEntryType.memberPayout &&
          entry.memberId != null) {
        final memberId = entry.memberId!;
        paidByMember[memberId] = (paidByMember[memberId] ?? 0) + entry.amountMinor;
        countByMember[memberId] = (countByMember[memberId] ?? 0) + 1;
      }
    }
    return members
        .map(
          (ProjectMember member) => ProjectMemberSummary(
            member: member,
            paidMinor: paidByMember[member.id] ?? 0,
            payoutCount: countByMember[member.id] ?? 0,
          ),
        )
        .toList();
  }

  static ProjectSummary _buildSummary({
    required Project project,
    required List<ProjectMember> members,
    required List<ProjectEntry> entries,
    List<ProjectMemberSummary>? memberSummaries,
  }) {
    var totalIncome = 0;
    var totalExpense = 0;
    var totalMemberPayouts = 0;
    var transferredToMonthly = 0;
    var transferredToSavings = 0;

    for (final entry in entries) {
      switch (entry.type) {
        case ProjectEntryType.income:
          totalIncome += entry.amountMinor;
        case ProjectEntryType.expense:
          totalExpense += entry.amountMinor;
        case ProjectEntryType.memberPayout:
          totalMemberPayouts += entry.amountMinor;
        case ProjectEntryType.transferToMonthly:
          transferredToMonthly += entry.amountMinor;
        case ProjectEntryType.transferToSavings:
          transferredToSavings += entry.amountMinor;
      }
    }

    final resolvedMembers =
        memberSummaries ?? _buildMemberSummaries(members, entries);
    var totalAgreed = 0;
    var totalRemaining = 0;
    for (final summary in resolvedMembers) {
      if (summary.member.agreedAmountMinor != null) {
        totalAgreed += summary.member.agreedAmountMinor!;
      }
      totalRemaining += summary.unpaidRemainingMinor;
    }

    return ProjectSummary(
      project: project,
      totalIncomeMinor: totalIncome,
      totalExpenseMinor: totalExpense,
      totalMemberPayoutsMinor: totalMemberPayouts,
      transferredToMonthlyMinor: transferredToMonthly,
      transferredToSavingsMinor: transferredToSavings,
      entryCount: entries.length,
      memberCount: members.length,
      totalMembersAgreedMinor: totalAgreed,
      totalMembersRemainingMinor: totalRemaining,
    );
  }

  static Project _toProject(db.Project row) => Project(
    id: row.id,
    name: row.name,
    clientName: row.clientName,
    targetAmountMinor: row.targetAmountMinor,
    startDate: row.startDate,
    endDate: row.endDate,
    status: row.status == 'closed' ? ProjectStatus.closed : ProjectStatus.active,
    notes: row.notes,
    createdAt: row.createdAt,
    closedAt: row.closedAt,
  );

  static ProjectMember _toMember(db.ProjectMember row) => ProjectMember(
    id: row.id,
    projectId: row.projectId,
    name: row.name,
    role: row.role,
    agreedAmountMinor: row.agreedAmountMinor,
    createdAt: row.createdAt,
  );

  static ProjectEntry _toEntry(db.ProjectEntry row) => ProjectEntry(
    id: row.id,
    projectId: row.projectId,
    type: ProjectEntryType.fromStorage(row.type),
    amountMinor: row.amountMinor,
    title: row.title,
    memberId: row.memberId,
    linkedTransactionId: row.linkedTransactionId,
    date: row.date,
    notes: row.notes,
    createdAt: row.createdAt,
  );
}
