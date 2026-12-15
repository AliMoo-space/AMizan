// Smoke test: the app launches, shows the bottom navigation in Arabic
// by default, and the functional Settings screen can be opened.
import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/app.dart';
import 'package:personal_expense_tracker/core/di/injection.dart';
import 'package:personal_expense_tracker/data/database/app_database.dart';
import 'package:personal_expense_tracker/features/categories/presentation/cubit/categories_cubit.dart';
import 'package:personal_expense_tracker/features/payment_methods/presentation/cubit/payment_methods_cubit.dart';
import 'package:personal_expense_tracker/features/periods/presentation/cubit/periods_cubit.dart';
import 'package:personal_expense_tracker/features/projects/presentation/manager/projects_cubit.dart';
import 'package:personal_expense_tracker/features/data_management/presentation/cubit/data_management_cubit.dart';
import 'package:personal_expense_tracker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:personal_expense_tracker/features/statistics/presentation/cubit/statistics_cubit.dart';
import 'package:personal_expense_tracker/features/transactions/presentation/cubit/transactions_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app launches with bottom navigation in Arabic', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    await getIt.reset();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await setupLocator(
      sharedPreferences: prefs,
      appDatabase: db,
    );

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
          BlocProvider<DataManagementCubit>(
            create: (_) => getIt<DataManagementCubit>(),
          ),
        ],
        child: const ExpenseTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 'الرئيسية' appears once now: the nav destination only — the
    // Home AppBar was removed in the Phase 3 redesign (decision D4)
    // in favor of the in-body header.
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('المعاملات'), findsOneWidget);
    expect(find.text('الإحصائيات'), findsOneWidget);
    expect(find.text('المشاريع'), findsOneWidget);
    expect(find.text('الإعدادات'), findsOneWidget);

    // First launch renders the actual Home dashboard directly (0.00 balance,
    // unified add-transaction button, and zero-transactions state) with no welcome gate.
    expect(find.text('الرصيد المتاح'), findsOneWidget);
    expect(find.text('إضافة معاملة'), findsOneWidget);
    expect(find.text('إضافة مصروف'), findsNothing);
    expect(find.text('إضافة دخل'), findsNothing);
    expect(find.text('ابدأ تتبّع مصروفك'), findsNothing);

    // The Settings screen is functional in Phase 1.
    await tester.tap(find.text('الإعدادات').first);
    await tester.pumpAndSettle();
    // 'الإعدادات' now appears twice: Settings AppBar title + nav destination.
    expect(find.text('الإعدادات'), findsNWidgets(2));
    expect(find.text('العملة'), findsOneWidget);
    expect(find.text('اللغة'), findsOneWidget);
    expect(find.text('المظهر'), findsOneWidget);

    await getIt.reset();
  });

  testWidgets('tapping outside a focused field unfocuses the keyboard globally', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    await getIt.reset();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await setupLocator(
      sharedPreferences: prefs,
      appDatabase: db,
    );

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
          BlocProvider<DataManagementCubit>(
            create: (_) => getIt<DataManagementCubit>(),
          ),
        ],
        child: const ExpenseTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Open Add Transaction sheet and focus the amount input.
    await tester.tap(find.text('إضافة معاملة'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(EditableText).first);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.hasPrimaryFocus, isTrue);

    // Tap empty non-interactive header area to dismiss keyboard/focus.
    await tester.tap(find.text('إضافة معاملة').last);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);

    await getIt.reset();
  });
}
