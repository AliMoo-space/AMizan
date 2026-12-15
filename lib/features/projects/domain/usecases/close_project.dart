import '../entities/project.dart';
import '../repo/projects_repository.dart';

class CloseProject {
  const CloseProject(this._repository);

  final ProjectsRepository _repository;

  Future<Project> call({
    required int projectId,
    required DateTime endDate,
    int transferToMonthlyMinor = 0,
    int transferToSavingsMinor = 0,
    required String transferTitle,
    required String categoryName,
    String? notes,
  }) => _repository.closeProject(
    projectId: projectId,
    endDate: endDate,
    transferToMonthlyMinor: transferToMonthlyMinor,
    transferToSavingsMinor: transferToSavingsMinor,
    transferTitle: transferTitle,
    categoryName: categoryName,
    notes: notes,
  );
}
