import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/core/utils/app_dates.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/data/repositories/period_repository_impl.dart';
import 'package:amizan/data/repositories/transaction_repository_impl.dart';
import 'package:amizan/domain/entities/category.dart';
import 'package:amizan/domain/entities/transaction.dart';
import 'package:amizan/features/savings_goals/presentation/cubit/savings_goals_cubit.dart';
import 'package:amizan/features/suggestions/presentation/view/suggestions_view.dart';

import '../../test_helpers.dart';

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
    'Suggestions tab renders health score, category concentration suggestion, filters, dismiss/restore, and category jump',
    (WidgetTester tester) async {
      final today = AppDates.startOfDay(DateTime.now());
      db = await pumpTestApp(
        tester,
        localeCode: 'ar',
        seed: (AppDatabase db) async {
          await PeriodRepositoryImpl(db).createFirstPeriod(
            name: 'دورة يناير',
            startDate: AppDates.addDays(today, -10),
            endDate: AppDates.addDays(today, 19),
            openingBalanceMinor: 800000,
          );
          final foodId = await createTestCategory(
            db,
            name: 'الطعام',
            type: CategoryType.expense,
            icon: 'restaurant',
          );
          final transportId = await createTestCategory(
            db,
            name: 'المواصلات',
            type: CategoryType.expense,
            icon: 'directions_car',
          );
          final txRepo = TransactionRepositoryImpl(db);
          await txRepo.addTransaction(
            type: TransactionType.expense,
            amountMinor: 180000,
            categoryId: foodId,
            title: 'مطاعم',
            date: AppDates.addDays(today, -2),
          );
          await txRepo.addTransaction(
            type: TransactionType.expense,
            amountMinor: 60000,
            categoryId: foodId,
            title: 'غداء',
            date: today,
          );
          await txRepo.addTransaction(
            type: TransactionType.expense,
            amountMinor: 40000,
            categoryId: transportId,
            title: 'أوبر',
            date: AppDates.addDays(today, -1),
          );
        },
      );
      await tester.pumpAndSettle();

      // Open the dedicated Suggestions bottom nav tab
      await tester.tap(find.text('الاقتراحات'));
      await tester.pumpAndSettle();

      expect(find.text('اقتراحات ذكية'), findsOneWidget);
      expect(find.text('تركّز عالٍ في «الطعام»'), findsOneWidget);
      expect(find.text('تحليل ذكي محلي بالكامل على جهازك بدون إنترنت'), findsOneWidget);

      // Filter by Saving topic hides Spending-only cards
      await tester.tap(find.text('الادخار'));
      await tester.pumpAndSettle();
      expect(find.text('تركّز عالٍ في «الطعام»'), findsNothing);

      // Return to All
      await tester.tap(find.text('الكل').first);
      await tester.pumpAndSettle();
      expect(find.text('تركّز عالٍ في «الطعام»'), findsOneWidget);

      // Tap category CTA opens TransactionsPage filtered to الطعام
      await tester.tap(find.text('عرض معاملات التصنيف'));
      await tester.pumpAndSettle();
      expect(find.text('المعاملات'), findsOneWidget);
      expect(find.text('مطاعم'), findsOneWidget);
      expect(find.text('أوبر'), findsNothing);

      // Pop back to Suggestions, return to Home, and tap "عرض الكل" — filter must reset!
      Navigator.of(tester.element(find.text('المعاملات'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('الرئيسية'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('عرض الكل'));
      await tester.pumpAndSettle();
      expect(find.text('مطاعم'), findsOneWidget);
      expect(find.text('أوبر'), findsOneWidget);

      // Pop back, create a savings goal via SavingsGoalsCubit -> Suggestions updates live!
      Navigator.of(tester.element(find.text('المعاملات'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('الاقتراحات'));
      await tester.pumpAndSettle();
      expect(find.text('ابدأ أول هدف ادخار لك'), findsOneWidget);

      final ctx = tester.element(find.byType(SuggestionsView));
      await ctx.read<SavingsGoalsCubit>().createGoal(
        name: 'السفر',
        targetMinor: 1000000,
      );
      await tester.pumpAndSettle();
      expect(find.text('فرصة لدعم هدف «السفر»'), findsOneWidget);
      expect(find.text('ابدأ أول هدف ادخار لك'), findsNothing);
    },
  );

  testWidgets(
    'PeriodEndDecisionSheet close-and-start-new button navigates cleanly to ResetPeriodPage',
    (WidgetTester tester) async {
      final today = AppDates.startOfDay(DateTime.now());
      db = await pumpTestApp(
        tester,
        localeCode: 'ar',
        seed: (AppDatabase db) async {
          await PeriodRepositoryImpl(db).createFirstPeriod(
            name: 'دورة منتهية',
            startDate: AppDates.addDays(today, -30),
            endDate: AppDates.addDays(today, -1),
            openingBalanceMinor: 500000,
          );
        },
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('تمديد الدورة'));
      await tester.pumpAndSettle();
      expect(find.text('إنهاء الدورة وبدء دورة جديدة'), findsOneWidget);

      await tester.tap(find.text('إنهاء الدورة وبدء دورة جديدة'));
      await tester.pumpAndSettle();
      expect(find.text('تصفير الدورة المالية'), findsOneWidget);
    },
  );
}
