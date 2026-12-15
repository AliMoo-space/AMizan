import '../entities/project_entry.dart';
import '../repo/projects_repository.dart';

class AddProjectEntry {
  const AddProjectEntry(this._repository);

  final ProjectsRepository _repository;

  Future<ProjectEntry> call({
    required int projectId,
    required ProjectEntryType type,
    required int amountMinor,
    required String title,
    int? memberId,
    required DateTime date,
    String? notes,
  }) => _repository.addEntry(
    projectId: projectId,
    type: type,
    amountMinor: amountMinor,
    title: title,
    memberId: memberId,
    date: date,
    notes: notes,
  );
}
