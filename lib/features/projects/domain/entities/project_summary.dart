import 'package:equatable/equatable.dart';

import 'project.dart';
import 'project_entry.dart';
import 'project_member.dart';

/// Aggregated financial summary for a single [Project].
///
/// Formulas:
/// - `netProfitMinor = totalIncomeMinor - totalExpenseMinor - totalMemberPayoutsMinor`
/// - `totalTransferredMinor = transferredToMonthlyMinor + transferredToSavingsMinor`
/// - `availableBalanceMinor = netProfitMinor - totalTransferredMinor`
class ProjectSummary extends Equatable {
  const ProjectSummary({
    required this.project,
    required this.totalIncomeMinor,
    required this.totalExpenseMinor,
    required this.totalMemberPayoutsMinor,
    required this.transferredToMonthlyMinor,
    required this.transferredToSavingsMinor,
    required this.entryCount,
    required this.memberCount,
    required this.totalMembersAgreedMinor,
    required this.totalMembersRemainingMinor,
  });

  final Project project;
  final int totalIncomeMinor;
  final int totalExpenseMinor;
  final int totalMemberPayoutsMinor;
  final int transferredToMonthlyMinor;
  final int transferredToSavingsMinor;
  final int entryCount;
  final int memberCount;
  final int totalMembersAgreedMinor;
  final int totalMembersRemainingMinor;

  int get totalTransferredMinor =>
      transferredToMonthlyMinor + transferredToSavingsMinor;

  /// Total profit earned by the user from this project after expenses and
  /// team payouts, regardless of how much has already been transferred out.
  int get netProfitMinor =>
      totalIncomeMinor - totalExpenseMinor - totalMemberPayoutsMinor;

  /// Cash still sitting inside this project's isolated box.
  int get availableBalanceMinor => netProfitMinor - totalTransferredMinor;

  /// Remaining amount owed by the client when [Project.targetAmountMinor]
  /// is configured; negative if client payments exceeded the target.
  int? get remainingFromClientMinor => project.targetAmountMinor == null
      ? null
      : project.targetAmountMinor! - totalIncomeMinor;

  /// Positive amount still owed by the client (0 if none or no target set).
  int get unpaidClientMinor {
    final remaining = remainingFromClientMinor;
    if (remaining == null || remaining <= 0) return 0;
    return remaining;
  }

  /// Ratio of collected client payments against [Project.targetAmountMinor].
  double? get collectionRatio {
    final target = project.targetAmountMinor;
    if (target == null || target <= 0) return null;
    return totalIncomeMinor / target;
  }

  @override
  List<Object?> get props => <Object?>[
    project,
    totalIncomeMinor,
    totalExpenseMinor,
    totalMemberPayoutsMinor,
    transferredToMonthlyMinor,
    transferredToSavingsMinor,
    entryCount,
    memberCount,
    totalMembersAgreedMinor,
    totalMembersRemainingMinor,
  ];
}

/// Complete detail snapshot for one project screen: summary, team members,
/// and entries (newest first).
class ProjectDetails extends Equatable {
  const ProjectDetails({
    required this.summary,
    required this.members,
    required this.entries,
  });

  final ProjectSummary summary;
  final List<ProjectMemberSummary> members;
  final List<ProjectEntry> entries;

  Project get project => summary.project;

  /// Members who still have a positive unpaid agreed balance.
  List<ProjectMemberSummary> get unpaidMembers =>
      members.where((m) => m.unpaidRemainingMinor > 0).toList();

  @override
  List<Object?> get props => <Object?>[summary, members, entries];
}

/// Overview of all active and closed projects.
class ProjectsOverview extends Equatable {
  const ProjectsOverview({
    required this.activeProjects,
    required this.closedProjects,
  });

  final List<ProjectSummary> activeProjects;
  final List<ProjectSummary> closedProjects;

  List<ProjectSummary> get allProjects => <ProjectSummary>[
    ...activeProjects,
    ...closedProjects,
  ];

  bool get isEmpty => activeProjects.isEmpty && closedProjects.isEmpty;

  /// Total cash currently held across all active projects (isolated from Home).
  int get totalActiveAvailableMinor => activeProjects.fold<int>(
    0,
    (int sum, ProjectSummary item) => sum + item.availableBalanceMinor,
  );

  /// Total remaining amount owed by clients across active projects with targets.
  int get totalClientRemainingMinor => activeProjects.fold<int>(
    0,
    (int sum, ProjectSummary item) => sum + item.unpaidClientMinor,
  );

  /// Total unpaid agreed team payouts across active projects.
  int get totalTeamRemainingMinor => activeProjects.fold<int>(
    0,
    (int sum, ProjectSummary item) => sum + item.totalMembersRemainingMinor,
  );

  bool get hasAnyTargetAmount =>
      activeProjects.any((ProjectSummary item) => item.project.targetAmountMinor != null);

  @override
  List<Object?> get props => <Object?>[activeProjects, closedProjects];
}
