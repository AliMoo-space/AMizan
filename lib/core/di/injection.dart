import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/external_link_service.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/backup_repository_impl.dart';
import '../../data/repositories/category_repository_impl.dart';
import '../../data/repositories/payment_method_repository_impl.dart';
import '../../data/repositories/period_repository_impl.dart';
import '../../data/repositories/recurring_repository_impl.dart';
import '../../data/repositories/savings_repository_impl.dart';
import '../../data/repositories/settings_repository_impl.dart';
import '../../data/repositories/transaction_repository_impl.dart';
import '../../data/services/backup_file_service.dart';
import '../../data/services/biometric_lock_service_impl.dart';
import '../../domain/repositories/backup_repository.dart';
import '../../domain/repositories/category_repository.dart';
import '../../domain/repositories/payment_method_repository.dart';
import '../../domain/repositories/period_repository.dart';
import '../../domain/repositories/recurring_repository.dart';
import '../../domain/repositories/savings_repository.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/services/biometric_lock_service.dart';
import '../../domain/usecases/payment_methods/ensure_default_payment_method.dart';
import '../../domain/usecases/periods/delete_financial_period.dart';
import '../../domain/usecases/periods/ensure_initial_period.dart';
import '../../domain/usecases/periods/extend_active_period.dart';
import '../../domain/usecases/periods/get_periods_overview.dart';
import '../../domain/usecases/periods/process_overdue_periods.dart';
import '../../domain/usecases/periods/rename_financial_period.dart';
import '../../domain/usecases/periods/reset_financial_period.dart';
import '../../domain/usecases/periods/start_first_period.dart';
import '../../domain/usecases/periods/update_active_period_budget.dart';
import '../../domain/usecases/periods/update_active_period_opening_balance.dart';
import '../../features/categories/presentation/cubit/categories_cubit.dart';
import '../../features/data_management/presentation/cubit/data_management_cubit.dart';
import '../../features/payment_methods/presentation/cubit/payment_methods_cubit.dart';
import '../../features/periods/presentation/cubit/periods_cubit.dart';
import '../../features/projects/data/datasource/projects_local_datasource.dart';
import '../../features/projects/data/repo/projects_repository_impl.dart';
import '../../features/projects/domain/repo/projects_repository.dart';
import '../../features/projects/domain/usecases/add_project_entry.dart';
import '../../features/projects/domain/usecases/add_project_member.dart';
import '../../features/projects/domain/usecases/close_project.dart';
import '../../features/projects/domain/usecases/create_project.dart';
import '../../features/projects/domain/usecases/delete_project.dart';
import '../../features/projects/domain/usecases/delete_project_entry.dart';
import '../../features/projects/domain/usecases/delete_project_member.dart';
import '../../features/projects/domain/usecases/get_project_details.dart';
import '../../features/projects/domain/usecases/get_projects_overview.dart';
import '../../features/projects/domain/usecases/transfer_project_funds.dart';
import '../../features/projects/domain/usecases/update_project.dart';
import '../../features/projects/domain/usecases/update_project_member.dart';
import '../../features/projects/presentation/manager/projects_cubit.dart';
import '../../features/recurring/presentation/cubit/recurring_cubit.dart';
import '../../features/savings_goals/presentation/cubit/savings_goals_cubit.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import '../../features/statistics/presentation/cubit/statistics_cubit.dart';
import '../../features/suggestions/data/datasource/suggestions_local_datasource.dart';
import '../../features/suggestions/data/repo/suggestions_repository_impl.dart';
import '../../features/suggestions/domain/repo/suggestions_repository.dart';
import '../../features/suggestions/domain/usecases/get_financial_suggestions.dart';
import '../../features/suggestions/presentation/manager/suggestions_cubit.dart';
import '../../features/transactions/presentation/cubit/transactions_cubit.dart';

final GetIt getIt = GetIt.instance;

/// Registers all dependencies. Optional overrides exist for tests.
Future<void> setupLocator({
  SharedPreferences? sharedPreferences,
  AppDatabase? appDatabase,
  BiometricLockService? biometricLockService,
  ExternalLinkService? externalLinkService,
}) async {
  final prefs = sharedPreferences ?? await SharedPreferences.getInstance();
  getIt.registerSingleton<SharedPreferences>(prefs);
  getIt.registerLazySingleton<ExternalLinkService>(
    () => externalLinkService ?? PlatformExternalLinkService(),
  );
  getIt.registerLazySingleton<AppDatabase>(
    () => appDatabase ?? AppDatabase(),
  );
  getIt.registerLazySingleton<SettingsRepository>(
    () => SettingsRepositoryImpl(getIt<SharedPreferences>()),
  );
  getIt.registerLazySingleton<BackupRepository>(
    () => BackupRepositoryImpl(
      getIt<AppDatabase>(),
      getIt<SettingsRepository>(),
    ),
  );
  getIt.registerLazySingleton<BackupFileService>(
    () => BackupFileServiceImpl(),
  );
  getIt.registerLazySingleton<BiometricLockService>(
    () => biometricLockService ?? LocalAuthBiometricLockService(),
  );
  getIt.registerLazySingleton<PeriodRepository>(
    () => PeriodRepositoryImpl(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<TransactionRepository>(
    () => TransactionRepositoryImpl(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<CategoryRepository>(
    () => CategoryRepositoryImpl(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<PaymentMethodRepository>(
    () => PaymentMethodRepositoryImpl(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<ProjectsLocalDataSource>(
    () => ProjectsLocalDataSource(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<ProjectsRepository>(
    () => ProjectsRepositoryImpl(getIt<ProjectsLocalDataSource>()),
  );
  getIt.registerLazySingleton<GetProjectsOverview>(
    () => GetProjectsOverview(getIt<ProjectsRepository>()),
  );
  getIt.registerLazySingleton<GetProjectDetails>(
    () => GetProjectDetails(getIt<ProjectsRepository>()),
  );
  getIt.registerLazySingleton<CreateProject>(
    () => CreateProject(getIt<ProjectsRepository>()),
  );
  getIt.registerLazySingleton<UpdateProject>(
    () => UpdateProject(getIt<ProjectsRepository>()),
  );
  getIt.registerLazySingleton<DeleteProject>(
    () => DeleteProject(getIt<ProjectsRepository>()),
  );
  getIt.registerLazySingleton<AddProjectMember>(
    () => AddProjectMember(getIt<ProjectsRepository>()),
  );
  getIt.registerLazySingleton<UpdateProjectMember>(
    () => UpdateProjectMember(getIt<ProjectsRepository>()),
  );
  getIt.registerLazySingleton<DeleteProjectMember>(
    () => DeleteProjectMember(getIt<ProjectsRepository>()),
  );
  getIt.registerLazySingleton<AddProjectEntry>(
    () => AddProjectEntry(getIt<ProjectsRepository>()),
  );
  getIt.registerLazySingleton<DeleteProjectEntry>(
    () => DeleteProjectEntry(getIt<ProjectsRepository>()),
  );
  getIt.registerLazySingleton<TransferProjectFunds>(
    () => TransferProjectFunds(getIt<ProjectsRepository>()),
  );
  getIt.registerLazySingleton<CloseProject>(
    () => CloseProject(getIt<ProjectsRepository>()),
  );
  getIt.registerLazySingleton<SavingsRepository>(
    () => SavingsRepositoryImpl(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<RecurringRepository>(
    () => RecurringRepositoryImpl(getIt<AppDatabase>()),
  );
  getIt.registerLazySingleton<SuggestionsLocalDataSource>(
    () => SuggestionsLocalDataSource(
      periodRepository: getIt<PeriodRepository>(),
      transactionRepository: getIt<TransactionRepository>(),
      categoryRepository: getIt<CategoryRepository>(),
      recurringRepository: getIt<RecurringRepository>(),
      savingsRepository: getIt<SavingsRepository>(),
    ),
  );
  getIt.registerLazySingleton<SuggestionsRepository>(
    () => SuggestionsRepositoryImpl(getIt<SuggestionsLocalDataSource>()),
  );
  getIt.registerLazySingleton<GetFinancialSuggestions>(
    () => GetFinancialSuggestions(getIt<SuggestionsRepository>()),
  );
  getIt.registerLazySingleton<EnsureDefaultPaymentMethod>(
    () => EnsureDefaultPaymentMethod(
      getIt<PaymentMethodRepository>(),
      getIt<SettingsRepository>(),
    ),
  );
  getIt.registerLazySingleton<StartFirstPeriod>(
    () => StartFirstPeriod(getIt<PeriodRepository>()),
  );
  getIt.registerLazySingleton<EnsureInitialPeriod>(
    () => EnsureInitialPeriod(
      getIt<PeriodRepository>(),
      getIt<SettingsRepository>(),
    ),
  );
  getIt.registerLazySingleton<ResetFinancialPeriod>(
    () => ResetFinancialPeriod(
      getIt<PeriodRepository>(),
      getIt<SettingsRepository>(),
    ),
  );
  getIt.registerLazySingleton<GetPeriodsOverview>(
    () => GetPeriodsOverview(getIt<PeriodRepository>()),
  );
  getIt.registerLazySingleton<DeleteFinancialPeriod>(
    () => DeleteFinancialPeriod(getIt<PeriodRepository>()),
  );
  getIt.registerLazySingleton<RenameFinancialPeriod>(
    () => RenameFinancialPeriod(getIt<PeriodRepository>()),
  );
  getIt.registerLazySingleton<UpdateActivePeriodBudget>(
    () => UpdateActivePeriodBudget(getIt<PeriodRepository>()),
  );
  getIt.registerLazySingleton<UpdateActivePeriodOpeningBalance>(
    () => UpdateActivePeriodOpeningBalance(
      getIt<PeriodRepository>(),
      getIt<SettingsRepository>(),
    ),
  );
  getIt.registerLazySingleton<ExtendActivePeriod>(
    () => ExtendActivePeriod(getIt<PeriodRepository>()),
  );
  getIt.registerLazySingleton<ProcessOverduePeriods>(
    () => ProcessOverduePeriods(
      getIt<PeriodRepository>(),
      getIt<SettingsRepository>(),
    ),
  );
  getIt.registerFactory<SettingsCubit>(
    () => SettingsCubit(getIt<SettingsRepository>()),
  );
  getIt.registerFactory<PeriodsCubit>(
    () => PeriodsCubit(
      getIt<GetPeriodsOverview>(),
      getIt<StartFirstPeriod>(),
      getIt<ResetFinancialPeriod>(),
      getIt<DeleteFinancialPeriod>(),
      getIt<RenameFinancialPeriod>(),
      getIt<UpdateActivePeriodBudget>(),
      getIt<UpdateActivePeriodOpeningBalance>(),
      getIt<ExtendActivePeriod>(),
    ),
  );
  getIt.registerFactory<TransactionsCubit>(
    () => TransactionsCubit(
      getIt<TransactionRepository>(),
      getIt<PeriodRepository>(),
    ),
  );
  getIt.registerFactory<CategoriesCubit>(
    () => CategoriesCubit(getIt<CategoryRepository>()),
  );
  getIt.registerFactory<PaymentMethodsCubit>(
    () => PaymentMethodsCubit(getIt<PaymentMethodRepository>()),
  );
  getIt.registerFactory<ProjectsCubit>(
    () => ProjectsCubit(
      getProjectsOverview: getIt<GetProjectsOverview>(),
      getProjectDetails: getIt<GetProjectDetails>(),
      createProject: getIt<CreateProject>(),
      updateProject: getIt<UpdateProject>(),
      deleteProject: getIt<DeleteProject>(),
      addProjectMember: getIt<AddProjectMember>(),
      updateProjectMember: getIt<UpdateProjectMember>(),
      deleteProjectMember: getIt<DeleteProjectMember>(),
      addProjectEntry: getIt<AddProjectEntry>(),
      deleteProjectEntry: getIt<DeleteProjectEntry>(),
      transferProjectFunds: getIt<TransferProjectFunds>(),
      closeProject: getIt<CloseProject>(),
    ),
  );
  getIt.registerFactory<StatisticsCubit>(
    () => StatisticsCubit(
      getIt<PeriodRepository>(),
      getIt<TransactionRepository>(),
      getIt<CategoryRepository>(),
      getIt<SavingsRepository>(),
    ),
  );
  getIt.registerFactory<SuggestionsCubit>(
    () => SuggestionsCubit(getIt<GetFinancialSuggestions>()),
  );
  getIt.registerFactory<SavingsGoalsCubit>(
    () => SavingsGoalsCubit(getIt<SavingsRepository>()),
  );
  getIt.registerFactory<RecurringCubit>(
    () => RecurringCubit(getIt<RecurringRepository>()),
  );
  getIt.registerFactory<DataManagementCubit>(
    () => DataManagementCubit(
      getIt<BackupRepository>(),
      getIt<BackupFileService>(),
    ),
  );
}
