import '../../entities/periods_overview.dart';
import '../../repositories/period_repository.dart';

/// Loads the dashboard view of periods: active period + its summary,
/// available balance, accumulated savings across periods, total funds,
/// and every period's summary.
class GetPeriodsOverview {
  const GetPeriodsOverview(this._repository);

  final PeriodRepository _repository;

  Future<PeriodsOverview> call() async {
    final active = await _repository.getActivePeriod();
    final summaries = await _repository.getAllSummaries();
    final activeSummary = active == null
        ? null
        : summaries
              .where((summary) => summary.period.id == active.id)
              .firstOrNull;
    final previousPeriodsSavings = summaries
        .where((summary) => !summary.period.isActive)
        .fold<int>(0, (sum, summary) => sum + summary.effectiveSavingsMinor);
    final projectSavings = await _repository.getProjectSavingsTransfersMinor();
    return PeriodsOverview(
      activePeriod: active,
      activeSummary: activeSummary,
      previousPeriodsSavingsMinor: previousPeriodsSavings,
      projectSavingsMinor: projectSavings,
      allSummaries: summaries,
    );
  }
}
