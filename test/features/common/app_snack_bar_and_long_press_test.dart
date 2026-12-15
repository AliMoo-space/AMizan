import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/core/theme/app_theme.dart';
import 'package:personal_expense_tracker/data/database/app_database.dart';
import 'package:personal_expense_tracker/data/repositories/period_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/recurring_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/savings_repository_impl.dart';
import 'package:personal_expense_tracker/data/repositories/transaction_repository_impl.dart';
import 'package:personal_expense_tracker/domain/entities/category.dart';
import 'package:personal_expense_tracker/domain/entities/recurring_transaction.dart';
import 'package:personal_expense_tracker/domain/entities/transaction.dart';
import 'package:personal_expense_tracker/features/common/widgets/app_snack_bar.dart';
import 'package:personal_expense_tracker/features/projects/data/datasource/projects_local_datasource.dart';
import 'package:personal_expense_tracker/features/projects/data/repo/projects_repository_impl.dart';

import '../../test_helpers.dart';

void main() {
  group('Redesigned top-floating AppSnackBar', () {
    testWidgets(
      'displays at the top of the screen, replaces prior toast immediately, supports action and auto-dismiss',
      (WidgetTester tester) async {
        var undoCalled = false;
        late BuildContext captured;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Builder(
                builder: (BuildContext context) {
                  captured = context;
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
        );

        showSuccessSnackBar(captured, 'Saved successfully');
        await tester.pumpAndSettle();

        final toastRect = tester.getRect(find.text('Saved successfully'));
        final screenHeight = tester.getSize(find.byType(Scaffold)).height;
        expect(toastRect.top, lessThan(screenHeight * 0.25));
        expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

        // New error toast immediately replaces the previous one.
        showErrorSnackBar(captured, 'Something went wrong');
        await tester.pumpAndSettle();
        expect(find.text('Saved successfully'), findsNothing);
        expect(find.text('Something went wrong'), findsOneWidget);
        expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);

        // Info toast with inline action invokes callback and dismisses.
        showInfoSnackBar(
          captured,
          'Item deleted',
          actionLabel: 'Undo',
          onAction: () => undoCalled = true,
          duration: const Duration(seconds: 2),
        );
        await tester.pumpAndSettle();
        expect(find.text('Item deleted'), findsOneWidget);
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(undoCalled, isTrue);
        expect(find.text('Item deleted'), findsNothing);

        // Warning toast auto-dismisses after its duration.
        showWarningSnackBar(
          captured,
          'Careful warning',
          duration: const Duration(seconds: 1),
        );
        await tester.pumpAndSettle();
        expect(find.text('Careful warning'), findsOneWidget);
        expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);

        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(find.text('Careful warning'), findsNothing);
      },
    );
  });

  group('Long-press-to-delete across the app', () {
    late AppDatabase db;

    Future<void> seedAll(AppDatabase db) async {
      final now = DateTime.now();
      await PeriodRepositoryImpl(db).createFirstPeriod(
        name: 'Current Period',
        startDate: now.subtract(const Duration(days: 10)),
        openingBalanceMinor: 1000000,
      );
      final foodId = await createTestCategory(
        db,
        name: 'Food',
        type: CategoryType.expense,
      );
      await TransactionRepositoryImpl(db).addTransaction(
        type: TransactionType.expense,
        amountMinor: 25000,
        categoryId: foodId,
        title: 'Dinner',
        date: now,
      );
      await SavingsRepositoryImpl(db).createGoal(
        name: 'Emergency',
        targetMinor: 500000,
      );
      await RecurringRepositoryImpl(db).createRecurring(
        title: 'Gym Membership',
        type: 'expense',
        amountMinor: 30000,
        categoryId: foodId,
        frequency: RecurrenceFrequency.monthly,
        startDate: now.subtract(const Duration(days: 2)),
      );
      await ProjectsRepositoryImpl(ProjectsLocalDataSource(db)).createProject(
        name: 'Client App',
        startDate: now,
      );
    }

    testWidgets(
      'long-pressing a transaction in Transactions tab confirms deletion and supports Undo',
      (WidgetTester tester) async {
        db = await pumpTestApp(tester, seed: seedAll, localeCode: 'en');
        addTearDown(() => tearDownTestApp(db));

        await tester.tap(find.text('Transactions'));
        await tester.pumpAndSettle();
        expect(find.text('Dinner'), findsOneWidget);

        await tester.longPress(find.text('Dinner'));
        await tester.pumpAndSettle();
        expect(find.text('Delete transaction?'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await tester.pumpAndSettle();
        expect(find.text('Dinner'), findsNothing);
        expect(find.text('Transaction deleted'), findsOneWidget);

        // Tap Undo on the top toast to restore.
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(find.text('Dinner'), findsOneWidget);
      },
    );

    testWidgets(
      'long-pressing a project card confirms and deletes the project',
      (WidgetTester tester) async {
        db = await pumpTestApp(tester, seed: seedAll, localeCode: 'en');
        addTearDown(() => tearDownTestApp(db));

        await tester.tap(find.text('Projects'));
        await tester.pumpAndSettle();
        expect(find.text('Client App'), findsOneWidget);

        await tester.longPress(find.text('Client App'));
        await tester.pumpAndSettle();
        expect(find.text('Delete project?'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await tester.pumpAndSettle();
        expect(find.text('Client App'), findsNothing);
        expect(find.text('Project deleted'), findsOneWidget);
      },
    );

    testWidgets(
      'long-pressing a savings goal and a recurring rule confirms and deletes each',
      (WidgetTester tester) async {
        db = await pumpTestApp(tester, seed: seedAll, localeCode: 'en');
        addTearDown(() => tearDownTestApp(db));

        // 1. Savings Goals
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Savings goals'));
        await tester.pumpAndSettle();
        expect(find.text('Emergency'), findsOneWidget);

        await tester.longPress(find.text('Emergency'));
        await tester.pumpAndSettle();
        expect(find.text('Delete savings goal?'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await tester.pumpAndSettle();
        expect(find.text('Emergency'), findsNothing);
        expect(find.text('Savings goal deleted'), findsOneWidget);

        // Return to Settings
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 2. Recurring Transactions
        await tester.tap(find.text('Recurring transactions'));
        await tester.pumpAndSettle();
        expect(find.text('Gym Membership'), findsOneWidget);

        await tester.longPress(find.text('Gym Membership'));
        await tester.pumpAndSettle();
        expect(find.text('Delete recurring transaction?'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await tester.pumpAndSettle();
        expect(find.text('Gym Membership'), findsNothing);
        expect(find.text('Recurring transaction deleted'), findsOneWidget);
      },
    );
  });
}
