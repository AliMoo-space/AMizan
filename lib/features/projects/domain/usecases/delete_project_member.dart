import '../repo/projects_repository.dart';

class DeleteProjectMember {
  const DeleteProjectMember(this._repository);

  final ProjectsRepository _repository;

  Future<void> call(int memberId) => _repository.deleteMember(memberId);
}
