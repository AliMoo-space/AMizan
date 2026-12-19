import 'package:amizan/core/constants/app_constants.dart';
import 'package:amizan/core/di/injection.dart';
import 'package:amizan/core/services/external_link_service.dart';
import 'package:amizan/core/theme/app_theme.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/features/common/widgets/app_about_card.dart';
import 'package:amizan/features/common/widgets/app_brand_splash.dart';
import 'package:amizan/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../test_helpers.dart';

class _FakeExternalLinkService implements ExternalLinkService {
  _FakeExternalLinkService({this.result = true});

  bool result;
  final List<String> openedUrls = <String>[];

  @override
  Future<bool> openUrl(String url) async {
    openedUrls.add(url);
    return result;
  }
}

void main() {
  AppDatabase? db;

  tearDown(() async {
    if (db != null) {
      await tearDownTestApp(db!);
      db = null;
    } else {
      await getIt.reset();
    }
  });

  testWidgets(
    'AppBrandSplash displays AMizan and English-only Ali Mohamed in Arabic, then fades out',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          theme: AppTheme.light,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const AppBrandSplash(
            child: Scaffold(body: Center(child: Text('Dashboard'))),
          ),
        ),
      );

      // Mid-animation: splash is visible with AMizan and English-only Ali Mohamed.
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('AMizan'), findsOneWidget);
      expect(find.text('Ali Mohamed'), findsOneWidget);
      expect(find.text('علي محمد'), findsNothing);
      expect(find.text('تطوير'), findsOneWidget);

      // After animation settles, splash unmounts cleanly leaving the child.
      await tester.pumpAndSettle();
      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Ali Mohamed'), findsNothing);
    },
  );

  testWidgets(
    'AppAboutCard opens Portfolio, LinkedIn, and GitHub links and falls back to clipboard',
    (WidgetTester tester) async {
      final fakeLinks = _FakeExternalLinkService(result: true);
      await getIt.reset();
      getIt.registerSingleton<ExternalLinkService>(fakeLinks);

      String? copiedText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (
        MethodCall call,
      ) async {
        if (call.method == 'Clipboard.setData') {
          copiedText =
              (call.arguments as Map<dynamic, dynamic>)['text'] as String?;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          theme: AppTheme.light,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: AppAboutCard(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تطوير Ali Mohamed'), findsOneWidget);
      expect(find.text('علي محمد'), findsNothing);
      expect(find.text('معرض الأعمال'), findsOneWidget);
      expect(find.text('LinkedIn'), findsOneWidget);
      expect(find.text('GitHub'), findsOneWidget);

      // Tap all 3 links -> verify exact URLs are requested.
      await tester.tap(find.text('معرض الأعمال'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('LinkedIn'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('GitHub'));
      await tester.pumpAndSettle();

      expect(fakeLinks.openedUrls, <String>[
        AppConstants.developerPortfolioUrl,
        AppConstants.developerLinkedInUrl,
        AppConstants.developerGitHubUrl,
      ]);

      // When native open fails, it copies the URL to clipboard and shows toast.
      fakeLinks.result = false;
      await tester.tap(find.text('GitHub'));
      await tester.pump();
      expect(copiedText, AppConstants.developerGitHubUrl);
      expect(find.text('تم نسخ رابط GitHub'), findsOneWidget);

      // Drain toast animation timer.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'tapping Home brand lockup and Settings info icon opens the About sheet',
    (WidgetTester tester) async {
      db = await pumpTestApp(tester, localeCode: 'ar');

      // Home header shows subtle English-only developer byline.
      expect(find.text('تطوير Ali Mohamed'), findsOneWidget);

      // Tapping AMizan brand lockup opens About bottom sheet.
      await tester.tap(find.text('AMizan'));
      await tester.pumpAndSettle();
      expect(find.text('linkedin.com/in/ali-flutter-dev'), findsOneWidget);
      expect(find.text('github.com/AliMoo-space'), findsOneWidget);
      expect(
        find.text('ali-mohamed-portfolio-pi.vercel.app'),
        findsOneWidget,
      );

      // Dismiss sheet and open Settings info icon.
      Navigator.of(tester.element(find.text('LinkedIn'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('الإعدادات'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.info_outline_rounded));
      await tester.pumpAndSettle();
      expect(find.text('مشاركة تطبيق AMizan'), findsWidgets);
    },
  );
}
