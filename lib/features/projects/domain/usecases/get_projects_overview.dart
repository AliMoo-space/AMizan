import '../entities/project_summary.dart';
import '../repo/projects_repository.dart';

class GetProjectsOverview {
  const GetProjectsOverview(this._repository);

  final ProjectsRepository _repository;

  Future<ProjectsOverview> call() => _repository.getProjectsOverview();
}
