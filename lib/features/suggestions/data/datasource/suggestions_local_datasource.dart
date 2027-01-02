import '../../../../domain/entities/category.dart';
import '../../../../domain/entities/period_summary.dart';
import '../../../../domain/entities/recurring_transaction.dart';
import '../../../../domain/entities/savings_goal.dart';
import '../../../../domain/entities/transaction.dart';
import '../../../../domain/repositories/category_repository.dart';
import '../../../../domain/repositories/period_repository.dart';
import '../../../../domain/repositories/recurring_repository.dart';
import '../../../../domain/repositories/savings_repository.dart';
import '../../../../domain/repositories/transaction_repository.dart';
import '../models/suggestions_snapshot_model.dart';

/// Local data source aggregating existing offline repositories into a single
/// read-only [SuggestionsSnapshotModel].
class SuggestionsLocalDataSource {
  const SuggestionsLocalDataSource({
    required PeriodRepository periodRepository,
    required TransactionRepository transactionRepository,
    required CategoryRepository categoryRepository,
    required RecurringRepository recurringRepository,
    required SavingsRepository savingsRepository,
  }) : _periodRepository = periodRepository,
       _transactionRepository = transactionRepository,
       _categoryRepository = categoryRepository,
       _recurringRepository = recurringRepository,
       _savingsRepository = savingsRepository;

  final PeriodRepository _periodRepository;
  final TransactionRepository _transactionRepository;
  final CategoryRepository _categoryRepository;
  final RecurringRepository _recurringRepository;
  final SavingsRepository _savingsRepository;

  Future<SuggestionsSnapshotModel> fetchSnapshot() async {
    final results = await Future.wait<Object>(<Future<Object>>[
      _periodRepository.getAllSummaries(),
      _transactionRepository.getAllTransactions(),
      _categoryRepository.getAllCategories(),
      _recurringRepository.getAllRecurring(),
      _savingsRepository.getAllGoals(),
      _periodRepository.getAccumulatedSavingsMinor(),
    ]);

    final summaries = results[0] as List<PeriodSummary>;
    final allTransactions = results[1] as List<Transaction>;
    final categories = results[2] as List<Category>;
    final recurringRules = results[3] as List<RecurringTransaction>;
    final savingsGoals = results[4] as List<SavingsGoal>;
    final accumulatedSavingsMinor = results[5] as int;

    final activeIndex = summaries.indexWhere((s) => s.period.isActive);
    final activeSummary = activeIndex >= 0 ? summaries[activeIndex] : null;
    final previousSummary =
        activeIndex >= 0 && activeIndex + 1 < summaries.length
            ? summaries[activeIndex + 1]
            : null;

    final activeTransactions = activeSummary == null
        ? const <Transaction>[]
        : allTransactions
            .where((Transaction t) => t.periodId == activeSummary.period.id)
            .toList();

    return SuggestionsSnapshotModel(
      activeSummary: activeSummary,
      previousSummary: previousSummary,
      activeTransactions: activeTransactions,
      categories: categories,
      recurringRules: recurringRules,
      savingsGoals: savingsGoals,
      accumulatedSavingsMinor: accumulatedSavingsMinor,
    );
  }
}
