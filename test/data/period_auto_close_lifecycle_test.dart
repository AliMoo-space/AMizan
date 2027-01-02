import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/core/constants/app_constants.dart';
import 'package:amizan/core/di/injection.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/domain/repositories/period_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test_helpers.dart';

void main() {
  late AppDatabase db;

  tearDown(() async {
    try {
      await tearDownTestApp(db);
    } catch (_) {
      // Ignore if test failed before pumping.
    }
  });

  testWidgets(
    'AppShell prompts user on resume instead of silently closing overdue periods, supports snooze and extension',
    (WidgetTester tester) async {
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1);
      final start = DateTime(yesterday.year, yesterday.month - 1, yesterday.day);

      db = await pumpTestApp(
        tester,
        localeCode: 'en',
        seed: (AppDatabase db) async {
          final prefs = getIt<SharedPreferences>();
          await prefs.setInt(AppConstants.prefsDefaultOpeningBalanceKey, 800000);
          await prefs.setInt(AppConstants.prefsDefaultMonthlyBudgetKey, 1000000);
          await getIt<PeriodRepository>().createFirstPeriod(
            name: 'Overdue Period',
            startDate: start,
            endDate: yesterday,
            budgetMinor: 900000,
            openingBalanceMinor: 500000,
          );
        },
      );

      final repo = getIt<PeriodRepository>();
      // Home displays the persistent end-of-cycle banner immediately.
      expect(find.text('Cycle end date passed'), findsOneWidget);
      expect((await repo.getAllPeriods()), hasLength(1));
      expect((await repo.getActivePeriod())!.name, 'Overdue Period');

      void simulateBackgroundAndResume() {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      }

      // 1. Returning to foreground MUST NOT silently close the overdue period;
      //    instead it opens the End-of-Cycle Decision Sheet.
      simulateBackgroundAndResume();
      await tester.pumpAndSettle();

      expect(await repo.getAllPeriods(), hasLength(1));
      expect((await repo.getActivePeriod())!.isActive, isTrue);
      expect(find.text('Remind me later'), findsOneWidget);
      expect(find.text('Confirm extension'), findsOneWidget);

      // 2. Tapping "Remind me later" snoozes automatic popups for today while
      //    keeping the Home banner visible.
      await tester.tap(find.text('Remind me later'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm extension'), findsNothing);
      expect(find.text('Cycle end date passed'), findsOneWidget);

      // Second resume on the same day does NOT re-open the sheet.
      simulateBackgroundAndResume();
      await tester.pumpAndSettle();
      expect(find.text('Confirm extension'), findsNothing);
      expect(await repo.getAllPeriods(), hasLength(1));

      // 3. Tapping "Extend cycle" on the Home banner opens the sheet and
      //    extending by +7 days updates endDate in the database and clears the banner.
      await tester.tap(find.text('Extend cycle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm extension'));
      await tester.pumpAndSettle();

      final activeAfterExtend = await repo.getActivePeriod();
      expect(activeAfterExtend, isNotNull);
      expect(activeAfterExtend!.name, 'Overdue Period');
      expect(activeAfterExtend.endDate, isNotNull);
      expect(
        activeAfterExtend.endDate!.isAfter(DateTime(now.year, now.month, now.day)),
        isTrue,
      );
      expect(await repo.getAllPeriods(), hasLength(1));
      expect(find.text('Cycle end date passed'), findsNothing);
    },
  );
}
