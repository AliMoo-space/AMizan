import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/core/constants/app_constants.dart';
import 'package:amizan/core/di/injection.dart';
import 'package:amizan/core/utils/money.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/data/repositories/period_repository_impl.dart';
import 'package:amizan/data/repositories/transaction_repository_impl.dart';
import 'package:amizan/domain/entities/category.dart';
import 'package:amizan/domain/entities/transaction.dart';
import 'package:amizan/domain/repositories/period_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../test_helpers.dart';

/// Widget tests driving the real Periods screens: Financial History,
/// Start First Period, Reset Financial Period, active-period opening balance
/// editing, and Settings default starting balance.
void main() {
  late AppDatabase db;

  Future<void> seedTwoPeriods(AppDatabase db) async {
    final periods = PeriodRepositoryImpl(db);
    await periods.createFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    final salaryId = await createTestCategory(
      db,
      name: 'Salary',
      type: CategoryType.income,
    );
    await TransactionRepositoryImpl(db).addTransaction(
      type: TransactionType.income,
      amountMinor: 1000000,
      categoryId: salaryId,
      title: 'Salary',
      date: DateTime(2026, 1, 5),
    );
    await periods.resetPeriod(
      name: 'P2',
      newStartDate: DateTime(2026, 2, 12),
    );
  }

  Future<void> seedOnePeriod(AppDatabase db) async {
    final periods = PeriodRepositoryImpl(db);
    await periods.createFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 0,
    );
    final salaryId = await createTestCategory(
      db,
      name: 'Salary',
      type: CategoryType.income,
    );
    await TransactionRepositoryImpl(db).addTransaction(
      type: TransactionType.income,
      amountMinor: 1000000,
      categoryId: salaryId,
      title: 'Salary',
      date: DateTime(2026, 1, 5),
    );
  }

  Future<void> seedOneEmptyPeriod(AppDatabase db) async {
    final periods = PeriodRepositoryImpl(db);
    await periods.createFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 50000,
    );
  }

  Future<void> seedTwoEmptyPeriods(AppDatabase db) async {
    final periods = PeriodRepositoryImpl(db);
    await periods.createFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 50000,
    );
    await periods.resetPeriod(
      name: 'P2',
      newStartDate: DateTime(2026, 2, 12),
    );
  }

  Future<void> openHistory(
    WidgetTester tester, {
    required String activePeriodName,
    String expectedTitle = 'سجل الدورات المالية',
  }) async {
    await tester.tap(find.text(activePeriodName).first);
    await tester.pumpAndSettle();
    expect(find.text(expectedTitle), findsOneWidget);
  }

  Future<void> openPeriodMenu(
    WidgetTester tester, {
    required String action,
  }) async {
    await tester.tap(find.byIcon(Icons.more_vert).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }

  tearDown(() async {
    try {
      await tearDownTestApp(db);
    } catch (_) {
      // The app may not have pumped; nothing to tear down.
    }
  });

  testWidgets('financial history lists the closed and active periods',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedTwoPeriods);
    await tester.pumpAndSettle();

    await openHistory(tester, activePeriodName: 'P2');

    expect(find.text('سجل الدورات المالية'), findsOneWidget);
    expect(find.text('P1'), findsOneWidget);
    expect(find.text('P2'), findsOneWidget);
  });

  testWidgets('reset screen shows the current summary and impact preview',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedOnePeriod);
    await tester.pumpAndSettle();

    await tester.tap(find.text('إنهاء الدورة'));
    await tester.pumpAndSettle();

    expect(find.text('P1'), findsWidgets);
    expect(find.text('تأثير التصفير'), findsOneWidget);
    expect(find.text('تأكيد التصفير'), findsOneWidget);
  });

  testWidgets('empty periods screen opens the first-period form defaulting opening balance to 0',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester);
    await tester.pumpAndSettle();

    // Home renders the dashboard immediately (no blocking welcome gate).
    expect(find.text('الرصيد المتاح'), findsOneWidget);
    expect(find.text('ابدأ تتبّع مصروفك'), findsNothing);

    // Tapping the periods chip opens Financial History, which offers custom first-period setup.
    await tester.tap(find.text('الدورات المالية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ابدأ دورتك المالية الأولى'));
    await tester.pumpAndSettle();

    // Both the button and the form's title carry the same text.
    expect(find.text('ابدأ دورتك المالية الأولى'), findsWidgets);
    expect(find.text('0'), findsWidgets);
  });

  testWidgets('deleting the empty active period returns to the welcome',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedOneEmptyPeriod);
    await tester.pumpAndSettle();

    await openHistory(tester, activePeriodName: 'P1');
    expect(find.text('P1'), findsOneWidget);
    await openPeriodMenu(tester, action: 'حذف');

    // Two-step confirmation: the dialog names what goes, and warns
    // that this is the active period.
    expect(find.text('حذف الدورة؟'), findsOneWidget);
    expect(find.textContaining('الدورة النشطة'), findsOneWidget);
    await tester.tap(find.text('حذف').last);
    await tester.pumpAndSettle();

    // The period is gone and the history is empty.
    expect(find.text('P1'), findsNothing);
    expect(find.text('لا توجد دورات مالية'), findsOneWidget);

    // Back home: Home stays on the clean 0.00 dashboard (never a blocking welcome).
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('الرصيد المتاح'), findsOneWidget);
    expect(find.text(Money.format(0, currencyCode: 'EGP')), findsWidgets);
    expect(find.text('ابدأ تتبّع مصروفك'), findsNothing);
  });

  testWidgets('deleting a period with transactions is blocked',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedOnePeriod);
    await tester.pumpAndSettle();

    await openHistory(tester, activePeriodName: 'P1');
    expect(find.text('P1'), findsOneWidget);
    await openPeriodMenu(tester, action: 'حذف');

    // No confirm button: the dialog explains why the delete is
    // refused instead of deleting anything.
    expect(find.text('لا يمكن حذف هذه الدورة'), findsOneWidget);
    expect(find.textContaining('1 معاملة'), findsOneWidget);
    expect(find.text('حذف'), findsNothing);
    await tester.tap(find.text('إغلاق'));
    await tester.pumpAndSettle();

    expect(find.text('P1'), findsOneWidget);
  });

  testWidgets('deleting an empty closed period keeps the active one',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedTwoEmptyPeriods);
    await tester.pumpAndSettle();

    await openHistory(tester, activePeriodName: 'P2');
    expect(find.text('P1'), findsOneWidget);
    expect(find.text('P2'), findsOneWidget);
    // Newest first: P2 is on top, P1 (closed, empty) is the second
    // tile, so its menu is the last one on the page.
    await tester.tap(find.byIcon(Icons.more_vert).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    expect(find.text('حذف الدورة؟'), findsOneWidget);
    await tester.tap(find.text('حذف').last);
    await tester.pumpAndSettle();

    expect(find.text('P1'), findsNothing);
    expect(find.text('P2'), findsOneWidget);
  });

  testWidgets('renaming a period changes only its name',
      (WidgetTester tester) async {
    db = await pumpTestApp(tester, seed: seedOneEmptyPeriod);
    await tester.pumpAndSettle();

    await openHistory(tester, activePeriodName: 'P1');
    await openPeriodMenu(tester, action: 'تعديل اسم الدورة');

    expect(find.text('تعديل اسم الدورة'), findsWidgets);
    await tester.enterText(find.byType(TextFormField), 'يناير');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('يناير'), findsOneWidget);
    expect(find.text('P1'), findsNothing);
  });

  testWidgets(
    'early closing displays warning dialog and cancelling changes nothing',
    (WidgetTester tester) async {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day - 10);
      final scheduledEnd = DateTime(now.year, now.month, now.day + 10);
      db = await pumpTestApp(
        tester,
        localeCode: 'en',
        seed: (AppDatabase db) async {
          await getIt<SharedPreferences>().setInt(
            AppConstants.prefsDefaultOpeningBalanceKey,
            1000000,
          );
          await PeriodRepositoryImpl(db).createFirstPeriod(
            name: 'Scheduled Period',
            startDate: start,
            endDate: scheduledEnd,
            openingBalanceMinor: 1000000,
          );
        },
      );
      await tester.pumpAndSettle();

      await openHistory(
        tester,
        activePeriodName: 'Scheduled Period',
        expectedTitle: 'Financial history',
      );
      await tester.tap(find.text('End period & start new'));
      await tester.pumpAndSettle();

      // Early closing warning dialog appears.
      expect(find.text('Close period early?'), findsOneWidget);
      expect(find.text('Continue early closing'), findsOneWidget);

      // Cancelling leaves the period active and stays on PeriodsPage.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Close period early?'), findsNothing);
      expect(find.text('Financial history'), findsOneWidget);
      expect(await getIt<PeriodRepository>().getAllPeriods(), hasLength(1));

      // Confirming warning navigates to ResetPeriodPage with default opening
      // balance prefilled and live preview reflecting overrides without
      // mutating default starting balance.
      await tester.tap(find.text('End period & start new'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue early closing'));
      await tester.pumpAndSettle();

      expect(find.text('Current period closing date'), findsWidgets);
      expect(find.text('New period opening balance'), findsWidgets);
      expect(find.text('Reset impact'), findsOneWidget);

      // Override new period opening balance to 12,500 without opting in to update default.
      final openingField = find.widgetWithText(
        TextFormField,
        'New period opening balance',
      );
      await tester.enterText(openingField, '12500');
      await tester.pumpAndSettle();
      expect(
        find.text(Money.format(1250000, currencyCode: 'EGP')),
        findsWidgets,
      );

      // Tap Confirm reset -> final confirmation dialog appears.
      await tester.tap(find.text('Confirm reset'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm period closing?'), findsOneWidget);

      // Confirm final dialog -> closes old period, displays New Period Started
      // confirmation summary, and returns directly to the fresh Home dashboard.
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(find.text('New period started'), findsOneWidget);
      expect(find.text('Start in new period'), findsOneWidget);
      await tester.tap(find.text('Start in new period'));
      await tester.pumpAndSettle();

      // Back directly on Home showing the fresh active period ready state.
      expect(find.text('Available balance'), findsOneWidget);
      expect(find.textContaining('New period ready'), findsOneWidget);

      final allPeriods = await getIt<PeriodRepository>().getAllPeriods();
      expect(allPeriods, hasLength(2));
      final active = (await getIt<PeriodRepository>().getActivePeriod())!;
      expect(active.openingBalanceMinor, 1250000);
      expect(
        getIt<SharedPreferences>().getInt(
          AppConstants.prefsDefaultOpeningBalanceKey,
        ),
        1000000,
      );
    },
  );

  testWidgets(
    'active period opening balance can be edited independently while archived periods stay immutable',
    (WidgetTester tester) async {
      db = await pumpTestApp(
        tester,
        localeCode: 'en',
        seed: (AppDatabase db) async {
          await getIt<SharedPreferences>().setInt(
            AppConstants.prefsDefaultOpeningBalanceKey,
            1000000,
          );
          final repo = PeriodRepositoryImpl(db);
          await repo.createFirstPeriod(
            name: 'Archived P1',
            startDate: DateTime(2026, 1, 5),
            endDate: DateTime(2026, 2, 4),
            openingBalanceMinor: 900000,
          );
          await repo.resetPeriod(
            name: 'Active P2',
            closingEndDate: DateTime(2026, 2, 4),
            newStartDate: DateTime(2026, 2, 5),
            newEndDate: DateTime(2026, 3, 4),
            newOpeningBalanceMinor: 1000000,
          );
        },
      );
      await tester.pumpAndSettle();

      // Open Financial periods via Settings -> Financial periods.
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Financial periods'));
      await tester.pumpAndSettle();

      // Active P2 (first tile, newest first) has Edit opening balance action.
      await tester.tap(find.byIcon(Icons.more_vert).first);
      await tester.pumpAndSettle();
      expect(find.text('Edit opening balance'), findsOneWidget);
      await tester.tap(find.text('Edit opening balance'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), '11500');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Active P2 updated to 11,500 and saved as default; Archived P1 remains 9,000.
      final all = await getIt<PeriodRepository>().getAllPeriods();
      expect(
        all.firstWhere((p) => p.name == 'Active P2').openingBalanceMinor,
        1150000,
      );
      expect(
        all.firstWhere((p) => p.name == 'Archived P1').openingBalanceMinor,
        900000,
      );
      expect(
        getIt<SharedPreferences>().getInt(
          AppConstants.prefsDefaultOpeningBalanceKey,
        ),
        1150000,
      );

      // Archived P1 (last tile) does NOT offer Edit opening balance.
      await tester.tap(find.byIcon(Icons.more_vert).last);
      await tester.pumpAndSettle();
      expect(find.text('Edit opening balance'), findsNothing);
    },
  );

  testWidgets(
    'editing default starting balance in Settings does not modify active or archived periods',
    (WidgetTester tester) async {
      db = await pumpTestApp(
        tester,
        localeCode: 'en',
        seed: (AppDatabase db) async {
          await getIt<SharedPreferences>().setInt(
            AppConstants.prefsDefaultOpeningBalanceKey,
            1000000,
          );
          await PeriodRepositoryImpl(db).createFirstPeriod(
            name: 'P1',
            startDate: DateTime(2026, 1, 5),
            endDate: DateTime(2026, 2, 4),
            openingBalanceMinor: 1000000,
          );
        },
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('Default starting balance'), findsOneWidget);
      await tester.tap(find.text('Default starting balance'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), '14000');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(
        getIt<SharedPreferences>().getInt(
          AppConstants.prefsDefaultOpeningBalanceKey,
        ),
        1400000,
      );
      // Active period opening balance must remain untouched at 10,000.
      final active = (await getIt<PeriodRepository>().getActivePeriod())!;
      expect(active.openingBalanceMinor, 1000000);
    },
  );

  testWidgets(
    'editing closing date on ResetPeriodPage updates preview and opting in updates default starting balance',
    (WidgetTester tester) async {
      db = await pumpTestApp(
        tester,
        localeCode: 'en',
        seed: (AppDatabase db) async {
          await getIt<SharedPreferences>().setInt(
            AppConstants.prefsDefaultOpeningBalanceKey,
            1000000,
          );
          await PeriodRepositoryImpl(db).createFirstPeriod(
            name: 'Jan Cycle',
            startDate: DateTime(2026, 1, 5),
            endDate: null,
            openingBalanceMinor: 1000000,
          );
        },
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('End period'));
      await tester.pumpAndSettle();

      // Open closing date picker and pick day 15 of the current displayed month.
      await tester.tap(find.text('Current period closing date').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('15').last);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // Override opening balance to 15,000 AND explicitly opt in to update default.
      final openingField = find.widgetWithText(
        TextFormField,
        'New period opening balance',
      );
      await tester.enterText(openingField, '15000');
      await tester.tap(find.text('Also update default starting balance'));
      await tester.pumpAndSettle();

      // Final confirmation: first cancel (nothing changes), then confirm.
      await tester.tap(find.text('Confirm reset'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await getIt<PeriodRepository>().getAllPeriods(), hasLength(1));

      await tester.tap(find.text('Confirm reset'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(find.text('New period started'), findsOneWidget);
      await tester.tap(find.text('Start in new period'));
      await tester.pumpAndSettle();
      expect(find.text('Available balance'), findsOneWidget);

      final all = await getIt<PeriodRepository>().getAllPeriods();
      expect(all, hasLength(2));
      final closed = all.firstWhere((p) => !p.isActive);
      final active = all.firstWhere((p) => p.isActive);
      expect(closed.endDate!.day, 15);
      expect(active.startDate.day, 16);
      expect(active.openingBalanceMinor, 1500000);
      expect(
        getIt<SharedPreferences>().getInt(
          AppConstants.prefsDefaultOpeningBalanceKey,
        ),
        1500000,
      );
    },
  );

  testWidgets(
    'PeriodsPage allows extending the active period from its card action',
    (WidgetTester tester) async {
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, 1);
      final initialEnd = DateTime(today.year, today.month, today.day + 3);
      db = await pumpTestApp(
        tester,
        localeCode: 'en',
        seed: (AppDatabase db) async {
          await PeriodRepositoryImpl(db).createFirstPeriod(
            name: 'Current Cycle',
            startDate: start,
            endDate: initialEnd,
            openingBalanceMinor: 500000,
          );
        },
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Current Cycle'));
      await tester.pumpAndSettle();

      expect(find.text('Extend cycle'), findsOneWidget);
      await tester.tap(find.text('Extend cycle'));
      await tester.pumpAndSettle();

      expect(find.text('Extend financial cycle'), findsOneWidget);
      await tester.tap(find.text('+15 days'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm extension'));
      await tester.pumpAndSettle();

      final updated = await getIt<PeriodRepository>().getActivePeriod();
      expect(updated, isNotNull);
      expect(updated!.endDate!.isAfter(initialEnd), isTrue);
    },
  );
}
