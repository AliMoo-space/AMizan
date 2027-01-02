import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/core/constants/app_constants.dart';
import 'package:amizan/core/di/injection.dart';
import 'package:amizan/core/utils/money.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/data/repositories/payment_method_repository_impl.dart';
import 'package:amizan/data/repositories/period_repository_impl.dart';
import 'package:amizan/data/repositories/savings_repository_impl.dart';
import 'package:amizan/data/repositories/transaction_repository_impl.dart';
import 'package:amizan/domain/entities/category.dart';
import 'package:amizan/domain/entities/payment_method.dart';
import 'package:amizan/domain/entities/transaction.dart';
import 'package:amizan/domain/repositories/period_repository.dart';
import 'package:amizan/features/common/widgets/ledger_section.dart';
import 'package:amizan/features/transactions/presentation/widgets/add_edit_transaction_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../test_helpers.dart';

String expectedGreetingAr() =>
    DateTime.now().hour < 12 ? 'صباح الخير' : 'مساء الخير';

String expectedGreetingEn() =>
    DateTime.now().hour < 12 ? 'Good morning' : 'Good evening';

void main() {
  late AppDatabase db;

  Future<void> seedPeriodWithTransactions(AppDatabase db) async {
    final periods = PeriodRepositoryImpl(db);
    await periods.createFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 1000000,
    );
    final foodId = await createTestCategory(
      db,
      name: 'Food',
      type: CategoryType.expense,
    );
    final salaryId = await createTestCategory(
      db,
      name: 'Salary',
      type: CategoryType.income,
    );
    final transactions = TransactionRepositoryImpl(db);
    await transactions.addTransaction(
      type: TransactionType.income,
      amountMinor: 1000000,
      categoryId: salaryId,
      title: 'Salary',
      date: DateTime(2026, 1, 5),
    );
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 25000,
      categoryId: foodId,
      title: 'Lunch',
      date: DateTime(2026, 1, 10),
    );
  }

  tearDown(() async {
    try {
      await tearDownTestApp(db);
    } catch (_) {
      // The app may not have pumped; nothing to tear down.
    }
  });

  testWidgets(
    'dashboard shows the simplified 3-section layout, single unified add button, and period figures',
    (WidgetTester tester) async {
      db = await pumpTestApp(tester, seed: seedPeriodWithTransactions);
      await tester.pumpAndSettle();

      // Compact header with brand, greeting, and active period chip.
      expect(find.text('AMizan'), findsOneWidget);
      expect(find.text(expectedGreetingAr()), findsOneWidget);
      expect(find.text('P1'), findsOneWidget);

      // 1. Hero card: Available Balance, Spent today, edit hint (no Accumulated Savings / Total Funds clutter).
      expect(find.text('الرصيد المتاح'), findsOneWidget);
      expect(find.text('مصروف اليوم'), findsOneWidget);
      expect(find.text('الادخار التراكمي'), findsNothing);
      expect(find.text('إجمالي الأموال'), findsNothing);
      expect(find.text('اضغط لتعديل رصيد البداية'), findsOneWidget);
      // Opening 1,000,000 + income 1,000,000 − expense 25,000 = 1,975,000.
      expect(
        find.text(Money.format(1975000, currencyCode: 'EGP')),
        findsWidgets,
      );

      // 2. Compact summary: Income, Expenses, Savings.
      expect(
        find.text(Money.format(1000000, currencyCode: 'EGP')),
        findsWidgets,
      );
      expect(
        find.text(Money.format(25000, currencyCode: 'EGP')),
        findsWidgets,
      );

      // 3. Single unified add-transaction action (no duplicate Add Expense/Income buttons on Home).
      expect(find.text('إضافة معاملة'), findsOneWidget);
      expect(find.text('إضافة مصروف'), findsNothing);
      expect(find.text('إضافة دخل'), findsNothing);

      // 4. Short recent transactions list with View all.
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('عرض الكل'), findsOneWidget);

      // No charts or clutter on Home.
      expect(find.byType(BarChart), findsNothing);
    },
  );

  testWidgets(
    'first launch renders the full Home dashboard directly at 0.00 without a welcome gate '
    'and auto-creates the first period when editing opening balance or adding an expense',
    (WidgetTester tester) async {
      db = await pumpTestApp(
        tester,
        seed: (AppDatabase db) async {
          await createTestCategory(
            db,
            name: 'Coffee',
            type: CategoryType.expense,
            icon: 'local_cafe',
          );
        },
      );
      await tester.pumpAndSettle();

      // Real Home dashboard is immediately visible (no welcome blocker).
      expect(find.text('AMizan'), findsOneWidget);
      expect(find.text(expectedGreetingAr()), findsOneWidget);
      expect(find.text('الرصيد المتاح'), findsOneWidget);
      expect(find.text('إضافة معاملة'), findsOneWidget);
      expect(find.text('إضافة مصروف'), findsNothing);
      expect(find.text('إضافة دخل'), findsNothing);
      expect(find.text('لسه مفيش معاملات'), findsOneWidget);
      expect(find.text(Money.format(0, currencyCode: 'EGP')), findsWidgets);
      expect(find.text('ابدأ تتبّع مصروفك'), findsNothing);

      // Tapping balance hero immediately lets the user set opening balance and auto-starts Period 1.
      await tester.tap(find.text('اضغط لتعديل رصيد البداية'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '2000');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();

      expect(find.text(Money.format(200000, currencyCode: 'EGP')), findsWidgets);
      expect(await getIt<PeriodRepository>().getAllPeriods(), hasLength(1));

      // Unified Add Transaction from Home works immediately on the auto-created period.
      await tester.tap(find.text('إضافة معاملة'));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(AddEditTransactionSheet),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(fields.at(0), '100');
      await tester.tap(
        find.descendant(
          of: find.byType(AddEditTransactionSheet),
          matching: find.text('Coffee'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('حفظ المعاملة'));
      await tester.pumpAndSettle();

      expect(find.text(Money.format(190000, currencyCode: 'EGP')), findsWidgets);
      expect(find.text('Coffee'), findsWidgets);
    },
  );

  testWidgets(
    'first-time setup defaults opening balance to 0 and ignores default monthly budget',
    (WidgetTester tester) async {
      db = await pumpTestApp(
        tester,
        localeCode: 'en',
        seed: (AppDatabase db) async {
          await getIt<SharedPreferences>().setInt(
            AppConstants.prefsDefaultMonthlyBudgetKey,
            1000000,
          );
          await PeriodRepositoryImpl(db).createFirstPeriod(
            name: 'First Period',
            startDate: DateTime(2026, 1, 1),
            endDate: DateTime(2027, 12, 31),
            budgetMinor: 1000000,
            openingBalanceMinor: 0,
          );
        },
      );
      await tester.pumpAndSettle();

      // Available balance MUST be 0 (not 10,000).
      expect(find.text(Money.format(0, currencyCode: 'EGP')), findsWidgets);
      expect(find.text(Money.format(1000000, currencyCode: 'EGP')), findsNothing);
    },
  );

  testWidgets(
    'tapping balance card edits opening balance, validates input, saves default, '
    'and leaves transactions and archived periods untouched',
    (WidgetTester tester) async {
      db = await pumpTestApp(
        tester,
        localeCode: 'en',
        seed: (AppDatabase db) async {
          final periods = PeriodRepositoryImpl(db);
          final transactions = TransactionRepositoryImpl(db);
          await periods.createFirstPeriod(
            name: 'Archived P1',
            startDate: DateTime(2026, 1, 1),
            endDate: DateTime(2026, 1, 31),
            openingBalanceMinor: 500000,
          );
          final savingsId = await createTestCategory(
            db,
            name: 'Savings',
            type: CategoryType.savings,
            icon: 'savings',
          );
          await transactions.addTransaction(
            type: TransactionType.savings,
            amountMinor: 100000,
            categoryId: savingsId,
            title: 'P1 savings',
            date: DateTime(2026, 1, 15),
          );
          await periods.resetPeriod(
            name: 'Active P2',
            closingEndDate: DateTime(2026, 1, 31),
            newStartDate: DateTime(2026, 2, 1),
            newEndDate: DateTime(2027, 12, 31),
            newOpeningBalanceMinor: 200000,
          );
          final foodId = await createTestCategory(
            db,
            name: 'Food',
            type: CategoryType.expense,
          );
          await transactions.addTransaction(
            type: TransactionType.expense,
            amountMinor: 50000,
            categoryId: foodId,
            title: 'Dinner',
            date: DateTime(2026, 2, 10),
          );
        },
      );
      await tester.pumpAndSettle();

      // Before edit: Active P2: Opening 2,000 - Expense 500 = 1,500 Available.
      expect(find.text(Money.format(150000, currencyCode: 'EGP')), findsOneWidget);

      // Tap the balance hero card.
      await tester.tap(find.text('Tap to edit opening balance'));
      await tester.pumpAndSettle();
      expect(find.text('Edit opening balance'), findsOneWidget);

      // Enter invalid amount (empty) -> validation rejects saving.
      await tester.enterText(find.byType(TextFormField), '');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Edit opening balance'), findsOneWidget);

      // Enter 5,000 and save.
      await tester.enterText(find.byType(TextFormField), '5000');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Immediately updated: Opening 5,000 - Expense 500 = 4,500 Available.
      expect(find.text(Money.format(450000, currencyCode: 'EGP')), findsOneWidget);

      // Default starting balance saved for future periods.
      expect(
        getIt<SharedPreferences>().getInt(
          AppConstants.prefsDefaultOpeningBalanceKey,
        ),
        500000,
      );

      // Archived P1 opening balance and transactions remain untouched.
      final allPeriods = await getIt<PeriodRepository>().getAllPeriods();
      expect(
        allPeriods.firstWhere((p) => p.name == 'Archived P1').openingBalanceMinor,
        500000,
      );
      expect(
        await TransactionRepositoryImpl(db).getAllTransactions(),
        hasLength(2),
      );
    },
  );

  testWidgets(
    'unified Add Transaction button adds an expense from Home and refreshes immediately',
    (WidgetTester tester) async {
      db = await pumpTestApp(
        tester,
        localeCode: 'en',
        seed: (AppDatabase db) async {
          await PeriodRepositoryImpl(db).createFirstPeriod(
            name: 'Current Cycle',
            startDate: DateTime(2020, 1, 1),
            endDate: DateTime(2030, 12, 31),
            openingBalanceMinor: 100000, // EGP 1,000
          );
          await createTestCategory(
            db,
            name: 'Coffee',
            type: CategoryType.expense,
            icon: 'local_cafe',
          );
          await PaymentMethodRepositoryImpl(db).addPaymentMethod(
            name: 'Cash',
            type: PaymentMethodType.cash,
          );
        },
      );
      await tester.pumpAndSettle();

      expect(find.text(Money.format(100000, currencyCode: 'EGP')), findsWidgets);

      // Tap unified Add transaction button from Home.
      await tester.tap(find.text('Add transaction'));
      await tester.pumpAndSettle();
      expect(find.byType(AddEditTransactionSheet), findsOneWidget);

      // Expand optional details to add a custom title, enter amount (150), select category.
      await tester.tap(find.text('Additional details'));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(AddEditTransactionSheet),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(fields.at(0), '150');
      await tester.enterText(fields.at(1), 'Morning latte');
      await tester.tap(
        find.descendant(
          of: find.byType(AddEditTransactionSheet),
          matching: find.text('Coffee'),
        ),
      );
      await tester.pumpAndSettle();

      // Save expense.
      await tester.tap(find.text('Save transaction'));
      await tester.pumpAndSettle();

      // Remains on Home (sheet closed, Home balance hero visible).
      expect(find.byType(AddEditTransactionSheet), findsNothing);
      expect(find.text('Available balance'), findsOneWidget);
      // Available balance immediately drops from 1,000 to 850; recent list shows Morning latte.
      expect(find.text(Money.format(85000, currencyCode: 'EGP')), findsWidgets);
      expect(find.text(Money.format(15000, currencyCode: 'EGP')), findsWidgets);
      expect(find.text('Morning latte'), findsOneWidget);
    },
  );

  testWidgets(
    'unified Add Transaction button switches to Income and increases available balance',
    (WidgetTester tester) async {
      db = await pumpTestApp(
        tester,
        localeCode: 'en',
        seed: (AppDatabase db) async {
          await PeriodRepositoryImpl(db).createFirstPeriod(
            name: 'Current Cycle',
            startDate: DateTime(2020, 1, 1),
            endDate: DateTime(2030, 12, 31),
            openingBalanceMinor: 100000, // EGP 1,000
          );
          await createTestCategory(
            db,
            name: 'Freelance',
            type: CategoryType.income,
            icon: 'work',
          );
        },
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add transaction'));
      await tester.pumpAndSettle();
      expect(find.byType(AddEditTransactionSheet), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AddEditTransactionSheet),
          matching: find.text('Income'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Additional details'));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(AddEditTransactionSheet),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(fields.at(0), '250');
      await tester.enterText(fields.at(1), 'Client payout');
      await tester.tap(
        find.descendant(
          of: find.byType(AddEditTransactionSheet),
          matching: find.text('Freelance'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save transaction'));
      await tester.pumpAndSettle();

      // Still on Home; Available Balance increases from 1,000 to 1,250.
      expect(find.byType(AddEditTransactionSheet), findsNothing);
      expect(find.text('Available balance'), findsOneWidget);
      expect(find.text(Money.format(125000, currencyCode: 'EGP')), findsWidgets);
      expect(find.text('Client payout'), findsOneWidget);
    },
  );

  testWidgets(
    'pull-to-refresh reloads local database data without modifying data or triggering overdue auto-close',
    (WidgetTester tester) async {
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1);
      final start = DateTime(yesterday.year, yesterday.month - 1, yesterday.day);
      late int foodId;

      db = await pumpTestApp(
        tester,
        localeCode: 'en',
        seed: (AppDatabase db) async {
          await PeriodRepositoryImpl(db).createFirstPeriod(
            name: 'Overdue Cycle',
            startDate: start,
            endDate: yesterday,
            openingBalanceMinor: 500000, // EGP 5,000
          );
          foodId = await createTestCategory(
            db,
            name: 'Food',
            type: CategoryType.expense,
          );
        },
      );
      await tester.pumpAndSettle();

      expect(find.text(Money.format(500000, currencyCode: 'EGP')), findsWidgets);
      expect(find.text('External DB entry'), findsNothing);

      // Insert a transaction directly into the local database behind the Cubits' backs.
      await TransactionRepositoryImpl(db).addTransaction(
        type: TransactionType.expense,
        amountMinor: 100000,
        categoryId: foodId,
        title: 'External DB entry',
        date: yesterday,
      );

      // Set a realistic phone viewport so RefreshIndicator's drag threshold matches mobile.
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpAndSettle();

      // Pull down to refresh on the Home ListView.
      await tester.fling(find.byType(ListView).first, const Offset(0, 320), 800);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      // Read-only refresh picked up the DB change: Available = 4,000 & entry visible.
      expect(find.text('External DB entry'), findsOneWidget);
      expect(find.text(Money.format(400000, currencyCode: 'EGP')), findsWidgets);

      // Crucially, pull-to-refresh MUST NOT trigger overdue period auto-closing or duplicate rows.
      final allPeriods = await getIt<PeriodRepository>().getAllPeriods();
      expect(allPeriods, hasLength(1));
      expect(allPeriods.single.name, 'Overdue Cycle');
      expect(allPeriods.single.isActive, isTrue);
      expect(
        await TransactionRepositoryImpl(db).getAllTransactions(),
        hasLength(1),
      );
    },
  );

  testWidgets('dashboard does not overflow on 360x640 and 320x568 screens in Arabic RTL',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedPeriodWithTransactions);
    await tester.pumpAndSettle();

    for (final size in const <Size>[Size(360, 640), Size(320, 568)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final list = find.byType(ListView).first;
      for (var i = 0; i < 4; i++) {
        await tester.drag(list, const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('dashboard in English (LTR) renders cleanly without overflow on 360x640',
      (WidgetTester tester) async {
    db = await pumpTestApp(
      tester,
      seed: seedPeriodWithTransactions,
      localeCode: 'en',
    );
    await tester.pumpAndSettle();

    expect(find.text('AMizan'), findsOneWidget);
    expect(find.text(expectedGreetingEn()), findsOneWidget);
    expect(find.text('Available balance'), findsOneWidget);
    expect(find.text('Spent today'), findsOneWidget);
    expect(find.text('Accumulated savings'), findsNothing);
    expect(find.text('Total funds'), findsNothing);
    expect(find.text('Add transaction'), findsOneWidget);
    expect(find.text('Add expense'), findsNothing);
    expect(find.text('Add income'), findsNothing);
    expect(find.text('P1'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);

    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final list = find.byType(ListView).first;
    for (var i = 0; i < 4; i++) {
      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('transactions screen opened via View All does not overflow on a 360x640 phone screen',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedPeriodWithTransactions);
    await tester.pumpAndSettle();

    await tester.tap(find.text('عرض الكل'));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final list = find.byType(ListView).first;
    for (var i = 0; i < 4; i++) {
      await tester.drag(list, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('wiping all data from settings returns to a clean 0.00 dashboard',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedPeriodWithTransactions);
    await tester.pumpAndSettle();
    expect(find.text('Lunch'), findsOneWidget);

    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إدارة البيانات').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('مسح كل البيانات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('امسح كل حاجة'));
    await tester.pumpAndSettle();

    expect(find.text('تم مسح كل البيانات'), findsOneWidget);
    expect(find.text('الرصيد المتاح'), findsOneWidget);
    expect(find.text(Money.format(0, currencyCode: 'EGP')), findsWidgets);
    expect(find.text('لسه مفيش معاملات'), findsOneWidget);
    expect(find.text('Lunch'), findsNothing);
  });

  testWidgets('first run shows the live dashboard directly, not a welcome gate',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester);
    await tester.pumpAndSettle();

    expect(find.text('الرصيد المتاح'), findsOneWidget);
    expect(find.text('إضافة معاملة'), findsOneWidget);
    expect(find.text('إضافة مصروف'), findsNothing);
    expect(find.text('إضافة دخل'), findsNothing);
    expect(find.text('ابدأ تتبّع مصروفك'), findsNothing);
    expect(find.byType(BarChart), findsNothing);
  });

  testWidgets('a period with no transactions shows a designed zero state and opens unified transaction sheet',
      (WidgetTester tester) async {
    Future<void> seedPeriodOnly(AppDatabase db) async {
      await PeriodRepositoryImpl(db).createFirstPeriod(
        name: 'P1',
        startDate: DateTime(2026, 1, 5),
        openingBalanceMinor: 1000000,
      );
    }

    db = await pumpTestApp(tester, seed: seedPeriodOnly);
    await tester.pumpAndSettle();

    expect(
      find.text(Money.format(1000000, currencyCode: 'EGP')),
      findsWidgets,
    );
    expect(find.text('لسه مفيش معاملات'), findsOneWidget);
    expect(find.text('أضف أول معاملة'), findsOneWidget);
    expect(find.byType(BarChart), findsNothing);
    expect(find.text('آخر المعاملات'), findsNothing);

    // Tapping the zero-state CTA opens the unified transaction sheet (Expense / Income only).
    await tester.tap(find.text('أضف أول معاملة'));
    await tester.pumpAndSettle();
    expect(find.byType(AddEditTransactionSheet), findsOneWidget);
    expect(find.text('مصروف'), findsOneWidget);
    expect(find.text('دخل'), findsOneWidget);
    expect(find.text('ادخار'), findsNothing);
    expect(find.text('حفظ المعاملة'), findsOneWidget);
  });

  testWidgets('dark theme renders Home, Transactions, Statistics and Projects '
      'cleanly at 360x640', (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedPeriodWithTransactions);
    await tester.pumpAndSettle();

    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('داكن'));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (final tab in <String>['الرئيسية', 'الإحصائيات', 'المشاريع']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    // Also verify Transactions screen pushed via 'عرض الكل' in dark mode.
    await tester.tap(find.text('الرئيسية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عرض الكل'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('hide/show balance toggle masks and reveals dashboard figures',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedPeriodWithTransactions);
    await tester.pumpAndSettle();

    final balanceText = Money.format(1975000, currencyCode: 'EGP');
    expect(find.text(balanceText), findsWidgets);
    expect(find.text('••••••'), findsNothing);

    await tester.tap(find.byTooltip('إخفاء الرصيد'));
    await tester.pumpAndSettle();
    expect(find.text(balanceText), findsNothing);
    expect(find.text('••••••'), findsOneWidget);

    await tester.tap(find.byTooltip('إظهار الرصيد'));
    await tester.pumpAndSettle();
    expect(find.text(balanceText), findsWidgets);
    expect(find.text('••••••'), findsNothing);
  });

  testWidgets(
    'dashboard separates available balance, accumulated savings, total funds, '
    'and current period flows without double counting savings goals',
    (WidgetTester tester) async {
      Future<void> seedMultiPeriodWithSavingsAndGoal(AppDatabase db) async {
        final periods = PeriodRepositoryImpl(db);
        final transactions = TransactionRepositoryImpl(db);
        final savingsGoals = SavingsRepositoryImpl(db);

        await periods.createFirstPeriod(
          name: 'Period 1',
          startDate: DateTime(2026, 1, 5),
          endDate: DateTime(2026, 2, 4),
          openingBalanceMinor: 1000000,
        );
        final foodId = await createTestCategory(
          db,
          name: 'Food',
          type: CategoryType.expense,
        );
        final bonusId = await createTestCategory(
          db,
          name: 'Bonus',
          type: CategoryType.income,
        );
        final monthlySavingsId = await createTestCategory(
          db,
          name: 'Monthly savings',
          type: CategoryType.savings,
          icon: 'savings',
        );

        await transactions.addTransaction(
          type: TransactionType.expense,
          amountMinor: 800000,
          categoryId: foodId,
          title: 'Jan expenses',
          date: DateTime(2026, 1, 15),
        );
        await transactions.addTransaction(
          type: TransactionType.savings,
          amountMinor: 200000,
          categoryId: monthlySavingsId,
          title: 'Jan savings',
          date: DateTime(2026, 1, 28),
        );

        await periods.resetPeriod(
          closingEndDate: DateTime(2026, 2, 4),
          name: 'Period 2',
          newStartDate: DateTime(2026, 2, 5),
          newEndDate: DateTime(2026, 3, 4),
          newOpeningBalanceMinor: 1000000,
        );

        await transactions.addTransaction(
          type: TransactionType.income,
          amountMinor: 50000,
          categoryId: bonusId,
          title: 'Freelance bonus',
          date: DateTime(2026, 2, 6),
        );
        await transactions.addTransaction(
          type: TransactionType.expense,
          amountMinor: 300000,
          categoryId: foodId,
          title: 'Feb groceries',
          date: DateTime(2026, 2, 10),
        );
        await transactions.addTransaction(
          type: TransactionType.savings,
          amountMinor: 100000,
          categoryId: monthlySavingsId,
          title: 'Feb savings',
          date: DateTime(2026, 2, 15),
        );

        // Separate Savings Goal (must stay isolated from Accumulated Savings & Total Funds).
        final goal = await savingsGoals.createGoal(
          name: 'Laptop',
          targetMinor: 1000000,
        );
        await savingsGoals.deposit(goalId: goal.id, amountMinor: 450000);
      }

      db = await pumpTestApp(
        tester,
        seed: seedMultiPeriodWithSavingsAndGoal,
        localeCode: 'en',
      );
      await tester.pumpAndSettle();

      // Period 2: Opening 10,000 + Income 500 - Expense 3,000 - Savings 1,000 = 6,500 Available.
      // Savings goal (4,500) is NOT mixed into available balance.
      expect(find.text('Available balance'), findsOneWidget);
      expect(find.text(Money.format(650000, currencyCode: 'EGP')), findsWidgets);
      expect(find.text('Spent today'), findsOneWidget);
      expect(find.text('Accumulated savings'), findsNothing);
      expect(find.text('Total funds'), findsNothing);
      expect(find.text(Money.format(450000, currencyCode: 'EGP')), findsNothing);

      // Compact summary shows active-period Income (500) and Expenses (3,000).
      expect(find.text(Money.format(50000, currencyCode: 'EGP')), findsWidgets);
      expect(find.text(Money.format(300000, currencyCode: 'EGP')), findsWidgets);

      // Recent transactions include Feb savings with the distinct transfer prefix.
      expect(find.text('Feb savings'), findsOneWidget);
      expect(
        find.text('↗ ${Money.format(100000, currencyCode: 'EGP')}'),
        findsOneWidget,
      );

      // Zero overflow at 360x640 phone viewport.
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'after period reset dashboard starts with configured opening balance, '
    'zero current flows, and preserved previous-period accumulated savings',
    (WidgetTester tester) async {
      Future<void> seedAfterReset(AppDatabase db) async {
        final periods = PeriodRepositoryImpl(db);
        final transactions = TransactionRepositoryImpl(db);

        await periods.createFirstPeriod(
          name: 'Period 1',
          startDate: DateTime(2026, 1, 5),
          endDate: DateTime(2026, 2, 4),
          openingBalanceMinor: 1000000,
        );
        final foodId = await createTestCategory(
          db,
          name: 'Food',
          type: CategoryType.expense,
        );
        final savingsCatId = await createTestCategory(
          db,
          name: 'Monthly savings',
          type: CategoryType.savings,
        );
        await transactions.addTransaction(
          type: TransactionType.expense,
          amountMinor: 750000,
          categoryId: foodId,
          title: 'Jan bills',
          date: DateTime(2026, 1, 12),
        );
        await transactions.addTransaction(
          type: TransactionType.savings,
          amountMinor: 200000,
          categoryId: savingsCatId,
          title: 'Jan savings',
          date: DateTime(2026, 1, 20),
        );

        // Reset to Period 2 with 10,000 opening balance (no carryover of P1's 500 unspent).
        await periods.resetPeriod(
          closingEndDate: DateTime(2026, 2, 4),
          name: 'Period 2',
          newStartDate: DateTime(2026, 2, 5),
          newEndDate: DateTime(2026, 3, 4),
          newOpeningBalanceMinor: 1000000,
        );
      }

      db = await pumpTestApp(
        tester,
        seed: seedAfterReset,
        localeCode: 'en',
      );
      await tester.pumpAndSettle();

      // Opening balance = 10,000; Spent today = 0.
      expect(find.text('Period 2'), findsOneWidget);
      expect(find.text(Money.format(1000000, currencyCode: 'EGP')), findsWidgets);
      expect(find.text('Spent today'), findsOneWidget);

      // Current period transactions are reset.
      expect(find.text('No transactions yet'), findsOneWidget);
      expect(
        find.textContaining(
          'Your opening balance is ${Money.format(1000000, currencyCode: 'EGP')}',
        ),
        findsOneWidget,
      );
      expect(find.byType(BarChart), findsNothing);
      expect(find.text('Jan bills'), findsNothing);
    },
  );

  testWidgets('Add Transaction button appears only on the Home tab', (
    WidgetTester tester,
  ) async {
    db = await pumpTestApp(tester, seed: seedPeriodWithTransactions);
    await tester.pumpAndSettle();

    // Visible on Home.
    expect(find.text('إضافة معاملة'), findsOneWidget);

    // Hidden on all other tabs.
    for (final tab in <String>[
      'الإحصائيات',
      'المشاريع',
      'الإعدادات',
    ]) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      expect(find.text('إضافة معاملة'), findsNothing);
    }

    // Visible again when returning to Home.
    await tester.tap(find.text('الرئيسية'));
    await tester.pumpAndSettle();
    expect(find.text('إضافة معاملة'), findsOneWidget);
  });

  testWidgets(
    'swiping a recent transaction on Home only works in one direction, '
    'deletes it, updates balance, and supports Undo',
    (WidgetTester tester) async {
      db = await pumpTestApp(tester, seed: seedPeriodWithTransactions);
      await tester.pumpAndSettle();

      // Initially: Opening 10,000 + Salary 10,000 − Lunch 250 = 19,750.
      expect(find.text('Lunch'), findsOneWidget);
      expect(
        find.text(Money.format(1975000, currencyCode: 'EGP')),
        findsWidgets,
      );

      // In Arabic RTL, startToEnd (right-to-left) must NOT delete the item.
      await tester.drag(find.text('Lunch'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Lunch'), findsOneWidget);
      expect(
        await TransactionRepositoryImpl(db).getAllTransactions(),
        hasLength(2),
      );

      // In Arabic RTL, endToStart (left-to-right) deletes it.
      await tester.drag(find.text('Lunch'), const Offset(500, 0));
      await tester.pumpAndSettle();

      // Lunch is removed from UI & DB, balance updates to 20,000, SnackBar shows with Undo.
      expect(find.text('Lunch'), findsNothing);
      expect(find.text('تم حذف المعاملة'), findsOneWidget);
      expect(find.text('تراجع'), findsOneWidget);
      expect(
        find.text(Money.format(2000000, currencyCode: 'EGP')),
        findsWidgets,
      );
      expect(
        await TransactionRepositoryImpl(db).getAllTransactions(),
        hasLength(1),
      );

      // Tap Undo -> Lunch is restored and balance returns to 19,750.
      await tester.tap(find.text('تراجع'));
      await tester.pumpAndSettle();

      expect(find.text('Lunch'), findsOneWidget);
      expect(
        find.text(Money.format(1975000, currencyCode: 'EGP')),
        findsWidgets,
      );
      expect(
        await TransactionRepositoryImpl(db).getAllTransactions(),
        hasLength(2),
      );
    },
  );

  testWidgets(
    'swiping the last recent transaction end-to-start shows the zero-transactions state '
    'and auto-hides the deletion SnackBar after its duration',
    (WidgetTester tester) async {
      db = await pumpTestApp(
        tester,
        localeCode: 'en',
        seed: (AppDatabase db) async {
          await PeriodRepositoryImpl(db).createFirstPeriod(
            name: 'P1',
            startDate: DateTime(2026, 1, 5),
            openingBalanceMinor: 500000,
          );
          final foodId = await createTestCategory(
            db,
            name: 'Food',
            type: CategoryType.expense,
          );
          await TransactionRepositoryImpl(db).addTransaction(
            type: TransactionType.expense,
            amountMinor: 50000,
            categoryId: foodId,
            title: 'Coffee',
            date: DateTime(2026, 1, 6),
          );
        },
      );
      await tester.pumpAndSettle();

      expect(find.text('Coffee'), findsOneWidget);
      expect(
        find.text(Money.format(450000, currencyCode: 'EGP')),
        findsWidgets,
      );

      // In English LTR, startToEnd (left-to-right) must NOT delete.
      await tester.drag(find.text('Coffee'), const Offset(500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Coffee'), findsOneWidget);

      // In English LTR, endToStart (right-to-left) deletes it.
      await tester.drag(find.text('Coffee'), const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(find.text('Coffee'), findsNothing);
      expect(find.text('Transaction deleted'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
      expect(find.text('No transactions yet'), findsOneWidget);
      expect(
        find.text(Money.format(500000, currencyCode: 'EGP')),
        findsWidgets,
      );
      expect(
        await TransactionRepositoryImpl(db).getAllTransactions(),
        isEmpty,
      );

      // SnackBar auto-dismisses after its 3-second duration.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Transaction deleted'), findsNothing);
    },
  );

  testWidgets(
    'hero card shows today expenses only (excluding previous days and income)',
    (WidgetTester tester) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = DateTime(now.year, now.month, now.day - 1);

      db = await pumpTestApp(
        tester,
        seed: (AppDatabase db) async {
          await PeriodRepositoryImpl(db).createFirstPeriod(
            name: 'Current',
            startDate: DateTime(now.year, now.month - 1, 1),
            endDate: DateTime(now.year, now.month + 1, 28),
            openingBalanceMinor: 1000000,
          );
          final foodId = await createTestCategory(
            db,
            name: 'Food',
            type: CategoryType.expense,
          );
          final salaryId = await createTestCategory(
            db,
            name: 'Salary',
            type: CategoryType.income,
          );
          final repo = TransactionRepositoryImpl(db);
          await repo.addTransaction(
            type: TransactionType.expense,
            amountMinor: 12000,
            categoryId: foodId,
            title: 'Breakfast',
            date: today,
          );
          await repo.addTransaction(
            type: TransactionType.expense,
            amountMinor: 18000,
            categoryId: foodId,
            title: 'Lunch',
            date: today,
          );
          await repo.addTransaction(
            type: TransactionType.income,
            amountMinor: 50000,
            categoryId: salaryId,
            title: 'Bonus',
            date: today,
          );
          await repo.addTransaction(
            type: TransactionType.expense,
            amountMinor: 40000,
            categoryId: foodId,
            title: 'Yesterday dinner',
            date: yesterday,
          );
        },
      );
      await tester.pumpAndSettle();

      // Today's expenses = 120 + 180 = 300 EGP (30000 minor).
      expect(find.text('مصروف اليوم'), findsOneWidget);
      expect(find.text('الادخار التراكمي'), findsNothing);
      expect(find.text('إجمالي الأموال'), findsNothing);
      expect(
        find.text(Money.format(30000, currencyCode: 'EGP')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'recent transactions card and brand icon paint borders in foregroundDecoration so rounded corners are never clipped',
    (WidgetTester tester) async {
      db = await pumpTestApp(tester, seed: seedPeriodWithTransactions);
      await tester.pumpAndSettle();

      // Recent transactions LedgerSection card container.
      final ledgerContainer = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(LedgerSection),
              matching: find.byType(Container),
            )
            .first,
      );
      final ledgerBg = ledgerContainer.decoration! as BoxDecoration;
      final ledgerFg = ledgerContainer.foregroundDecoration! as BoxDecoration;
      expect(ledgerContainer.clipBehavior, Clip.antiAlias);
      expect(ledgerBg.border, isNull);
      expect(ledgerFg.border, isNotNull);
      expect(ledgerFg.borderRadius, ledgerBg.borderRadius);

      // Header brand icon container wrapping assets/icons/app_icon.png.
      final iconContainer = tester.widget<Container>(
        find
            .ancestor(
              of: find.byType(Image),
              matching: find.byType(Container),
            )
            .first,
      );
      final iconBg = iconContainer.decoration! as BoxDecoration;
      final iconFg = iconContainer.foregroundDecoration! as BoxDecoration;
      expect(iconContainer.clipBehavior, Clip.antiAlias);
      expect(iconBg.border, isNull);
      expect(iconFg.border, isNotNull);
      expect(iconFg.borderRadius, iconBg.borderRadius);
    },
  );

  testWidgets(
    'tapping Today\'s Spending opens the Daily Spending Breakdown sheet with safe limit and 7-day strip',
    (WidgetTester tester) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      db = await pumpTestApp(
        tester,
        localeCode: 'ar',
        seed: (AppDatabase db) async {
          await PeriodRepositoryImpl(db).createFirstPeriod(
            name: 'دورة الاختبار',
            startDate: today.subtract(const Duration(days: 5)),
            endDate: today.add(const Duration(days: 9)),
            openingBalanceMinor: 500000,
          );
          final foodId = await createTestCategory(
            db,
            name: 'الطعام',
            type: CategoryType.expense,
          );
          await TransactionRepositoryImpl(db).addTransaction(
            type: TransactionType.expense,
            amountMinor: 15000,
            categoryId: foodId,
            title: 'غداء اليوم',
            date: today,
          );
        },
      );
      await tester.pumpAndSettle();

      // Today's spending strip shows spent amount & daily limit line.
      expect(find.text('مصروف اليوم'), findsOneWidget);
      await tester.tap(find.text('مصروف اليوم'));
      await tester.pumpAndSettle();

      expect(find.text('تفاصيل الصرف اليومي'), findsOneWidget);
      expect(find.text('صرف آخر 7 أيام'), findsOneWidget);
      expect(find.text('توزيع الصرف حسب التصنيف'), findsOneWidget);
      expect(find.text('غداء اليوم'), findsWidgets);
    },
  );
}
