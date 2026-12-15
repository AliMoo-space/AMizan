import '../entities/project_member.dart';
import '../repo/projects_repository.dart';

class AddProjectMember {
  const AddProjectMember(this._repository);

  final ProjectsRepository _repository;

  Future<ProjectMember> call({
    required int projectId,
    required String name,
    String? role,
    int? agreedAmountMinor,
  }) => _repository.addMember(
    projectId: projectId,
    name: name,
    role: role,
    agreedAmountMinor: agreedAmountMinor,
  );
}
