import '../../domain/entities/suggestions_snapshot.dart';
import '../../domain/repo/suggestions_repository.dart';
import '../datasource/suggestions_local_datasource.dart';

/// Offline repository implementation backed by [SuggestionsLocalDataSource].
class SuggestionsRepositoryImpl implements SuggestionsRepository {
  const SuggestionsRepositoryImpl(this._localDataSource);

  final SuggestionsLocalDataSource _localDataSource;

  @override
  Future<SuggestionsSnapshot> getSnapshot() async {
    final model = await _localDataSource.fetchSnapshot();
    return model.toEntity();
  }
}
