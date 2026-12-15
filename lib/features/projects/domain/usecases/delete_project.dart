import '../repo/projects_repository.dart';

class DeleteProject {
  const DeleteProject(this._repository);

  final ProjectsRepository _repository;

  Future<void> call(int projectId) => _repository.deleteProject(projectId);
}
