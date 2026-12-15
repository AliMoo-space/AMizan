import '../entities/project.dart';
import '../repo/projects_repository.dart';

class CreateProject {
  const CreateProject(this._repository);

  final ProjectsRepository _repository;

  Future<Project> call({
    required String name,
    String? clientName,
    int? targetAmountMinor,
    required DateTime startDate,
    String? notes,
  }) => _repository.createProject(
    name: name,
    clientName: clientName,
    targetAmountMinor: targetAmountMinor,
    startDate: startDate,
    notes: notes,
  );
}
