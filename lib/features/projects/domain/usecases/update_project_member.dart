import '../entities/project_member.dart';
import '../repo/projects_repository.dart';

class UpdateProjectMember {
  const UpdateProjectMember(this._repository);

  final ProjectsRepository _repository;

  Future<ProjectMember> call({
    required int id,
    required String name,
    String? role,
    int? agreedAmountMinor,
  }) => _repository.updateMember(
    id: id,
    name: name,
    role: role,
    agreedAmountMinor: agreedAmountMinor,
  );
}
