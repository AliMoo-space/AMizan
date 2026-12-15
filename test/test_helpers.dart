import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/app.dart';
import 'package:personal_expense_tracker/core/constants/app_constants.dart';
import 'package:personal_expense_tracker/core/di/injection.dart';
import 'package:personal_expense_tracker/data/database/app_database.dart';
import 'package:personal_expense_tracker/data/repositories/category_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/payment_method_repository_impl.dart';
import 'package:personal_expense_tracker/domain/entities/category.dart';
import 'package:personal_expense_tracker/domain/entities/payment_method.dart';
import 'package:personal_expense_tracker/domain/services/biometric_lock_service.dart';
import 'package:personal_expense_tracker/features/categories/presentation/cubit/categories_cubit.dart';
import 'package:personal_expense_tracker/features/data_management/presentation/cubit/data_management_cubit.dart';
import 'package:personal_expense_tracker/features/payment_methods/presentation/cubit/payment_methods_cubit.dart';
import 'package:personal_expense_tracker/features/periods/presentation/cubit/periods_cubit.dart';
import 'package:personal_expense_tracker/features/projects/presentation/manager/projects_cubit.dart';
import 'package:personal_expense_tracker/features/recurring/presentation/cubit/recurring_cubit.dart';
import 'package:personal_expense_tracker/features/savings_goals/presentation/cubit/savings_goals_cubit.dart';
import 'package:personal_expense_tracker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:personal_expense_tracker/features/statistics/presentation/cubit/statistics_cubit.dart';
import 'package:personal_expense_tracker/features/transactions/presentation/cubit/transactions_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pumps the whole app with an in-memory database, mirroring
/// main.dart. [seed] runs after the locator is set up but before the
/// app is pumped, so the cubits' initial load sees the seeded data.
/// Returns the database.
///
/// The test surface is made very tall on purpose: the app's screens
/// are scrollable lists, and a normal 800x600 viewport would leave
/// lower sections unbuilt (ListView builds lazily), which makes
/// widget assertions depend on scrolling. With a tall surface every
/// section is built and assertable directly.
Future<AppDatabase> pumpTestApp(
  WidgetTester tester, {
  Future<void> Function(AppDatabase db)? seed,
  BiometricLockService? biometricLockService,
  String? localeCode,
}) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues(<String, Object>{
    if (localeCode != null) AppConstants.prefsLocaleKey: localeCode,
  });
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  await getIt.reset();
  await setupLocator(
    sharedPreferences: prefs,
    appDatabase: db,
    biometricLockService: biometricLockService,
  );
  if (seed != null) await seed(db);
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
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
  await tester.pumpAndSettle();
  return db;
}

/// Tears down a pumped test app.
Future<void> tearDownTestApp(AppDatabase db) async {
  await db.close();
  await getIt.reset();
}

/// Creates one category the way a user would and returns its id.
/// The app seeds nothing any more, so every test that needs a
/// category creates exactly the ones it needs with this helper.
Future<int> createTestCategory(
  AppDatabase db, {
  required String name,
  required CategoryType type,
  String icon = 'circle',
  int color = 0xFF0F766E,
}) async {
  final created = await CategoryRepositoryImpl(db).addCategory(
    name: name,
    type: type,
    icon: icon,
    color: color,
  );
  return created.id;
}

/// Creates one payment method the way a user would and returns its
/// id. No methods are seeded any more.
Future<int> createTestPaymentMethod(
  AppDatabase db, {
  required String name,
  required PaymentMethodType type,
}) async {
  final created = await PaymentMethodRepositoryImpl(db).addPaymentMethod(
    name: name,
    type: type,
  );
  return created.id;
}
