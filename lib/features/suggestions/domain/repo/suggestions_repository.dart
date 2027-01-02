import '../entities/suggestions_snapshot.dart';

/// Repository contract providing local financial snapshots for generating
/// smart offline recommendations.
abstract class SuggestionsRepository {
  Future<SuggestionsSnapshot> getSnapshot();
}
