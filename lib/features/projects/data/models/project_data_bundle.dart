import '../../../../data/database/app_database.dart';

/// Raw Drift rows loaded together for a single project.
class ProjectDataBundle {
  const ProjectDataBundle({
    required this.project,
    required this.members,
    required this.entries,
  });

  final Project project;
  final List<ProjectMember> members;
  final List<ProjectEntry> entries;
}
