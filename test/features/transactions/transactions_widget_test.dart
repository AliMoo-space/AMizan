import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/app.dart';
import 'package:amizan/core/theme/app_theme.dart';
import 'package:amizan/core/utils/money.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/data/repositories/category_repository_impl.dart';
import 'package:amizan/data/repositories/period_repository_impl.dart';
import 'package:amizan/data/repositories/transaction_repository_impl.dart';
import 'package:amizan/domain/entities/category.dart';
import 'package:amizan/domain/entities/transaction.dart';
import 'package:amizan/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:amizan/features/transactions/presentation/widgets/add_edit_transaction_sheet.dart';
import 'package:amizan/features/transactions/presentation/widgets/transaction_tile.dart';

import '../../test_helpers.dart';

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
      icon: 'restaurant',
    );
    final salaryId = await createTestCategory(
      db,
      name: 'Salary',
      type: CategoryType.income,
      icon: 'work',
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
      description: 'Office lunch',
      notes: 'Paid cash',
    );
  }

  Future<void> seedPeriodOnly(AppDatabase db) async {
    final periods = PeriodRepositoryImpl(db);
    await periods.createFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    await createTestCategory(
      db,
      name: 'Food',
      type: CategoryType.expense,
      icon: 'restaurant',
    );
    await createTestCategory(
      db,
      name: 'Salary',
      type: CategoryType.income,
      icon: 'work',
    );
  }

  Future<void> seedBarePeriod(AppDatabase db) async {
    final periods = PeriodRepositoryImpl(db);
    await periods.createFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
  }

  tearDown(() async {
    try {
      await tearDownTestApp(db);
    } catch (_) {
      // The app may not have pumped; nothing to tear down.
    }
  });

  testWidgets('dashboard shows real totals and recent transactions',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedPeriodWithTransactions);
    await tester.pumpAndSettle();

    expect(find.text('الرصيد المتاح'), findsOneWidget);
    expect(find.text('P1'), findsOneWidget);
    expect(find.text('إضافة معاملة'), findsOneWidget);
    expect(find.text('إضافة مصروف'), findsNothing);
    expect(find.text('إضافة دخل'), findsNothing);
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Salary'), findsWidgets);
  });

  testWidgets('transactions screen opens via View All, groups by date, and filters by type and quick chips',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedPeriodWithTransactions);
    await tester.pumpAndSettle();

    await tester.tap(find.text('عرض الكل'));
    await tester.pumpAndSettle();
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Salary'), findsWidgets);

    await tester.tap(find.text('دخل'));
    await tester.pumpAndSettle();
    expect(find.text('Salary'), findsWidgets);
    expect(find.text('Lunch'), findsNothing);

    // Switch back to All and open Filter Sheet to filter by category.
    await tester.tap(find.text('الكل'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تصفية'));
    await tester.pumpAndSettle();
    expect(find.text('تصفية المعاملات'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Food'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تطبيق الفلاتر'));
    await tester.pumpAndSettle();
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Salary'), findsNothing);
  });

  testWidgets(
    'add flow validates amount/category and saves expense in 5 steps '
    'defaulting empty title to category name',
    (WidgetTester tester) async {
      db = await pumpTestApp(tester, seed: seedPeriodOnly);
      await tester.pumpAndSettle();

      // Open modal from central FAB without leaving Home.
      await tester.tap(find.text('إضافة معاملة'));
      await tester.pumpAndSettle();
      expect(find.byType(AddEditTransactionSheet), findsOneWidget);

      // Saving with empty amount & no category shows both errors and keeps modal open.
      await tester.tap(find.text('حفظ المعاملة'));
      await tester.pumpAndSettle();
      expect(find.text('المبلغ غير صحيح'), findsOneWidget);
      expect(find.text('اختر تصنيفًا'), findsOneWidget);
      expect(find.byType(AddEditTransactionSheet), findsOneWidget);

      // Enter amount using Arabic digits (normalized to Western 250) and pick Food.
      final amountField = find
          .descendant(
            of: find.byType(AddEditTransactionSheet),
            matching: find.byType(EditableText),
          )
          .first;
      await tester.enterText(amountField, '٢٥٠');
      await tester.pumpAndSettle();
      expect(find.text('250'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AddEditTransactionSheet),
          matching: find.text('Food'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('حفظ المعاملة'));
      await tester.pumpAndSettle();

      expect(find.byType(AddEditTransactionSheet), findsNothing);
      expect(find.text('تم حفظ المعاملة'), findsOneWidget);
      // Title defaulted to the selected category name ('Food').
      final saved = await TransactionRepositoryImpl(db).getAllTransactions();
      expect(saved, hasLength(1));
      expect(saved.first.title, 'Food');
      expect(saved.first.amountMinor, 25000);
      expect(saved.first.type, TransactionType.expense);
    },
  );

  testWidgets('switching to income switches categories and saves income',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedPeriodOnly);
    await tester.pumpAndSettle();

    await tester.tap(find.text('إضافة معاملة'));
    await tester.pumpAndSettle();

    // Expense shows Food, not Salary.
    expect(
      find.descendant(
        of: find.byType(AddEditTransactionSheet),
        matching: find.text('Food'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(AddEditTransactionSheet),
        matching: find.text('Salary'),
      ),
      findsNothing,
    );

    // Switch to Income: shows Salary, not Food.
    await tester.tap(
      find.descendant(
        of: find.byType(AddEditTransactionSheet),
        matching: find.text('دخل'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(AddEditTransactionSheet),
        matching: find.text('Salary'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(AddEditTransactionSheet),
        matching: find.text('Food'),
      ),
      findsNothing,
    );

    final amountField = find
        .descendant(
          of: find.byType(AddEditTransactionSheet),
          matching: find.byType(EditableText),
        )
        .first;
    await tester.enterText(amountField, '5000');
    await tester.tap(
      find.descendant(
        of: find.byType(AddEditTransactionSheet),
        matching: find.text('Salary'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('حفظ المعاملة'));
    await tester.pumpAndSettle();

    final saved = await TransactionRepositoryImpl(db).getAllTransactions();
    expect(saved, hasLength(1));
    expect(saved.first.type, TransactionType.income);
    expect(saved.first.amountMinor, 500000);
    expect(saved.first.title, 'Salary');
  });

  testWidgets('edit flow pre-fills existing transaction data and updates it',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedPeriodWithTransactions);
    await tester.pumpAndSettle();

    // Tap Lunch on Home -> opens TransactionDetailsPage.
    await tester.tap(find.text('Lunch'));
    await tester.pumpAndSettle();

    // Tap Edit icon -> opens AddEditTransactionSheet pre-filled.
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();

    expect(find.byType(AddEditTransactionSheet), findsOneWidget);
    expect(find.text('تعديل المعاملة'), findsOneWidget);
    expect(find.text('250'), findsOneWidget);
    expect(find.text('Lunch'), findsWidgets);
    expect(find.text('Office lunch'), findsWidgets);
    expect(find.text('Paid cash'), findsWidgets);

    // Update amount and title.
    final fields = find.descendant(
      of: find.byType(AddEditTransactionSheet),
      matching: find.byType(EditableText),
    );
    await tester.enterText(fields.at(0), '320');
    await tester.enterText(fields.at(1), 'Team lunch');
    await tester.pumpAndSettle();

    await tester.tap(find.text('حفظ المعاملة'));
    await tester.pumpAndSettle();

    expect(find.byType(AddEditTransactionSheet), findsNothing);
    expect(find.text('تم تحديث المعاملة'), findsOneWidget);
    expect(find.text('Team lunch'), findsOneWidget);

    final all = await TransactionRepositoryImpl(db).getAllTransactions();
    final updated = all.firstWhere((t) => t.title == 'Team lunch');
    expect(updated.amountMinor, 32000);
  });

  testWidgets(
    'add sheet shows pinned categories, single new-category button, Other custom entry, '
    'and long-press delete',
    (WidgetTester tester) async {
      db = await pumpTestApp(tester, seed: seedBarePeriod);
      await tester.pumpAndSettle();

      // Verify zero categories exist in DB initially.
      expect(await CategoryRepositoryImpl(db).getAllCategories(), isEmpty);

      await tester.tap(find.text('إضافة معاملة'));
      await tester.pumpAndSettle();

      // Still zero categories in DB just from opening the sheet.
      expect(await CategoryRepositoryImpl(db).getAllCategories(), isEmpty);

      // Single add-category button only (no duplicate suggested categories button).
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

      // Tap "أخرى" -> inline item input appears right on screen.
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
      final savedCats = await CategoryRepositoryImpl(db).getAllCategories();
      expect(savedCats.map((c) => c.name), <String>['أخرى']);

      // Reopen sheet: deleted pinned category ("المواصلات") stays removed,
      // and switching to Income shows pinned income categories + "أخرى".
      await tester.tap(find.text('إضافة معاملة'));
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
      expect(
        find.descendant(
          of: find.byType(AddEditTransactionSheet),
          matching: find.text('أخرى'),
        ),
        findsOneWidget,
      );

      // Selecting a pinned income category ("الراتب") and saving persists it.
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
      expect(allTx.any((t) => t.title == 'الراتب' && t.amountMinor == 500000),
          isTrue);
    },
  );

  testWidgets('long-pressing a saved category in Add sheet deletes it from DB',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedPeriodOnly);
    await tester.pumpAndSettle();

    await tester.tap(find.text('إضافة معاملة'));
    await tester.pumpAndSettle();
    expect(find.text('Food'), findsOneWidget);

    await tester.longPress(find.text('Food'));
    await tester.pumpAndSettle();
    expect(find.text('حذف التصنيف؟'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
    await tester.pumpAndSettle();

    expect(find.text('Food'), findsNothing);
    final remaining = await CategoryRepositoryImpl(db).getAllCategories();
    expect(remaining.any((c) => c.name == 'Food'), isFalse);
  });

  testWidgets('save failure retains user inputs and shows error inline',
      (WidgetTester tester) async {
    // Period starts in 2030, so today's date (2026) has no covering period.
    Future<void> seedFuturePeriod(AppDatabase db) async {
      await PeriodRepositoryImpl(db).createFirstPeriod(
        name: 'Future Period',
        startDate: DateTime(2030, 1, 1),
        openingBalanceMinor: 0,
      );
      await createTestCategory(
        db,
        name: 'Food',
        type: CategoryType.expense,
      );
    }

    db = await pumpTestApp(tester, seed: seedFuturePeriod);
    await tester.pumpAndSettle();

    await tester.tap(find.text('إضافة معاملة'));
    await tester.pumpAndSettle();

    // Expand Additional Details and fill title + amount.
    await tester.tap(find.text('تفاصيل إضافية'));
    await tester.pumpAndSettle();

    final fields = find.descendant(
      of: find.byType(AddEditTransactionSheet),
      matching: find.byType(EditableText),
    );
    await tester.enterText(fields.at(0), '95');
    await tester.enterText(fields.at(1), 'Coffee shop');
    await tester.tap(
      find.descendant(
        of: find.byType(AddEditTransactionSheet),
        matching: find.text('Food'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('حفظ المعاملة'));
    await tester.pumpAndSettle();

    // Sheet remains open, error shown, inputs preserved.
    expect(find.byType(AddEditTransactionSheet), findsOneWidget);
    expect(find.text('لا توجد دورة مالية تغطي هذا التاريخ'), findsOneWidget);
    expect(find.text('95'), findsOneWidget);
    expect(find.text('Coffee shop'), findsOneWidget);
  });

  testWidgets(
      'categories page shows unified preset sections with '
      'create actions', (WidgetTester tester) async {
    db = await pumpTestApp(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('التصنيفات'));
    await tester.pumpAndSettle();
    expect(find.text('تصنيفات المصروفات'), findsOneWidget);
    expect(find.text('الطعام'), findsOneWidget);
    expect(find.text('تصنيفات الادخار'), findsNothing);

    await tester.tap(find.text('إضافة').first);
    await tester.pumpAndSettle();
    expect(find.text('تصنيف جديد'), findsWidgets);
    expect(find.text('الاسم'), findsOneWidget);
  });

  testWidgets('add flow creates a category inline when none exists',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedBarePeriod);
    await tester.pumpAndSettle();

    await tester.tap(find.text('إضافة معاملة'));
    await tester.pumpAndSettle();
    expect(find.byType(AddEditTransactionSheet), findsOneWidget);

    // Expand Additional Details to enter custom title.
    await tester.tap(find.text('تفاصيل إضافية'));
    await tester.pumpAndSettle();

    final fields = find.descendant(
      of: find.byType(AddEditTransactionSheet),
      matching: find.byType(EditableText),
    );
    await tester.enterText(fields.at(0), '250');
    await tester.enterText(fields.at(1), 'Test lunch');

    await tester.tap(find.text('تصنيف جديد'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).last, 'Food');
    await tester.tap(find.widgetWithText(FilledButton, 'حفظ').last);
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(AddEditTransactionSheet),
        matching: find.text('Food'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('حفظ المعاملة'));
    await tester.pumpAndSettle();
    expect(find.text('تم حفظ المعاملة'), findsOneWidget);
    expect(find.text('Test lunch'), findsOneWidget);
  });

  testWidgets(
      'add flow creates a payment method inline under additional details',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedPeriodOnly);
    await tester.pumpAndSettle();

    await tester.tap(find.text('إضافة معاملة'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('تفاصيل إضافية'));
    await tester.pumpAndSettle();

    final fields = find.descendant(
      of: find.byType(AddEditTransactionSheet),
      matching: find.byType(EditableText),
    );
    await tester.enterText(fields.at(0), '250');
    await tester.enterText(fields.at(1), 'Test lunch');
    await tester.tap(
      find.descendant(
        of: find.byType(AddEditTransactionSheet),
        matching: find.text('Food'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('إضافة'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).last, 'Cash');
    await tester.tap(find.widgetWithText(FilledButton, 'حفظ').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceChip, 'Cash'), findsOneWidget);

    await tester.tap(find.text('حفظ المعاملة'));
    await tester.pumpAndSettle();
    expect(find.text('تم حفظ المعاملة'), findsOneWidget);
    expect(find.text('Test lunch'), findsOneWidget);
  });

  testWidgets(
      'modal bottom sheet does not overflow on a 360x640 phone screen '
      'in Arabic RTL', (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedPeriodOnly);
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpAndSettle();

    await tester.tap(find.text('إضافة معاملة'));
    await tester.pumpAndSettle();
    expect(find.byType(AddEditTransactionSheet), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Scroll to and expand additional details on small screen; verify no overflow.
    await tester.ensureVisible(find.text('تفاصيل إضافية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تفاصيل إضافية'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'modal bottom sheet does not overflow on a 360x640 phone screen '
      'in English LTR', (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedPeriodOnly, localeCode: 'en');
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add transaction'));
    await tester.pumpAndSettle();
    expect(find.byType(AddEditTransactionSheet), findsOneWidget);
    expect(find.text('Save transaction'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Additional details'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Additional details'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'add transaction sheet shows only Expense and Income while period close '
    'automatically moves remaining positive balance into accumulated savings',
    (WidgetTester tester) async {
      Future<void> seedBudgetAndExpense(AppDatabase db) async {
        final periods = PeriodRepositoryImpl(db);
        await periods.createFirstPeriod(
          name: 'May Cycle',
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2027, 12, 31),
          openingBalanceMinor: 1000000,
        );
        final foodId = await createTestCategory(
          db,
          name: 'Food',
          type: CategoryType.expense,
          icon: 'restaurant',
        );
        await TransactionRepositoryImpl(db).addTransaction(
          type: TransactionType.expense,
          amountMinor: 800000,
          categoryId: foodId,
          title: 'Monthly living',
          date: DateTime(2026, 5, 10),
        );
      }

      db = await pumpTestApp(
        tester,
        seed: seedBudgetAndExpense,
        localeCode: 'en',
      );
      await tester.pumpAndSettle();

      // Before closing: Available = 2,000, Accumulated = 0, Total Funds = 2,000.
      expect(
          find.text(Money.format(200000, currencyCode: 'EGP')), findsWidgets);

      // Open Add Transaction modal: only Expense and Income options are offered.
      await tester.tap(find.text('Add transaction'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AddEditTransactionSheet),
          matching: find.text('Expense'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AddEditTransactionSheet),
          matching: find.text('Income'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AddEditTransactionSheet),
          matching: find.text('Savings'),
        ),
        findsNothing,
      );

      // Close modal.
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      // Closing May Cycle automatically transfers its 2,000 leftover into Accumulated Savings.
      await PeriodRepositoryImpl(db).resetPeriod(
        name: 'June Cycle',
        closingEndDate: DateTime(2026, 5, 31),
        newStartDate: DateTime(2026, 6, 1),
        newEndDate: DateTime(2026, 6, 30),
        newOpeningBalanceMinor: 500000,
      );
      expect(
        await PeriodRepositoryImpl(db).getAccumulatedSavingsMinor(),
        200000,
      );
      expect(await PeriodRepositoryImpl(db).getAvailableBalanceMinor(), 500000);
      expect(await PeriodRepositoryImpl(db).getTotalFundsMinor(), 700000);
    },
  );

  testWidgets(
    'transactions tab filters by savings and summary bar does not count '
    'savings as expense',
    (WidgetTester tester) async {
      Future<void> seedThreeTypes(AppDatabase db) async {
        final periods = PeriodRepositoryImpl(db);
        await periods.createFirstPeriod(
          name: 'P1',
          startDate: DateTime(2026, 1, 5),
          endDate: DateTime(2026, 2, 4),
          budgetMinor: 1000000,
        );
        final foodId = await createTestCategory(
          db,
          name: 'Food',
          type: CategoryType.expense,
        );
        final freelanceId = await createTestCategory(
          db,
          name: 'Freelance',
          type: CategoryType.income,
        );
        final savingsId = await createTestCategory(
          db,
          name: 'Monthly savings',
          type: CategoryType.savings,
          icon: 'savings',
        );
        final repo = TransactionRepositoryImpl(db);
        await repo.addTransaction(
          type: TransactionType.income,
          amountMinor: 50000,
          categoryId: freelanceId,
          title: 'Design gig',
          date: DateTime(2026, 1, 6),
        );
        await repo.addTransaction(
          type: TransactionType.expense,
          amountMinor: 800000,
          categoryId: foodId,
          title: 'Rent & food',
          date: DateTime(2026, 1, 8),
        );
        await repo.addTransaction(
          type: TransactionType.savings,
          amountMinor: 200000,
          categoryId: savingsId,
          title: 'Jan transfer',
          date: DateTime(2026, 1, 10),
        );
      }

      db = await pumpTestApp(tester, seed: seedThreeTypes, localeCode: 'en');
      await tester.pumpAndSettle();

      await tester.tap(find.text('View all'));
      await tester.pumpAndSettle();

      // Summary bar shows Income 500, Expenses 8,000 (NOT 10,000), Savings 2,000.
      expect(
          find.text(Money.format(50000, currencyCode: 'EGP')), findsOneWidget);
      expect(
          find.text(Money.format(800000, currencyCode: 'EGP')), findsOneWidget);
      expect(
          find.text(Money.format(200000, currencyCode: 'EGP')), findsOneWidget);
      expect(find.text('Design gig'), findsOneWidget);
      expect(find.text('Rent & food'), findsOneWidget);
      expect(find.text('Jan transfer'), findsOneWidget);

      // Tap Savings filter pill -> only Jan transfer remains visible.
      await tester.tap(find.text('Savings').first);
      await tester.pumpAndSettle();
      expect(find.text('Jan transfer'), findsOneWidget);
      expect(find.text('Rent & food'), findsNothing);
      expect(find.text('Design gig'), findsNothing);

      // Open details of the savings transaction.
      await tester.tap(find.text('Jan transfer'));
      await tester.pumpAndSettle();
      expect(
        find.text('↗ ${Money.format(200000, currencyCode: 'EGP')}'),
        findsOneWidget,
      );
      expect(find.text('Savings'), findsWidgets);

      // Verify zero overflow on 360x640 phone screen.
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'transactions day cards update immediately when switching from light to '
    'dark mode and back',
    (WidgetTester tester) async {
      db = await pumpTestApp(tester, seed: seedPeriodWithTransactions);
      await tester.pumpAndSettle();

      // Open Transactions screen via View All in light mode.
      await tester.tap(find.text('عرض الكل'));
      await tester.pumpAndSettle();

      Color dayCardColor() {
        final tileFinder = find.widgetWithText(TransactionTile, 'Lunch').last;
        final cardContainer = tester.widget<Container>(
          find.ancestor(of: tileFinder, matching: find.byType(Container)).first,
        );
        return (cardContainer.decoration! as BoxDecoration).color!;
      }

      expect(dayCardColor(), AppTheme.surface);

      // Switch to dark mode live and verify day card updates immediately.
      final ctx = tester.element(find.byType(ExpenseTrackerApp));
      await tester.runAsync(
        () => ctx.read<SettingsCubit>().setThemeMode(ThemeMode.dark),
      );
      await tester.pumpAndSettle();
      expect(dayCardColor(), AppTheme.surfaceDark);

      // Switch back to light mode and verify cards return to light surface.
      await tester.runAsync(
        () => ctx.read<SettingsCubit>().setThemeMode(ThemeMode.light),
      );
      await tester.pumpAndSettle();
      expect(dayCardColor(), AppTheme.surface);
    },
  );
}
