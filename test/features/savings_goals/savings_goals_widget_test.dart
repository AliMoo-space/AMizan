import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/data/repositories/savings_repository_impl.dart';

import '../../test_helpers.dart';

void main() {
  late AppDatabase db;

  Future<void> seedGoal(AppDatabase db) async {
    final goals = SavingsRepositoryImpl(db);
    final goal = await goals.createGoal(
      name: 'New laptop',
      targetMinor: 200000,
      icon: 'laptop',
    );
    await goals.deposit(goalId: goal.id, amountMinor: 50000);
  }

  Future<void> openGoalsPage(WidgetTester tester) async {
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أهداف الادخار'));
    await tester.pumpAndSettle();
  }

  testWidgets('goals page shows the goal with its progress',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedGoal);
    addTearDown(() => tearDownTestApp(db));

    await openGoalsPage(tester);

    expect(find.text('New laptop'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    // Total saved hero figure is shown (formatted amount, not asserted
    // literally because currency formatting is locale-dependent).
    expect(find.text('إجمالي المدخر'), findsOneWidget);
  });

  testWidgets('adding a goal from the dialog saves it',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester);
    addTearDown(() => tearDownTestApp(db));

    await openGoalsPage(tester);
    expect(find.text('لا توجد أهداف ادخار بعد'), findsOneWidget);

    await tester.tap(find.text('هدف ادخار جديد'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      'Holiday',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      '1000',
    );
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('Holiday'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
  });

  testWidgets('a deposit updates the goal and records a movement',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedGoal);
    addTearDown(() => tearDownTestApp(db));

    await openGoalsPage(tester);
    await tester.tap(find.text('New laptop'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('أضف مبلغًا'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      '100',
    );
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    // 50000 + 10000 = 60000 of 200000 -> 30%. Both movements (the
    // seeded deposit and the new one) are listed.
    expect(find.textContaining('30%'), findsWidgets);
    expect(find.text('إيداع'), findsNWidgets(2));
  });

  testWidgets('withdrawing more than the saved balance is rejected',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedGoal);
    addTearDown(() => tearDownTestApp(db));

    await openGoalsPage(tester);
    await tester.tap(find.text('New laptop'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('اسحب'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      '1000',
    );
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    // The dialog stays open with the error and the goal is unchanged.
    expect(find.text('سحب مبلغ من الهدف'), findsOneWidget);
    expect(find.text('المبلغ أكبر من الرصيد المدخر'), findsOneWidget);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(find.textContaining('25%'), findsWidgets);
  });
}
