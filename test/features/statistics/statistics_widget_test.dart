import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/core/constants/app_constants.dart';
import 'package:amizan/core/theme/app_theme.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/data/repositories/period_repository_impl.dart';
import 'package:amizan/data/repositories/savings_repository_impl.dart';
import 'package:amizan/data/repositories/transaction_repository_impl.dart';
import 'package:amizan/domain/entities/category.dart';
import 'package:amizan/domain/entities/transaction.dart';
import 'package:amizan/features/statistics/presentation/widgets/statistics_palette.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../test_helpers.dart';

void main() {
  late AppDatabase db;

  Future<void> seedTwoPeriods(AppDatabase db) async {
    final now = DateTime.now();
    final periods = PeriodRepositoryImpl(db);
    await periods.createFirstPeriod(
      name: 'P1',
      startDate: now.subtract(const Duration(days: 30)),
      openingBalanceMinor: 100000,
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
    final transportId = await createTestCategory(
      db,
      name: 'Transportation',
      type: CategoryType.expense,
    );
    final transactions = TransactionRepositoryImpl(db);
    await transactions.addTransaction(
      type: TransactionType.income,
      amountMinor: 500000,
      categoryId: salaryId,
      title: 'Salary P1',
      date: now.subtract(const Duration(days: 28)),
    );
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 40000,
      categoryId: foodId,
      title: 'Groceries P1',
      date: now.subtract(const Duration(days: 25)),
    );
    await periods.resetPeriod(
      name: 'P2',
      newStartDate: now.subtract(const Duration(days: 10)),
    );
    await transactions.addTransaction(
      type: TransactionType.income,
      amountMinor: 600000,
      categoryId: salaryId,
      title: 'Salary P2',
      date: now.subtract(const Duration(days: 9)),
    );
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 25000,
      categoryId: foodId,
      title: 'Groceries P2',
      date: now.subtract(const Duration(days: 5)),
    );
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 10000,
      categoryId: transportId,
      title: 'Bus P2',
      date: now.subtract(const Duration(days: 3)),
    );
  }

  Future<void> seedPeriodOnly(AppDatabase db) async {
    final periods = PeriodRepositoryImpl(db);
    await periods.createFirstPeriod(
      name: 'P1',
      startDate: DateTime.now().subtract(const Duration(days: 10)),
      openingBalanceMinor: 0,
    );
  }

  testWidgets('statistics page shows charts, comparison and savings',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedTwoPeriods);
    addTearDown(() => tearDownTestApp(db));

    await tester.tap(find.text('الإحصائيات'));
    await tester.pumpAndSettle();

    expect(find.text('الدخل مقابل المصروفات'), findsOneWidget);
    expect(find.text('متوسط الإنفاق اليومي'), findsOneWidget);
    expect(find.text('أعلى التصنيفات إنفاقًا'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    // Comparison with the previous period (P1 exists).
    expect(find.text('مقارنة بالدورة السابقة'), findsOneWidget);
    // No savings goals yet — honest zero state, no fake numbers.
    expect(find.text('إجمالي الادخار'), findsOneWidget);
    expect(find.text('لا توجد أهداف ادخار بعد.'), findsOneWidget);

    // Switching granularity recomputes the chart.
    await tester.tap(find.text('أسبوعي'));
    await tester.pumpAndSettle();
    expect(find.text('الدخل مقابل المصروفات'), findsOneWidget);
  });

  testWidgets('statistics page with no transactions shows an empty state',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedPeriodOnly);
    addTearDown(() => tearDownTestApp(db));

    await tester.tap(find.text('الإحصائيات'));
    await tester.pumpAndSettle();

    expect(find.text('لا توجد معاملات في هذه الدورة.'), findsOneWidget);
  });

  testWidgets('statistics page without periods shows an empty state',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester);
    addTearDown(() => tearDownTestApp(db));

    await tester.tap(find.text('الإحصائيات'));
    await tester.pumpAndSettle();

    expect(find.text('لا توجد بيانات للتحليل بعد'), findsOneWidget);
  });

  testWidgets(
      'statistics summary row does not overflow on a 360x640 '
      'phone screen', (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedTwoPeriods);
    addTearDown(() => tearDownTestApp(db));

    await tester.tap(find.text('الإحصائيات'));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Scroll through the whole page: any overflow anywhere surfaces
    // as a FlutterError on pump.
    final list = find.byType(ListView).first;
    for (var i = 0; i < 6; i++) {
      await tester.drag(list, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'tapping a category row highlights it inside the donut center and '
      'tapping again resets to total expenses', (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedTwoPeriods);
    addTearDown(() => tearDownTestApp(db));

    await tester.tap(find.text('الإحصائيات'));
    await tester.pumpAndSettle();

    // Before tapping, Food appears once (in the category breakdown row).
    expect(find.text('Food'), findsOneWidget);

    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    // Selected category name is now also shown in the donut center readout.
    expect(find.text('Food'), findsNWidgets(2));

    await tester.tap(find.text('Food').last);
    await tester.pumpAndSettle();
    expect(find.text('Food'), findsOneWidget);
  });

  testWidgets('dark theme with savings goals scrolls cleanly on 360x640 phone',
      (WidgetTester tester) async {
    Future<void> seedWithSavings(AppDatabase database) async {
      await seedTwoPeriods(database);
      final savings = SavingsRepositoryImpl(database);
      final goal = await savings.createGoal(
        name: 'Emergency',
        targetMinor: 1000000,
      );
      await savings.deposit(goalId: goal.id, amountMinor: 250000);
    }

    db = await pumpTestApp(tester, seed: seedWithSavings);
    addTearDown(() => tearDownTestApp(db));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefsThemeKey, 'dark');
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('داكن'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('الإحصائيات'));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final list = find.byType(ListView).first;
    for (var i = 0; i < 6; i++) {
      await tester.drag(list, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'StatisticsPalette assigns distinct vivid colors even when stored '
      'category colors collide', (WidgetTester tester) async {
    for (final theme in <ThemeData>[AppTheme.light, AppTheme.dark]) {
      late BuildContext captured;
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey<Brightness>(theme.brightness),
          theme: theme,
          home: Builder(
            builder: (BuildContext context) {
              captured = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final colors = StatisticsPalette.vividCategoryColors(
        captured,
        const <int>[0xFF315F7D, 0xFF315F7D, 0xFF315F7D, 0xFF808080],
      );
      expect(colors.toSet().length, 4);

      for (final color in colors) {
        final fg = StatisticsPalette.foregroundOn(color);
        final l1 = color.computeLuminance();
        final l2 = fg.computeLuminance();
        final contrast =
            ((l1 > l2 ? l1 : l2) + 0.05) / ((l1 > l2 ? l2 : l1) + 0.05);
        expect(contrast, greaterThanOrEqualTo(3.5));
      }
    }
  });
}
