import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/data/database/app_database.dart';
import 'package:personal_expense_tracker/data/repositories/period_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/recurring_repository_impl.dart';
import 'package:personal_expense_tracker/domain/entities/category.dart';
import 'package:personal_expense_tracker/domain/entities/recurring_transaction.dart';

import '../../test_helpers.dart';

void main() {
  late AppDatabase db;

  Future<void> seedRule(AppDatabase db) async {
    final now = DateTime.now();
    final periods = PeriodRepositoryImpl(db);
    await periods.createFirstPeriod(
      name: 'P1',
      startDate: now.subtract(const Duration(days: 30)),
      openingBalanceMinor: 0,
    );
    final foodId = await createTestCategory(
      db,
      name: 'Food',
      type: CategoryType.expense,
    );
    final rules = RecurringRepositoryImpl(db);
    await rules.createRecurring(
      title: 'Rent',
      type: 'expense',
      amountMinor: 300000,
      categoryId: foodId,
      frequency: RecurrenceFrequency.monthly,
      startDate: now.subtract(const Duration(days: 10)),
    );
  }

  Future<void> openRecurringPage(WidgetTester tester) async {
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('المعاملات المتكررة'));
    await tester.pumpAndSettle();
  }

  testWidgets('recurring page shows summary, active count, and rule frequency',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedRule);
    addTearDown(() => tearDownTestApp(db));

    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    expect(find.text('1 نشطة'), findsOneWidget);

    await tester.tap(find.text('المعاملات المتكررة'));
    await tester.pumpAndSettle();

    expect(find.text('التقدير الشهري'), findsOneWidget);
    expect(find.text('1 نشطة'), findsOneWidget);
    expect(find.text('Rent'), findsOneWidget);
    expect(find.textContaining('شهري ·'), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
  });

  testWidgets('pausing a rule with the switch deactivates it and shows badge',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedRule);
    addTearDown(() => tearDownTestApp(db));

    await openRecurringPage(tester);

    final Switch switchWidget = tester.widget(find.byType(Switch));
    expect(switchWidget.value, isTrue);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    final Switch switchedOff = tester.widget(find.byType(Switch));
    expect(switchedOff.value, isFalse);
    expect(find.text('متوقفة'), findsOneWidget);
  });

  testWidgets('adding a rule via 1-tap category chip saves it',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedRule);
    addTearDown(() => tearDownTestApp(db));

    await openRecurringPage(tester);

    await tester.tap(find.byTooltip('معاملة متكررة جديدة'));
    await tester.pumpAndSettle();

    // First field is Amount, second field is optional Title.
    await tester.enterText(find.byType(TextFormField).at(0), '150');
    await tester.enterText(find.byType(TextFormField).at(1), 'Gym');

    // Pick category directly from the 1-tap category grid.
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('Gym'), findsOneWidget);
    expect(find.text('Rent'), findsOneWidget);
  });

  testWidgets('quick template in empty state pre-fills title and category',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester);
    addTearDown(() => tearDownTestApp(db));

    await openRecurringPage(tester);

    expect(find.text('ابدأ بسرعة'), findsOneWidget);
    await tester.tap(find.text('إيجار'));
    await tester.pumpAndSettle();

    // Only amount needs to be entered; title ('إيجار') and category are prefilled.
    await tester.enterText(find.byType(TextFormField).first, '4000');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('إيجار'), findsOneWidget);
  });

  testWidgets('deleting a recurring rule from edit screen removes it',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedRule);
    addTearDown(() => tearDownTestApp(db));

    await openRecurringPage(tester);
    expect(find.text('Rent'), findsOneWidget);

    await tester.tap(find.text('Rent'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('حذف'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
    await tester.pumpAndSettle();

    expect(find.text('Rent'), findsNothing);
    expect(find.text('لا توجد معاملات متكررة بعد'), findsOneWidget);
  });

  testWidgets('the form refuses to save without a category',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedRule);
    addTearDown(() => tearDownTestApp(db));

    await openRecurringPage(tester);

    await tester.tap(find.byTooltip('معاملة متكررة جديدة'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '150');
    await tester.enterText(find.byType(TextFormField).at(1), 'Gym');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    // Still on the form: the category validation error is shown.
    expect(find.text('اختر تصنيفًا'), findsOneWidget);
  });
}
