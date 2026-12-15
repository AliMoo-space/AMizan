import '../entities/project.dart';
import '../entities/project_entry.dart';
import '../entities/project_member.dart';
import '../entities/project_summary.dart';

/// Contract for managing open project cycles, team members, project entries,
/// personal transfers, and closing settlements.
abstract class ProjectsRepository {
  Future<ProjectsOverview> getProjectsOverview();

  Future<ProjectDetails> getProjectDetails(int projectId);

  Future<Project> createProject({
    required String name,
    String? clientName,
    int? targetAmountMinor,
    required DateTime startDate,
    String? notes,
  });

  Future<Project> updateProject({
    required int id,
    required String name,
    String? clientName,
    int? targetAmountMinor,
    required DateTime startDate,
    String? notes,
  });

  Future<void> deleteProject(int projectId);

  Future<ProjectMember> addMember({
    required int projectId,
    required String name,
    String? role,
    int? agreedAmountMinor,
  });

  Future<ProjectMember> updateMember({
    required int id,
    required String name,
    String? role,
    int? agreedAmountMinor,
  });

  Future<void> deleteMember(int memberId);

  Future<ProjectEntry> addEntry({
    required int projectId,
    required ProjectEntryType type,
    required int amountMinor,
    required String title,
    int? memberId,
    required DateTime date,
    String? notes,
  });

  Future<void> deleteEntry(int entryId);

  /// Transfers [amountMinor] from an active project's cash box into the user's
  /// active monthly period or directly into accumulated savings.
  Future<ProjectEntry> transferFunds({
    required int projectId,
    required ProjectTransferDestination destination,
    required int amountMinor,
    required String title,
    required String categoryName,
    required DateTime date,
    String? notes,
  });

  /// Closes an active project and optionally settles its remaining balance
  /// into the monthly period, accumulated savings, or split between both.
  Future<Project> closeProject({
    required int projectId,
    required DateTime endDate,
    int transferToMonthlyMinor = 0,
    int transferToSavingsMinor = 0,
    required String transferTitle,
    required String categoryName,
    String? notes,
  });
}
