import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/data/repositories/backup_repository_impl.dart';
import 'package:amizan/data/repositories/period_repository_impl.dart';
import 'package:amizan/data/repositories/settings_repository_impl.dart';
import 'package:amizan/data/repositories/transaction_repository_impl.dart';
import 'package:amizan/data/services/backup_file_service.dart';
import 'package:amizan/domain/entities/transaction.dart';
import 'package:amizan/domain/services/backup_codec.dart';
import 'package:amizan/features/data_management/presentation/cubit/data_management_cubit.dart';
import 'package:amizan/features/data_management/presentation/pages/data_management_page.dart';
import 'package:amizan/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeBackupFileService implements BackupFileService {
  String? pickedContent;
  String? savedContent;
  String? savedFileName;
  bool shared = false;

  @override
  Future<bool> saveTextFile({
    required String fileName,
    required String content,
    required String mimeType,
  }) async {
    savedFileName = fileName;
    savedContent = content;
    return true;
  }

  @override
  Future<String?> pickBackupFile() async => pickedContent;

  @override
  Future<void> shareTextFile({
    required String fileName,
    required String content,
  }) async {
    shared = true;
    savedContent = content;
  }
}

void main() {
  late AppDatabase db;
  late FakeBackupFileService files;
  late DataManagementCubit cubit;

  Future<void> pumpPage(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
  }) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final repository = BackupRepositoryImpl(
      db,
      SettingsRepositoryImpl(prefs),
    );
    files = FakeBackupFileService();
    cubit = DataManagementCubit(repository, files);
    // Tall surface: the page is a scrollable list and a normal
    // viewport would leave the lower sections unbuilt (see
    // test_helpers.dart).
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: BlocProvider<DataManagementCubit>.value(
          value: cubit,
          child: const DataManagementPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    addTearDown(() async {
      await cubit.close();
      await db.close();
    });
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> seed() async {
    final periods = PeriodRepositoryImpl(db);
    final transactions = TransactionRepositoryImpl(db);
    await periods.createFirstPeriod(
      name: 'Jan',
      startDate: DateTime(2026, 1, 5),
      openingBalanceMinor: 1000000,
    );
    final foodId = await db.into(db.categories).insert(
          CategoriesCompanion.insert(
            name: 'Food',
            type: 'expense',
            icon: 'circle',
            color: 0xFF0F766E,
          ),
        );
    final salaryId = await db.into(db.categories).insert(
          CategoriesCompanion.insert(
            name: 'Salary',
            type: 'income',
            icon: 'work',
            color: 0xFF0F766E,
          ),
        );
    await transactions.addTransaction(
      type: TransactionType.income,
      amountMinor: 1000000,
      categoryId: salaryId,
      title: 'Salary',
      date: DateTime(2026, 1, 6),
    );
    await transactions.addTransaction(
      type: TransactionType.expense,
      amountMinor: 400000,
      categoryId: foodId,
      title: 'Groceries',
      date: DateTime(2026, 1, 7),
    );
  }

  testWidgets('page shows backup, export, about and privacy sections',
      (WidgetTester tester) async {
    await pumpPage(tester);
    expect(find.text('إدارة البيانات'), findsOneWidget);
    expect(find.text('النسخ الاحتياطي'), findsOneWidget);
    expect(find.text('إنشاء نسخة احتياطية'), findsOneWidget);
    expect(find.text('استيراد نسخة احتياطية'), findsOneWidget);
    expect(find.text('تصدير المعاملات (CSV)'), findsOneWidget);
    expect(find.text('حول التطبيق'), findsOneWidget);
    expect(find.text('AMizan'), findsOneWidget);
    expect(find.text('تطوير Ali Mohamed'), findsOneWidget);
    expect(find.text('مطوّر Flutter'), findsOneWidget);
    expect(find.text('ali-mohamed-portfolio-pi.vercel.app'), findsOneWidget);
    expect(find.text('linkedin.com/in/ali-flutter-dev'), findsOneWidget);
    expect(find.text('github.com/AliMoo-space'), findsOneWidget);
    expect(find.text('الخصوصية'), findsOneWidget);
    expect(find.text('منطقة الخطر'), findsOneWidget);
    expect(find.text('مسح كل البيانات'), findsOneWidget);
  });

  testWidgets(
      'about section displays AMizan branding and developer credit in English',
      (WidgetTester tester) async {
    await pumpPage(tester, locale: const Locale('en'));
    expect(find.text('About the app'), findsOneWidget);
    expect(find.text('AMizan'), findsOneWidget);
    expect(find.text('Developed by Ali Mohamed'), findsOneWidget);
    expect(find.text('Flutter Developer'), findsOneWidget);
    expect(find.text('ali-mohamed-portfolio-pi.vercel.app'), findsOneWidget);
    expect(find.text('linkedin.com/in/ali-flutter-dev'), findsOneWidget);
    expect(find.text('github.com/AliMoo-space'), findsOneWidget);
  });

  testWidgets('exporting a backup saves valid JSON', (
    WidgetTester tester,
  ) async {
    await pumpPage(tester);
    await seed();
    await tester.tap(find.text('إنشاء نسخة احتياطية'));
    await tester.pumpAndSettle();
    expect(files.savedContent, isNotNull);
    expect(files.savedFileName, contains('.json'));
    final decoded = BackupCodec.decode(files.savedContent!);
    expect(decoded.transactions.length, 2);
    expect(find.text('تم حفظ النسخة الاحتياطية'), findsOneWidget);
  });

  testWidgets('exporting transactions CSV saves a CSV file', (
    WidgetTester tester,
  ) async {
    await pumpPage(tester);
    await seed();
    await tester.tap(find.text('تصدير المعاملات (CSV)'));
    await tester.pumpAndSettle();
    expect(files.savedFileName, contains('.csv'));
    expect(files.savedContent, contains('Salary'));
    expect(find.text('تم حفظ الملف'), findsOneWidget);
  });

  testWidgets('import asks for confirmation and restores the data',
      (WidgetTester tester) async {
    await pumpPage(tester);
    await seed();
    // Build a valid backup, then delete one transaction so the
    // restore has something to bring back.
    final repository = BackupRepositoryImpl(
      db,
      SettingsRepositoryImpl(await SharedPreferences.getInstance()),
    );
    final json = BackupCodec.encode(await repository.exportBackup());
    final txs = await db.select(db.transactions).get();
    await TransactionRepositoryImpl(db).deleteTransaction(txs.first.id);
    expect((await db.select(db.transactions).get()).length, 1);

    files.pickedContent = json;
    await tester.tap(find.text('استيراد نسخة احتياطية'));
    await tester.pumpAndSettle();
    // The warning dialog shows the file summary before anything
    // is replaced.
    expect(find.text('استيراد نسخة احتياطية؟'), findsOneWidget);
    expect(find.textContaining('2 معاملة'), findsOneWidget);
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();
    expect(find.text('تمت استعادة النسخة الاحتياطية'), findsOneWidget);
    expect((await db.select(db.transactions).get()).length, 2);
  });

  testWidgets('importing a corrupt file shows an error and changes nothing',
      (WidgetTester tester) async {
    await pumpPage(tester);
    await seed();
    files.pickedContent = 'this is not a backup';
    await tester.tap(find.text('استيراد نسخة احتياطية'));
    await tester.pumpAndSettle();
    expect(find.text('ملف النسخة الاحتياطية غير صالح.'), findsOneWidget);
    expect((await db.select(db.transactions).get()).length, 2);
  });

  testWidgets('clear all data asks first and wipes every table',
      (WidgetTester tester) async {
    await pumpPage(tester);
    await seed();
    expect((await db.select(db.transactions).get()).length, 2);
    expect((await db.select(db.categories).get()).length, 2);
    expect((await db.select(db.financialPeriods).get()).length, 1);

    await tester.tap(find.text('مسح كل البيانات'));
    await tester.pumpAndSettle();
    // The dialog spells out what is deleted and what survives.
    expect(find.textContaining('هيمسح كل حاجة'), findsOneWidget);
    expect(find.textContaining('هتفضل زي ما هي'), findsOneWidget);

    await tester.tap(find.text('امسح كل حاجة'));
    await tester.pumpAndSettle();
    expect(find.text('تم مسح كل البيانات'), findsOneWidget);
    expect((await db.select(db.financialPeriods).get()), isEmpty);
    expect((await db.select(db.transactions).get()), isEmpty);
    expect((await db.select(db.categories).get()), isEmpty);
  });

  testWidgets('cancelling the wipe dialog keeps all the data',
      (WidgetTester tester) async {
    await pumpPage(tester);
    await seed();

    await tester.tap(find.text('مسح كل البيانات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect((await db.select(db.transactions).get()).length, 2);
    expect((await db.select(db.categories).get()).length, 2);
    expect((await db.select(db.financialPeriods).get()).length, 1);
  });
}
