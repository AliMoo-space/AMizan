import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/core/utils/money.dart';
import 'package:amizan/data/repositories/period_repository_impl.dart';
import 'package:amizan/features/projects/data/datasource/projects_local_datasource.dart';
import 'package:amizan/features/projects/data/repo/projects_repository_impl.dart';
import 'package:amizan/features/projects/domain/entities/project_entry.dart';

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

  testWidgets(
    'client target card supports quick increase, decrease with live preview/warning, validation, and clearing',
    (WidgetTester tester) async {
      final db = await pumpTestApp(
        tester,
        localeCode: 'ar',
        seed: (db) async {
          final repo = ProjectsRepositoryImpl(ProjectsLocalDataSource(db));
          final project = await repo.createProject(
            name: 'تطبيق توصيل',
            targetAmountMinor: 1500000, // 15,000 EGP
            startDate: DateTime(2026, 12, 1),
          );
          await repo.addEntry(
            projectId: project.id,
            type: ProjectEntryType.income,
            amountMinor: 1000000, // 10,000 EGP collected
            title: 'دفعة أولى',
            date: DateTime(2026, 12, 2),
          );
        },
      );
      addTearDown(() => tearDownTestApp(db));

      await tester.tap(find.text('المشاريع'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تطبيق توصيل'));
      await tester.pumpAndSettle();

      // Open quick target edit sheet from the client progress card.
      expect(find.text('تحصيل المشروع'), findsOneWidget);
      await tester.tap(find.text('تحصيل المشروع'));
      await tester.pumpAndSettle();
      expect(find.text('تعديل إجمالي قيمة المشروع'), findsOneWidget);

      // Increase mode: 15,000 + 2,500 = 17,500 (remaining 7,500).
      await tester.tap(find.text('زيادة'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'مبلغ الزيادة'),
        '2500',
      );
      await tester.pumpAndSettle();

      expect(
        find.text(Money.format(1750000, currencyCode: 'EGP')),
        findsOneWidget,
      );
      expect(
        find.text(Money.format(750000, currencyCode: 'EGP')),
        findsOneWidget,
      );

      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(find.text('تم تحديث إجمالي قيمة المشروع'), findsOneWidget);
      expect(
        find.textContaining(Money.format(1750000, currencyCode: 'EGP')),
        findsWidgets,
      );
      expect(
        find.textContaining(Money.format(750000, currencyCode: 'EGP')),
        findsWidgets,
      );

      // Re-open in decrease mode to verify below-collected warning and >= current validation.
      await tester.tap(find.text('تحصيل المشروع'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('خصم'));
      await tester.pumpAndSettle();

      // Reduction >= current (20,000 >= 17,500) is rejected by validator.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'مبلغ الخصم'),
        '20000',
      );
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(
        find.text('مبلغ الخصم يجب أن يكون أقل من الإجمالي الحالي.'),
        findsOneWidget,
      );

      // Reduction bringing new total (8,500) below collected (10,000) shows gentle warning preview.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'مبلغ الخصم'),
        '9000',
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('القيمة الجديدة أقل من المُحصَّل فعلًا'),
        findsOneWidget,
      );

      // Valid decrease: 17,500 - 1,500 = 16,000 (remaining 6,000).
      await tester.enterText(
        find.widgetWithText(TextFormField, 'مبلغ الخصم'),
        '1500',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(Money.format(1600000, currencyCode: 'EGP')),
        findsWidgets,
      );
      expect(
        find.textContaining(Money.format(600000, currencyCode: 'EGP')),
        findsWidgets,
      );

      // Clear agreed project value removes the target card and shows the prompt card.
      await tester.tap(find.text('تحصيل المشروع'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إزالة القيمة'));
      await tester.pumpAndSettle();
      expect(find.text('تمت إزالة إجمالي قيمة المشروع'), findsOneWidget);
      expect(find.text('تحصيل المشروع'), findsNothing);
      expect(find.text('تحديد إجمالي قيمة المشروع'), findsOneWidget);
    },
  );

  testWidgets(
    'active project without target can set one, Add Payment exposes Use remaining chip, and closed project target is read-only',
    (WidgetTester tester) async {
      final db = await pumpTestApp(
        tester,
        localeCode: 'ar',
        seed: (db) async {
          final repo = ProjectsRepositoryImpl(ProjectsLocalDataSource(db));
          final active = await repo.createProject(
            name: 'مشروع مفتوح',
            startDate: DateTime(2026, 12, 1),
          );
          await repo.addEntry(
            projectId: active.id,
            type: ProjectEntryType.income,
            amountMinor: 400000, // 4,000 EGP
            title: 'مقدم',
            date: DateTime(2026, 12, 2),
          );

          final closed = await repo.createProject(
            name: 'مشروع منتهي',
            targetAmountMinor: 1000000,
            startDate: DateTime(2026, 11, 1),
          );
          await repo.closeProject(
            projectId: closed.id,
            endDate: DateTime(2026, 11, 20),
            transferTitle: 'تسوية',
            categoryName: 'المشاريع',
          );
        },
      );
      addTearDown(() => tearDownTestApp(db));

      await tester.tap(find.text('المشاريع'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('مشروع مفتوح'));
      await tester.pumpAndSettle();

      // Active project with no target shows the prompt card; set target to 10,000.
      expect(find.text('تحديد إجمالي قيمة المشروع'), findsOneWidget);
      await tester.tap(find.text('تحديد إجمالي قيمة المشروع'));
      await tester.pumpAndSettle();
      // Mode toggle must NOT appear when setting for the first time.
      expect(find.text('زيادة'), findsNothing);
      expect(find.text('خصم'), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'إجمالي قيمة المشروع'),
        '10000',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();

      expect(find.text('تحصيل المشروع'), findsOneWidget);
      expect(
        find.textContaining(Money.format(600000, currencyCode: 'EGP')),
        findsWidgets,
      );

      // Add Payment sheet shows the quick "Use remaining" chip for the client's 6,000 EGP.
      await tester.tap(find.text('إضافة دفعة'));
      await tester.pumpAndSettle();
      final chipText =
          'استخدام المتبقي (${Money.format(600000, currencyCode: 'EGP')})';
      expect(find.text(chipText), findsOneWidget);
      await tester.tap(find.text(chipText));
      await tester.pumpAndSettle();
      expect(find.text('6000'), findsOneWidget);

      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(find.text('تم التحصيل بالكامل'), findsOneWidget);

      // Switch to closed project -> target card is read-only and cannot open edit sheet.
      await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('مشروع منتهي'));
      await tester.pumpAndSettle();

      expect(find.text('تحصيل المشروع'), findsOneWidget);
      await tester.tap(find.text('تحصيل المشروع'));
      await tester.pumpAndSettle();
      expect(find.text('تعديل إجمالي قيمة المشروع'), findsNothing);
    },
  );

  testWidgets(
    'edit project target sheet is responsive across compact phone, keyboard inset, high text scale, and tablet dialog',
    (WidgetTester tester) async {
      // 1. Compact 320x568 phone in Arabic & English with large values and warning.
      for (final locale in const <String>['ar', 'en']) {
        final db = await pumpTestApp(
          tester,
          localeCode: locale,
          seed: (db) async {
            final repo = ProjectsRepositoryImpl(ProjectsLocalDataSource(db));
            final p = await repo.createProject(
              name: 'Compact Screen Project',
              targetAmountMinor: 150000000, // 1,500,000 EGP
              startDate: DateTime(2026, 12, 1),
            );
            await repo.addEntry(
              projectId: p.id,
              type: ProjectEntryType.income,
              amountMinor: 100000000, // 1,000,000 EGP
              title: 'Deposit',
              date: DateTime(2026, 12, 2),
            );
          },
        );

        await tester.tap(find.text(locale == 'ar' ? 'المشاريع' : 'Projects'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Compact Screen Project'));
        await tester.pumpAndSettle();

        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final targetCardFinder = find.text(
          locale == 'ar' ? 'تحصيل المشروع' : 'Client collection',
        );
        await tester.scrollUntilVisible(
          targetCardFinder,
          150,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(targetCardFinder);
        await tester.pumpAndSettle();
        await tester.tap(targetCardFinder);
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);
        expect(tester.takeException(), isNull);

        // Decrease mode with below-collected warning + keyboard open (260px inset).
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.text(locale == 'ar' ? 'خصم' : 'Decrease'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), '900000');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        // Save button stays pinned and visible even with keyboard open.
        expect(
          find.text(locale == 'ar' ? 'حفظ' : 'Save'),
          findsOneWidget,
        );

        // High accessibility text scale (1.45x) without overflow.
        tester.view.viewInsets = FakeViewPadding.zero;
        tester.platformDispatcher.textScaleFactorTestValue = 1.45;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        tester.platformDispatcher.clearTextScaleFactorTestValue();

        await tester.pumpWidget(const SizedBox.shrink());
        await tearDownTestApp(db);
      }

      // 2. Wide / tablet screen (>= 600px) renders as a centered Dialog.
      final tabletDb = await pumpTestApp(
        tester,
        localeCode: 'ar',
        seed: (db) async {
          final repo = ProjectsRepositoryImpl(ProjectsLocalDataSource(db));
          await repo.createProject(
            name: 'Tablet Project',
            targetAmountMinor: 1500000,
            startDate: DateTime(2026, 12, 1),
          );
        },
      );
      addTearDown(() => tearDownTestApp(tabletDb));

      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpAndSettle();

      await tester.tap(find.text('المشاريع'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tablet Project'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تحصيل المشروع'));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('تعديل إجمالي قيمة المشروع'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
