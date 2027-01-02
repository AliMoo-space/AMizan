import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app.dart';
import 'core/di/injection.dart';
import 'domain/repositories/recurring_repository.dart';
import 'domain/usecases/payment_methods/ensure_default_payment_method.dart';
import 'domain/usecases/periods/ensure_initial_period.dart';
import 'features/categories/presentation/cubit/categories_cubit.dart';
import 'features/data_management/presentation/cubit/data_management_cubit.dart';
import 'features/payment_methods/presentation/cubit/payment_methods_cubit.dart';
import 'features/periods/presentation/cubit/periods_cubit.dart';
import 'features/projects/presentation/manager/projects_cubit.dart';
import 'features/recurring/presentation/cubit/recurring_cubit.dart';
import 'features/savings_goals/presentation/cubit/savings_goals_cubit.dart';
import 'features/settings/presentation/cubit/settings_cubit.dart';
import 'features/statistics/presentation/cubit/statistics_cubit.dart';
import 'features/suggestions/presentation/manager/suggestions_cubit.dart';
import 'features/transactions/presentation/cubit/transactions_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupLocator();
  // On first launch (when no periods exist yet), start an initial monthly
  // period with opening balance 0 so the user lands directly on the dashboard.
  try {
    await getIt<EnsureInitialPeriod>()();
  } catch (_) {
    // Deliberately ignored: never block app startup.
  }
  // Seed a default Cash payment method once so new transactions default to
  // Cash out of the box (without re-seeding if the user deletes it later).
  try {
    await getIt<EnsureDefaultPaymentMethod>()();
  } catch (_) {
    // Deliberately ignored: never block app startup.
  }
  // Overdue periods are no longer silently auto-closed on startup;
  // AppShell prompts the user in-app to either extend the cycle or close
  // it and start a new one.
  // Generate due recurring transactions on startup. Generation is
  // idempotent (the same due date is never created twice), so a
  // restart can never duplicate a transaction. A failure here must
  // never block the app from starting.
  try {
    await getIt<RecurringRepository>().generateDueOccurrences();
  } catch (_) {
    // Deliberately ignored: the recurring page retries generation
    // whenever a rule is saved or resumed.
  }
  runApp(
    MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<SettingsCubit>(
          create: (_) => getIt<SettingsCubit>()..load(),
        ),
        BlocProvider<PeriodsCubit>(
          create: (_) => getIt<PeriodsCubit>()..load(),
        ),
        BlocProvider<TransactionsCubit>(
          create: (_) => getIt<TransactionsCubit>()..load(),
        ),
        BlocProvider<CategoriesCubit>(
          create: (_) => getIt<CategoriesCubit>()..load(),
        ),
        BlocProvider<PaymentMethodsCubit>(
          create: (_) => getIt<PaymentMethodsCubit>()..load(),
        ),
        BlocProvider<ProjectsCubit>(
          create: (_) => getIt<ProjectsCubit>()..load(),
        ),
        BlocProvider<StatisticsCubit>(
          create: (_) => getIt<StatisticsCubit>()..load(),
        ),
        BlocProvider<SuggestionsCubit>(
          create: (_) => getIt<SuggestionsCubit>()..load(),
        ),
        BlocProvider<SavingsGoalsCubit>(
          create: (_) => getIt<SavingsGoalsCubit>()..load(),
        ),
        BlocProvider<RecurringCubit>(
          create: (_) => getIt<RecurringCubit>()..load(),
        ),
        BlocProvider<DataManagementCubit>(
          create: (_) => getIt<DataManagementCubit>(),
        ),
      ],
      child: const ExpenseTrackerApp(),
    ),
  );
}
