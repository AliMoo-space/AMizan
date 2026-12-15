import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/core/constants/app_constants.dart';
import 'package:personal_expense_tracker/core/theme/app_theme.dart';
import 'package:personal_expense_tracker/data/database/app_database.dart';
import 'package:personal_expense_tracker/data/repositories/category_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/payment_method_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/period_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/settings_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/transaction_repository_impl.dart';
import 'package:personal_expense_tracker/domain/entities/category.dart';
import 'package:personal_expense_tracker/domain/entities/transaction.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/delete_financial_period.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/get_periods_overview.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/rename_financial_period.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/reset_financial_period.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/start_first_period.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/update_active_period_budget.dart';
import 'package:personal_expense_tracker/domain/usecases/periods/update_active_period_opening_balance.dart';
import 'package:personal_expense_tracker/features/categories/presentation/cubit/categories_cubit.dart';
import 'package:personal_expense_tracker/features/payment_methods/presentation/cubit/payment_methods_cubit.dart';
import 'package:personal_expense_tracker/features/periods/presentation/cubit/periods_cubit.dart';
import 'package:personal_expense_tracker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:personal_expense_tracker/features/transactions/presentation/cubit/transactions_cubit.dart';
import 'package:personal_expense_tracker/features/transactions/presentation/widgets/add_edit_transaction_sheet.dart';
import 'package:personal_expense_tracker/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;

  Future<void> pumpSheetHost(
    WidgetTester tester, {
    String localeCode = 'ar',
    Future<void> Function(AppDatabase db)? seed,
    Size surfaceSize = const Size(800, 1200),
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppConstants.prefsLocaleKey: localeCode,
    });
    final prefs = await SharedPreferences.getInstance();
    await GetIt.instance.reset();
    GetIt.instance.registerSingleton<SharedPreferences>(prefs);

    db = AppDatabase.forTesting(NativeDatabase.memory());
    final periodRepo = PeriodRepositoryImpl(db);
    final txRepo = TransactionRepositoryImpl(db);
    final catRepo = CategoryRepositoryImpl(db);
    final pmRepo = PaymentMethodRepositoryImpl(db);
    final settingsRepo = SettingsRepositoryImpl(prefs);

    await periodRepo.createFirstPeriod(
      name: 'P1',
      startDate: DateTime(2020, 1, 1),
      endDate: DateTime(2030, 12, 31),
      openingBalanceMinor: 1000000,
    );
    if (seed != null) await seed(db);

    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<SettingsCubit>(
            create: (_) => SettingsCubit(settingsRepo)..load(),
          ),
          BlocProvider<PeriodsCubit>(
            create: (_) => PeriodsCubit(
              GetPeriodsOverview(periodRepo),
              StartFirstPeriod(periodRepo),
              ResetFinancialPeriod(periodRepo),
              DeleteFinancialPeriod(periodRepo),
              RenameFinancialPeriod(periodRepo),
              UpdateActivePeriodBudget(periodRepo),
              UpdateActivePeriodOpeningBalance(periodRepo, settingsRepo),
            )..load(),
          ),
          BlocProvider<TransactionsCubit>(
            create: (_) => TransactionsCubit(txRepo, periodRepo)..load(),
          ),
          BlocProvider<CategoriesCubit>(
            create: (_) => CategoriesCubit(catRepo)..load(),
          ),
          BlocProvider<PaymentMethodsCubit>(
            create: (_) => PaymentMethodsCubit(pmRepo)..load(),
          ),
        ],
        child: MaterialApp(
          locale: Locale(localeCode),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: AppTheme.light,
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => showAddEditTransactionSheet(context),
                  child: const Text('OPEN_SHEET'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  tearDown(() async {
    await db.close();
    await GetIt.instance.reset();
  });

  testWidgets(
    'shows pinned categories, single new-category button, Other custom entry, '
    'and long-press delete for pinned categories',
    (WidgetTester tester) async {
      await pumpSheetHost(tester);

      // Zero categories in DB initially.
      expect(await CategoryRepositoryImpl(db).getAllCategories(), isEmpty);

      await tester.tap(find.text('OPEN_SHEET'));
      await tester.pumpAndSettle();

      // Still zero in DB just from opening the sheet.
      expect(await CategoryRepositoryImpl(db).getAllCategories(), isEmpty);

      // Single add-category button only (no duplicate suggested button).
      expect(find.text('تصنيف جديد'), findsOneWidget);
      expect(find.text('إضافة تصنيفات مقترحة'), findsNothing);

      // Pinned expense categories and "أخرى" appear right on screen.
      expect(find.text('الطعام'), findsOneWidget);
      expect(find.text('المواصلات'), findsOneWidget);
      expect(find.text('أخرى'), findsOneWidget);

      // Long-press a pinned category ("المواصلات") to delete it.
      await tester.longPress(find.text('المواصلات'));
      await tester.pumpAndSettle();
      expect(find.text('حذف التصنيف؟'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
      await tester.pumpAndSettle();
      expect(find.text('المواصلات'), findsNothing);

      // Tap "أخرى" -> inline item field appears right on screen.
      await tester.tap(find.text('أخرى'));
      await tester.pumpAndSettle();
      expect(find.text('اكتب اسم البند'), findsOneWidget);

      // Enter amount and custom item name, then save.
      final fields = find.descendant(
        of: find.byType(AddEditTransactionSheet),
        matching: find.byType(EditableText),
      );
      await tester.enterText(fields.at(0), '150');
      await tester.enterText(fields.at(1), 'صيانة موبايل');
      await tester.tap(find.text('حفظ المعاملة'));
      await tester.pumpAndSettle();

      final savedTx = await TransactionRepositoryImpl(db).getAllTransactions();
      expect(savedTx, hasLength(1));
      expect(savedTx.first.title, 'صيانة موبايل');
      expect(savedTx.first.amountMinor, 15000);
      expect(
        savedTx.first.time,
        matches(RegExp(r'^\d{2}:\d{2}$')),
      );
      final savedCats = await CategoryRepositoryImpl(db).getAllCategories();
      expect(savedCats.map((c) => c.name), <String>['أخرى']);

      // Reopen: deleted pinned category stays gone, and Income shows pinned income categories.
      await tester.tap(find.text('OPEN_SHEET'));
      await tester.pumpAndSettle();
      expect(find.text('المواصلات'), findsNothing);
      expect(find.text('الطعام'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AddEditTransactionSheet),
          matching: find.text('دخل'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('الراتب'), findsOneWidget);
      expect(find.text('العمل الحر'), findsOneWidget);
      expect(find.text('أخرى'), findsOneWidget);

      // Save income transaction using pinned preset "الراتب".
      final incomeAmount = find
          .descendant(
            of: find.byType(AddEditTransactionSheet),
            matching: find.byType(EditableText),
          )
          .first;
      await tester.enterText(incomeAmount, '5000');
      await tester.tap(find.text('الراتب'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حفظ المعاملة'));
      await tester.pumpAndSettle();

      final allTx = await TransactionRepositoryImpl(db).getAllTransactions();
      expect(
        allTx.any(
          (t) =>
              t.type == TransactionType.income &&
              t.title == 'الراتب' &&
              t.amountMinor == 500000,
        ),
        isTrue,
      );
    },
  );

  testWidgets('long-pressing a saved category deletes it from DB', (
    WidgetTester tester,
  ) async {
    await pumpSheetHost(
      tester,
      seed: (AppDatabase db) async {
        await CategoryRepositoryImpl(db).addCategory(
          name: 'بنزين',
          type: CategoryType.expense,
          icon: 'local_gas_station',
          color: 0xFF315F7D,
        );
      },
    );

    await tester.tap(find.text('OPEN_SHEET'));
    await tester.pumpAndSettle();
    expect(find.text('بنزين'), findsOneWidget);

    await tester.longPress(find.text('بنزين'));
    await tester.pumpAndSettle();
    expect(find.text('حذف التصنيف؟'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
    await tester.pumpAndSettle();

    expect(find.text('بنزين'), findsNothing);
    final remaining = await CategoryRepositoryImpl(db).getAllCategories();
    expect(remaining.any((c) => c.name == 'بنزين'), isFalse);
  });

  testWidgets('renders cleanly without overflow on 360x640 phone screen', (
    WidgetTester tester,
  ) async {
    await pumpSheetHost(tester, surfaceSize: const Size(360, 640));
    await tester.tap(find.text('OPEN_SHEET'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('أخرى'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أخرى'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب اسم البند'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
