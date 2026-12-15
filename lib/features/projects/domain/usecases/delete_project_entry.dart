import '../repo/projects_repository.dart';

class DeleteProjectEntry {
  const DeleteProjectEntry(this._repository);

  final ProjectsRepository _repository;

  Future<void> call(int entryId) => _repository.deleteEntry(entryId);
}
