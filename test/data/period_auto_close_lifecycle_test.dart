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
    'AppShell automatically closes overdue periods on app resume without duplicates',
    (WidgetTester tester) async {
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1);
      final start = DateTime(yesterday.year, yesterday.month - 1, yesterday.day);

      db = await pumpTestApp(
        tester,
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
      // Before resume: the seeded overdue period is still active (pumpTestApp
      // doesn't call main()'s startup hook).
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

      // Simulate app returning to foreground (AppLifecycleState.resumed).
      simulateBackgroundAndResume();
      await tester.pumpAndSettle();

      final allAfterResume = await repo.getAllPeriods();
      expect(allAfterResume, hasLength(2));
      final closed = allAfterResume.firstWhere((p) => !p.isActive);
      final active = allAfterResume.firstWhere((p) => p.isActive);
      expect(closed.name, 'Overdue Period');
      expect(closed.endDate, yesterday);
      expect(closed.openingBalanceMinor, 500000);
      expect(closed.budgetMinor, 900000);
      expect(active.startDate, DateTime(now.year, now.month, now.day));
      expect(active.openingBalanceMinor, 800000);
      // Available balance strictly reflects opening balance (800,000), not budgetMinor.
      expect(await repo.getAvailableBalanceMinor(), 800000);

      // A second resume on the same day must be a no-op (no duplicate periods).
      simulateBackgroundAndResume();
      await tester.pumpAndSettle();
      expect(await repo.getAllPeriods(), hasLength(2));
    },
  );
}
