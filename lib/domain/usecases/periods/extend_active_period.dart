import '../../entities/financial_period.dart';
import '../../repositories/period_repository.dart';

/// Extends the active financial period's scheduled end date (or converts it
/// to an open-ended period when [newEndDate] is `null`).
///
/// Closed/archived periods cannot be extended, and all date/overlap rules
/// are enforced atomically by the repository via `PeriodRules`.
class ExtendActivePeriod {
  const ExtendActivePeriod(this._repository);

  final PeriodRepository _repository;

  Future<FinancialPeriod> call({
    required int periodId,
    required DateTime? newEndDate,
  }) => _repository.extendPeriodEndDate(
    id: periodId,
    newEndDate: newEndDate,
  );
}
