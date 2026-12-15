import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/data/repositories/period_repository_impl.dart';
import 'package:personal_expense_tracker/features/projects/data/datasource/projects_local_datasource.dart';
import 'package:personal_expense_tracker/features/projects/data/repo/projects_repository_impl.dart';
import 'package:personal_expense_tracker/features/projects/domain/entities/project_entry.dart';

import '../../test_helpers.dart';

void main() {
  testWidgets('Projects tab displays multiple projects, team payouts, and allows switching between them', (
    WidgetTester tester,
  ) async {
    final db = await pumpTestApp(
      tester,
      localeCode: 'en',
      seed: (db) async {
        await PeriodRepositoryImpl(db).createFirstPeriod(
          name: 'Dec 2026',
          startDate: DateTime(2026, 12, 1),
          endDate: DateTime(2026, 12, 31),
          openingBalanceMinor: 1000000,
        );
        final repo = ProjectsRepositoryImpl(ProjectsLocalDataSource(db));
        final p1 = await repo.createProject(
          name: 'Mobile App',
          clientName: 'Client A',
          targetAmountMinor: 2000000,
          startDate: DateTime(2026, 12, 1),
        );
        final ahmed = await repo.addMember(
          projectId: p1.id,
          name: 'Ahmed',
          role: 'Developer',
          agreedAmountMinor: 500000,
        );
        await repo.addEntry(
          projectId: p1.id,
          type: ProjectEntryType.income,
          amountMinor: 1000000,
          title: 'Deposit',
          date: DateTime(2026, 12, 2),
        );
        await repo.addEntry(
          projectId: p1.id,
          type: ProjectEntryType.memberPayout,
          amountMinor: 200000,
          title: 'First payout',
          memberId: ahmed.id,
          date: DateTime(2026, 12, 3),
        );

        final p2 = await repo.createProject(
          name: 'Shop Interior',
          clientName: 'Client B',
          startDate: DateTime(2026, 12, 4),
        );
        await repo.addEntry(
          projectId: p2.id,
          type: ProjectEntryType.income,
          amountMinor: 400000,
          title: 'Advance',
          date: DateTime(2026, 12, 5),
        );
      },
    );
    addTearDown(() => tearDownTestApp(db));

    // Switch to the Projects tab (replaced Budgets).
    expect(find.text('Projects'), findsOneWidget);
    expect(find.text('Budgets'), findsNothing);
    await tester.tap(find.text('Projects'));
    await tester.pumpAndSettle();

    // Both active projects appear (and quick-switch chips appear since count > 1).
    expect(find.text('Mobile App'), findsWidgets);
    expect(find.text('Shop Interior'), findsWidgets);

    // Open Mobile App details.
    await tester.tap(find.text('Mobile App').last);
    await tester.pumpAndSettle();

    expect(find.text('Ahmed'), findsOneWidget);
    expect(find.text('Deposit'), findsOneWidget);

    // Switch directly to Shop Interior from the AppBar project switcher.
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Choose a project'), findsOneWidget);

    await tester.tap(find.text('Shop Interior'));
    await tester.pumpAndSettle();

    expect(find.text('Advance'), findsOneWidget);
    expect(find.text('Client B'), findsOneWidget);
  });

  testWidgets('user can create a new project with optional agreed value from empty Projects tab', (
    WidgetTester tester,
  ) async {
    final db = await pumpTestApp(tester, localeCode: 'ar');
    addTearDown(() => tearDownTestApp(db));

    await tester.tap(find.text('المشاريع'));
    await tester.pumpAndSettle();

    expect(find.text('لا توجد مشاريع بعد'), findsOneWidget);
    expect(find.text('مشروع جديد'), findsOneWidget);
    await tester.tap(find.text('مشروع جديد'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'اسم المشروع'),
      'موقع تعريفي',
    );
    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'إجمالي قيمة المشروع المتفق عليها (اختياري)',
      ),
      '15000',
    );
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    // Opens the newly created project's detail screen automatically.
    expect(find.text('موقع تعريفي'), findsOneWidget);
    expect(find.text('تحصيل المشروع'), findsOneWidget);
  });

  testWidgets(
    'team payout sheet shows payout only, normalizes Arabic digits to English, and blocks letters in amount fields',
    (WidgetTester tester) async {
      final db = await pumpTestApp(
        tester,
        localeCode: 'ar',
        seed: (db) async {
          final repo = ProjectsRepositoryImpl(ProjectsLocalDataSource(db));
          final p1 = await repo.createProject(
            name: 'تطبيق متجر',
            startDate: DateTime(2026, 12, 1),
          );
          await repo.addMember(
            projectId: p1.id,
            name: 'أحمد',
            agreedAmountMinor: 500000,
          );
        },
      );
      addTearDown(() => tearDownTestApp(db));

      await tester.tap(find.text('المشاريع'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('تطبيق متجر'));
      await tester.pumpAndSettle();

      // Open team payout sheet from Ahmed's quick "تحويل" button.
      await tester.tap(find.widgetWithText(FilledButton, 'تحويل'));
      await tester.pumpAndSettle();

      // Must NOT show the Payments/Expenses segmented toggle in team payout mode.
      expect(find.byType(SegmentedButton<ProjectEntryType>), findsNothing);
      expect(find.text('تحويل لفريق العمل'), findsOneWidget);

      // Typing letters + Arabic digits in amount accepts ONLY Western digits.
      final amountField = find.widgetWithText(TextFormField, 'المبلغ');
      await tester.enterText(amountField, 'abc١٢٥٠xyz');
      await tester.pumpAndSettle();
      expect(find.text('1250'), findsOneWidget);

      // Typing Arabic digits in title normalizes them to English digits too.
      final titleField = find.widgetWithText(TextFormField, 'العنوان / الوصف');
      await tester.enterText(titleField, 'دفعة ١');
      await tester.pumpAndSettle();
      expect(find.text('دفعة 1'), findsOneWidget);
    },
  );
}
