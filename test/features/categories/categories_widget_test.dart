import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/data/database/app_database.dart';
import 'package:personal_expense_tracker/data/repositories/period_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/transaction_repository_impl.dart';
import 'package:personal_expense_tracker/domain/entities/category.dart';
import 'package:personal_expense_tracker/domain/entities/transaction.dart';

import '../../test_helpers.dart';

/// Settings -> Categories integration tests:
/// - Settings groups management screens under 'الإدارة والتنظيم' with a live
///   summary of expense & income categories.
/// - CategoriesPage unifies saved DB categories with the quick-pick presets
///   shown on Add Transaction and Add Recurring, and hides the legacy Savings
///   section unless legacy savings categories exist.
/// - Deleting a category whose transactions have nowhere to go guides the
///   user to create a replacement first.
void main() {
  late AppDatabase db;

  Future<void> openCategoriesPage(WidgetTester tester) async {
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('التصنيفات'));
    await tester.pumpAndSettle();
  }

  Future<void> openPaymentMethodsPage(WidgetTester tester) async {
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('طرق الدفع').last);
    await tester.pumpAndSettle();
  }

  tearDown(() async {
    try {
      await tearDownTestApp(db);
    } catch (_) {
      // The app may not have pumped; nothing to tear down.
    }
  });

  testWidgets(
    'settings shows management header and categories page unifies presets',
    (WidgetTester tester) async {
      db = await pumpTestApp(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('الإعدادات'));
      await tester.pumpAndSettle();
      expect(find.text('الإدارة والتنظيم'), findsOneWidget);
      expect(find.text('التصنيفات'), findsOneWidget);
      expect(find.text('7 مصروف · 5 دخل'), findsOneWidget);

      await tester.tap(find.text('التصنيفات'));
      await tester.pumpAndSettle();

      // Unified presets appear immediately; legacy savings section is hidden.
      expect(find.text('تصنيفات المصروفات'), findsOneWidget);
      expect(find.text('الطعام'), findsOneWidget);
      expect(find.text('جاهز'), findsWidgets);
      expect(find.text('تصنيفات الادخار'), findsNothing);

      // Adding a new expense category opens the form dialog.
      await tester.tap(find.text('إضافة').first);
      await tester.pumpAndSettle();
      expect(find.text('تصنيف جديد'), findsWidgets);
      expect(find.text('الاسم'), findsOneWidget);
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();

      // Deleting a preset hides it and offers restoring hidden presets.
      final foodTile = find.ancestor(
        of: find.text('الطعام'),
        matching: find.byType(ListTile),
      );
      await tester.tap(
        find.descendant(of: foodTile, matching: find.byTooltip('حذف')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
      await tester.pumpAndSettle();

      expect(find.text('الطعام'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('استعادة التصنيفات الجاهزة (1)'),
        200,
      );
      expect(find.text('استعادة التصنيفات الجاهزة (1)'), findsOneWidget);

      // Restoring brings the preset back.
      await tester.tap(find.text('استعادة التصنيفات الجاهزة (1)'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('الطعام'), -200);
      expect(find.text('الطعام'), findsOneWidget);
    },
  );

  testWidgets('payment methods empty state invites creating the first one', (
    WidgetTester tester,
  ) async {
    db = await pumpTestApp(tester);
    await tester.pumpAndSettle();

    await openPaymentMethodsPage(tester);
    expect(find.text('لا توجد طرق دفع بعد'), findsOneWidget);
    expect(find.textContaining('أضف أول طريقة دفع'), findsOneWidget);
    expect(find.text('طريقة دفع جديدة'), findsOneWidget);

    await tester.tap(find.text('طريقة دفع جديدة'));
    await tester.pumpAndSettle();
    expect(find.text('طريقة دفع جديدة'), findsWidgets);
    expect(find.text('الاسم'), findsOneWidget);
  });

  testWidgets(
    'deleting a used category with no replacement offers to create one',
    (WidgetTester tester) async {
      Future<void> seedUsedCategory(AppDatabase db) async {
        await PeriodRepositoryImpl(db).createFirstPeriod(
          name: 'P1',
          startDate: DateTime(2026, 1, 5),
          openingBalanceMinor: 0,
        );
        final foodId = await createTestCategory(
          db,
          name: 'Food',
          type: CategoryType.expense,
        );
        await TransactionRepositoryImpl(db).addTransaction(
          type: TransactionType.expense,
          amountMinor: 10000,
          categoryId: foodId,
          title: 'Lunch',
          date: DateTime(2026, 1, 10),
        );
      }

      db = await pumpTestApp(tester, seed: seedUsedCategory);
      await tester.pumpAndSettle();

      await openCategoriesPage(tester);
      expect(find.text('Food'), findsOneWidget);

      final foodTile = find.ancestor(
        of: find.text('Food'),
        matching: find.byType(ListTile),
      );
      await tester.tap(
        find.descendant(of: foodTile, matching: find.byTooltip('حذف')),
      );
      await tester.pumpAndSettle();
      // Blocked with guidance, not a silent failure: the dialog says
      // to create a replacement first and offers to do it.
      expect(find.textContaining('مفيش تصنيف تاني'), findsOneWidget);
      expect(find.text('تصنيف جديد'), findsOneWidget);

      await tester.tap(find.text('تصنيف جديد'));
      await tester.pumpAndSettle();
      // The category form opens for the same (expense) type.
      expect(find.text('الاسم'), findsOneWidget);

      // Nothing was deleted: the category and its transaction survive.
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(find.text('Food'), findsOneWidget);
      final categories = await db.select(db.categories).get();
      expect(categories, hasLength(1));
      expect((await db.select(db.transactions).get()), hasLength(1));
    },
  );
}
