import '../entities/project_entry.dart';
import '../repo/projects_repository.dart';

class TransferProjectFunds {
  const TransferProjectFunds(this._repository);

  final ProjectsRepository _repository;

  Future<ProjectEntry> call({
    required int projectId,
    required ProjectTransferDestination destination,
    required int amountMinor,
    required String title,
    required String categoryName,
    required DateTime date,
    String? notes,
  }) => _repository.transferFunds(
    projectId: projectId,
    destination: destination,
    amountMinor: amountMinor,
    title: title,
    categoryName: categoryName,
    date: date,
    notes: notes,
  );
}
