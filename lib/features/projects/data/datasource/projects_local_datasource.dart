import 'package:drift/drift.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../data/database/app_database.dart';
import '../../../../data/database/tables.dart';
import '../models/project_data_bundle.dart';

/// Drift-backed local data source for the Projects feature.
///
/// All multi-step mutations (transfers to monthly periods, closing
/// settlements, deleting entries with linked transactions) execute
/// atomically inside a single SQLite transaction.
class ProjectsLocalDataSource {
  ProjectsLocalDataSource(this._db);

  final AppDatabase _db;

  Future<List<Project>> getAllProjects() => (_db.select(_db.projects)
        ..orderBy([
          (Projects p) => OrderingTerm.desc(p.startDate),
          (Projects p) => OrderingTerm.desc(p.id),
        ]))
      .get();

  Future<Project?> getProjectById(int id) => (_db.select(_db.projects)
        ..where((p) => p.id.equals(id)))
      .getSingleOrNull();

  Future<List<ProjectMember>> getAllMembers() =>
      (_db.select(_db.projectMembers)
            ..orderBy([
              (ProjectMembers m) => OrderingTerm.asc(m.createdAt),
              (ProjectMembers m) => OrderingTerm.asc(m.id),
            ]))
          .get();

  Future<List<ProjectMember>> getMembersForProject(int projectId) =>
      (_db.select(_db.projectMembers)
            ..where((m) => m.projectId.equals(projectId))
            ..orderBy([
              (ProjectMembers m) => OrderingTerm.asc(m.createdAt),
              (ProjectMembers m) => OrderingTerm.asc(m.id),
            ]))
          .get();

  Future<ProjectMember?> getMemberById(int id) =>
      (_db.select(_db.projectMembers)..where((m) => m.id.equals(id)))
          .getSingleOrNull();

  Future<List<ProjectEntry>> getAllEntries() =>
      (_db.select(_db.projectEntries)
            ..orderBy([
              (ProjectEntries e) => OrderingTerm.desc(e.date),
              (ProjectEntries e) => OrderingTerm.desc(e.id),
            ]))
          .get();

  Future<List<ProjectEntry>> getEntriesForProject(int projectId) =>
      (_db.select(_db.projectEntries)
            ..where((e) => e.projectId.equals(projectId))
            ..orderBy([
              (ProjectEntries e) => OrderingTerm.desc(e.date),
              (ProjectEntries e) => OrderingTerm.desc(e.id),
            ]))
          .get();

  Future<ProjectEntry?> getEntryById(int id) =>
      (_db.select(_db.projectEntries)..where((e) => e.id.equals(id)))
          .getSingleOrNull();

  Future<ProjectDataBundle> loadProjectBundle(int projectId) async {
    final project = await getProjectById(projectId);
    if (project == null) {
      throw const NotFoundFailure('project_not_found');
    }
    final members = await getMembersForProject(projectId);
    final entries = await getEntriesForProject(projectId);
    return ProjectDataBundle(
      project: project,
      members: members,
      entries: entries,
    );
  }

  Future<Project> insertProject({
    required String name,
    String? clientName,
    int? targetAmountMinor,
    required DateTime startDate,
    String? notes,
  }) async {
    final id = await _db.into(_db.projects).insert(
      ProjectsCompanion.insert(
        name: name,
        clientName: Value<String?>(clientName),
        targetAmountMinor: Value<int?>(targetAmountMinor),
        startDate: startDate,
        notes: Value<String?>(notes),
      ),
    );
    return (await getProjectById(id))!;
  }

  Future<Project> updateProject({
    required int id,
    required String name,
    String? clientName,
    int? targetAmountMinor,
    required DateTime startDate,
    String? notes,
  }) async {
    return _db.transaction(() async {
      final existing = await getProjectById(id);
      if (existing == null) {
        throw const NotFoundFailure('project_not_found');
      }
      if (existing.status != 'active') {
        throw const ValidationFailure('project_closed_immutable');
      }
      await (_db.update(_db.projects)..where((p) => p.id.equals(id))).write(
        ProjectsCompanion(
          name: Value<String>(name),
          clientName: Value<String?>(clientName),
          targetAmountMinor: Value<int?>(targetAmountMinor),
          startDate: Value<DateTime>(startDate),
          notes: Value<String?>(notes),
        ),
      );
      return (await getProjectById(id))!;
    });
  }

  Future<void> deleteProject(int projectId) async {
    await _db.transaction(() async {
      final existing = await getProjectById(projectId);
      if (existing == null) {
        throw const NotFoundFailure('project_not_found');
      }
      await (_db.delete(_db.projects)..where((p) => p.id.equals(projectId)))
          .go();
    });
  }

  Future<ProjectMember> insertMember({
    required int projectId,
    required String name,
    String? role,
    int? agreedAmountMinor,
  }) async {
    return _db.transaction(() async {
      final project = await getProjectById(projectId);
      if (project == null) {
        throw const NotFoundFailure('project_not_found');
      }
      if (project.status != 'active') {
        throw const ValidationFailure('project_closed_immutable');
      }
      final id = await _db.into(_db.projectMembers).insert(
        ProjectMembersCompanion.insert(
          projectId: projectId,
          name: name,
          role: Value<String?>(role),
          agreedAmountMinor: Value<int?>(agreedAmountMinor),
        ),
      );
      return (await getMemberById(id))!;
    });
  }

  Future<ProjectMember> updateMember({
    required int id,
    required String name,
    String? role,
    int? agreedAmountMinor,
  }) async {
    return _db.transaction(() async {
      final member = await getMemberById(id);
      if (member == null) {
        throw const NotFoundFailure('project_member_not_found');
      }
      final project = await getProjectById(member.projectId);
      if (project == null) {
        throw const NotFoundFailure('project_not_found');
      }
      if (project.status != 'active') {
        throw const ValidationFailure('project_closed_immutable');
      }
      await (_db.update(_db.projectMembers)..where((m) => m.id.equals(id)))
          .write(
            ProjectMembersCompanion(
              name: Value<String>(name),
              role: Value<String?>(role),
              agreedAmountMinor: Value<int?>(agreedAmountMinor),
            ),
          );
      return (await getMemberById(id))!;
    });
  }

  Future<void> deleteMember(int memberId) async {
    await _db.transaction(() async {
      final member = await getMemberById(memberId);
      if (member == null) {
        throw const NotFoundFailure('project_member_not_found');
      }
      final project = await getProjectById(member.projectId);
      if (project != null && project.status != 'active') {
        throw const ValidationFailure('project_closed_immutable');
      }
      await (_db.delete(_db.projectMembers)
            ..where((m) => m.id.equals(memberId)))
          .go();
    });
  }

  Future<ProjectEntry> insertEntry({
    required int projectId,
    required String type,
    required int amountMinor,
    required String title,
    int? memberId,
    required DateTime date,
    String? notes,
  }) async {
    return _db.transaction(() async {
      final project = await getProjectById(projectId);
      if (project == null) {
        throw const NotFoundFailure('project_not_found');
      }
      if (project.status != 'active') {
        throw const ValidationFailure('project_closed_immutable');
      }
      if (type == 'member_payout') {
        if (memberId == null) {
          throw const ValidationFailure('project_member_not_found');
        }
        final member = await getMemberById(memberId);
        if (member == null || member.projectId != projectId) {
          throw const NotFoundFailure('project_member_not_found');
        }
      }
      final id = await _db.into(_db.projectEntries).insert(
        ProjectEntriesCompanion.insert(
          projectId: projectId,
          type: type,
          amountMinor: amountMinor,
          title: title,
          memberId: Value<int?>(memberId),
          date: date,
          notes: Value<String?>(notes),
        ),
      );
      return (await getEntryById(id))!;
    });
  }

  Future<void> deleteEntry(int entryId) async {
    await _db.transaction(() async {
      final entry = await getEntryById(entryId);
      if (entry == null) {
        throw const NotFoundFailure('project_entry_not_found');
      }
      final project = await getProjectById(entry.projectId);
      if (project == null) {
        throw const NotFoundFailure('project_not_found');
      }
      if (project.status != 'active') {
        throw const ValidationFailure('project_closed_immutable');
      }
      await (_db.delete(_db.projectEntries)..where((e) => e.id.equals(entryId)))
          .go();
      if (entry.linkedTransactionId != null) {
        await (_db.delete(_db.transactions)
              ..where((t) => t.id.equals(entry.linkedTransactionId!)))
            .go();
      }
    });
  }

  Future<ProjectEntry> transferToMonthly({
    required int projectId,
    required int amountMinor,
    required String title,
    required String categoryName,
    required DateTime date,
    String? notes,
  }) async {
    return _db.transaction(() async {
      final project = await getProjectById(projectId);
      if (project == null) {
        throw const NotFoundFailure('project_not_found');
      }
      if (project.status != 'active') {
        throw const ValidationFailure('project_closed_immutable');
      }
      final available = await _computeAvailableBalanceMinor(projectId);
      if (amountMinor > available) {
        throw const ValidationFailure('project_insufficient_balance');
      }
      return _insertMonthlyTransferInsideTx(
        projectId: projectId,
        amountMinor: amountMinor,
        title: title,
        categoryName: categoryName,
        date: date,
        notes: notes,
      );
    });
  }

  Future<ProjectEntry> transferToSavings({
    required int projectId,
    required int amountMinor,
    required String title,
    required DateTime date,
    String? notes,
  }) async {
    return _db.transaction(() async {
      final project = await getProjectById(projectId);
      if (project == null) {
        throw const NotFoundFailure('project_not_found');
      }
      if (project.status != 'active') {
        throw const ValidationFailure('project_closed_immutable');
      }
      final available = await _computeAvailableBalanceMinor(projectId);
      if (amountMinor > available) {
        throw const ValidationFailure('project_insufficient_balance');
      }
      final id = await _db.into(_db.projectEntries).insert(
        ProjectEntriesCompanion.insert(
          projectId: projectId,
          type: 'transfer_to_savings',
          amountMinor: amountMinor,
          title: title,
          date: date,
          notes: Value<String?>(notes),
        ),
      );
      return (await getEntryById(id))!;
    });
  }

  Future<Project> closeProject({
    required int projectId,
    required DateTime endDate,
    required int transferToMonthlyMinor,
    required int transferToSavingsMinor,
    required String transferTitle,
    required String categoryName,
    String? notes,
  }) async {
    return _db.transaction(() async {
      final project = await getProjectById(projectId);
      if (project == null) {
        throw const NotFoundFailure('project_not_found');
      }
      if (project.status != 'active') {
        throw const ValidationFailure('project_closed_immutable');
      }
      final closeDay = AppDates.startOfDay(endDate);
      final startDay = AppDates.startOfDay(project.startDate);
      if (closeDay.isBefore(startDay)) {
        throw const ValidationFailure('project_end_before_start');
      }
      final totalTransfer = transferToMonthlyMinor + transferToSavingsMinor;
      if (totalTransfer > 0) {
        final available = await _computeAvailableBalanceMinor(projectId);
        if (totalTransfer > available) {
          throw const ValidationFailure('project_insufficient_balance');
        }
      }
      if (transferToMonthlyMinor > 0) {
        await _insertMonthlyTransferInsideTx(
          projectId: projectId,
          amountMinor: transferToMonthlyMinor,
          title: transferTitle,
          categoryName: categoryName,
          date: closeDay,
          notes: notes,
        );
      }
      if (transferToSavingsMinor > 0) {
        await _db.into(_db.projectEntries).insert(
          ProjectEntriesCompanion.insert(
            projectId: projectId,
            type: 'transfer_to_savings',
            amountMinor: transferToSavingsMinor,
            title: transferTitle,
            date: closeDay,
            notes: Value<String?>(notes),
          ),
        );
      }
      await (_db.update(_db.projects)..where((p) => p.id.equals(projectId)))
          .write(
            ProjectsCompanion(
              status: const Value<String>('closed'),
              endDate: Value<DateTime?>(closeDay),
              closedAt: Value<DateTime?>(DateTime.now()),
            ),
          );
      return (await getProjectById(projectId))!;
    });
  }

  Future<ProjectEntry> _insertMonthlyTransferInsideTx({
    required int projectId,
    required int amountMinor,
    required String title,
    required String categoryName,
    required DateTime date,
    String? notes,
  }) async {
    final activePeriod = await (_db.select(_db.financialPeriods)
          ..where((p) => p.status.equals('active')))
        .getSingleOrNull();
    if (activePeriod == null) {
      throw const ValidationFailure('period_no_active');
    }
    final categoryId = await _resolveOrCreateProjectIncomeCategory(
      categoryName,
    );
    final txDate = _clampDateToPeriod(date, activePeriod);
    final txId = await _db.into(_db.transactions).insert(
      TransactionsCompanion.insert(
        type: 'income',
        amountMinor: amountMinor,
        categoryId: categoryId,
        periodId: Value<int?>(activePeriod.id),
        title: title,
        date: txDate,
        notes: Value<String?>(notes),
      ),
    );
    final entryId = await _db.into(_db.projectEntries).insert(
      ProjectEntriesCompanion.insert(
        projectId: projectId,
        type: 'transfer_to_monthly',
        amountMinor: amountMinor,
        title: title,
        linkedTransactionId: Value<int?>(txId),
        date: AppDates.startOfDay(date),
        notes: Value<String?>(notes),
      ),
    );
    return (await getEntryById(entryId))!;
  }

  Future<int> _resolveOrCreateProjectIncomeCategory(String preferredName) async {
    final incomeCategories = await (_db.select(_db.categories)
          ..where((c) => c.type.equals('income')))
        .get();
    final trimmed = preferredName.trim();
    final candidateNames = <String>{
      if (trimmed.isNotEmpty) trimmed.toLowerCase(),
      'projects',
      'المشاريع',
    };
    for (final category in incomeCategories) {
      if (candidateNames.contains(category.name.trim().toLowerCase())) {
        return category.id;
      }
    }
    final nameToInsert = trimmed.isNotEmpty ? trimmed : 'Projects';
    return _db.into(_db.categories).insert(
      CategoriesCompanion.insert(
        name: nameToInsert,
        type: 'income',
        icon: 'work_outline',
        color: 0xFF1A56A8,
      ),
    );
  }

  DateTime _clampDateToPeriod(DateTime date, FinancialPeriod period) {
    final day = AppDates.startOfDay(date);
    final start = AppDates.startOfDay(period.startDate);
    if (day.isBefore(start)) return start;
    final end = period.endDate == null
        ? null
        : AppDates.startOfDay(period.endDate!);
    if (end != null && day.isAfter(end)) return end;
    return day;
  }

  Future<int> _computeAvailableBalanceMinor(int projectId) async {
    final entries = await getEntriesForProject(projectId);
    var available = 0;
    for (final entry in entries) {
      switch (entry.type) {
        case 'income':
          available += entry.amountMinor;
        case 'expense':
        case 'member_payout':
        case 'transfer_to_monthly':
        case 'transfer_to_savings':
          available -= entry.amountMinor;
      }
    }
    return available;
  }
}
