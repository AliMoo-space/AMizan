import '../entities/project_summary.dart';
import '../repo/projects_repository.dart';

class GetProjectDetails {
  const GetProjectDetails(this._repository);

  final ProjectsRepository _repository;

  Future<ProjectDetails> call(int projectId) =>
      _repository.getProjectDetails(projectId);
}
