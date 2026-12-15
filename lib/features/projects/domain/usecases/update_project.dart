import '../entities/project.dart';
import '../repo/projects_repository.dart';

class UpdateProject {
  const UpdateProject(this._repository);

  final ProjectsRepository _repository;

  Future<Project> call({
    required int id,
    required String name,
    String? clientName,
    int? targetAmountMinor,
    required DateTime startDate,
    String? notes,
  }) => _repository.updateProject(
    id: id,
    name: name,
    clientName: clientName,
    targetAmountMinor: targetAmountMinor,
    startDate: startDate,
    notes: notes,
  );
}
