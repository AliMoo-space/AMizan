import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/domain/services/biometric_lock_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../test_helpers.dart';

class FakeBiometricLockService implements BiometricLockService {
  bool available = true;
  bool authResult = true;
  int authCalls = 0;
  Completer<bool>? pendingAuth;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate({required String reason}) async {
    authCalls++;
    if (pendingAuth != null) {
      final completer = pendingAuth!;
      pendingAuth = null;
      return completer.future;
    }
    return authResult;
  }
}

void main() {
  AppDatabase? db;

  tearDown(() async {
    if (db != null) await tearDownTestApp(db!);
  });

  testWidgets('enabling the lock asks for authentication, then saves it',
      (WidgetTester tester) async {
    final fake = FakeBiometricLockService();
    db = await pumpTestApp(tester, biometricLockService: fake);
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    expect(find.text('قفل التطبيق بالبصمة'), findsOneWidget);
    final toggle = find.byType(SwitchListTile);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(fake.authCalls, 1);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    expect(
      (await SharedPreferences.getInstance()).getBool('biometric_lock'),
      isTrue,
    );
    expect(find.text('تم تفعيل قفل التطبيق'), findsOneWidget);
  });

  testWidgets('the lock cannot be enabled when no biometrics exist',
      (WidgetTester tester) async {
    final fake = FakeBiometricLockService()..available = false;
    db = await pumpTestApp(tester, biometricLockService: fake);
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    final toggle = find.byType(SwitchListTile);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(fake.authCalls, 0);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    expect(
      find.text('لا توجد بصمة أو قفل جهاز متاح على هذا الجهاز.'),
      findsOneWidget,
    );
  });

  testWidgets('a failed authentication keeps the lock off',
      (WidgetTester tester) async {
    final fake = FakeBiometricLockService()..authResult = false;
    db = await pumpTestApp(tester, biometricLockService: fake);
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    final toggle = find.byType(SwitchListTile);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    expect(
      (await SharedPreferences.getInstance()).getBool('biometric_lock'),
      isNot(true),
    );
  });

  testWidgets('the lock gate blocks the app until authentication passes',
      (WidgetTester tester) async {
    final fake = FakeBiometricLockService()..authResult = false;
    db = await pumpTestApp(
      tester,
      biometricLockService: fake,
      seed: (_) async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('biometric_lock', true);
      },
    );
    // The gate authenticates on launch; the fake fails, so the
    // locked screen is shown instead of the dashboard.
    expect(find.text('التطبيق مقفل'), findsOneWidget);
    expect(find.text('الرصيد المتاح'), findsNothing);
    fake.authResult = true;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('التطبيق مقفل'), findsNothing);
    expect(find.text('الرصيد المتاح'), findsOneWidget);
  });

  testWidgets(
      'backgrounding re-locks over pushed routes and preserves navigation state',
      (WidgetTester tester) async {
    final fake = FakeBiometricLockService()..authResult = true;
    db = await pumpTestApp(
      tester,
      biometricLockService: fake,
      seed: (_) async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('biometric_lock', true);
      },
    );
    expect(fake.authCalls, 1);

    // Navigate to Settings -> push Categories page.
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('التصنيفات'));
    await tester.pumpAndSettle();
    expect(find.text('التصنيفات'), findsOneWidget);

    // Simulate leaving the app to background, then returning with failed auth.
    fake.authResult = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    // Privacy curtain hides the pushed screen immediately for App Switcher.
    expect(find.text('التصنيفات'), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    // Returning from background re-enables frames with the lock screen active
    // before resumed even finishes.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('التطبيق مقفل'), findsOneWidget);
    expect(find.text('التصنيفات'), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(fake.authCalls, 2);
    expect(find.text('التطبيق مقفل'), findsOneWidget);
    expect(find.text('التصنيفات'), findsNothing);

    // Retry succeeds and returns straight to the pushed Categories page.
    fake.authResult = true;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(fake.authCalls, 3);
    expect(find.text('التطبيق مقفل'), findsNothing);
    expect(find.text('التصنيفات'), findsOneWidget);
  });

  testWidgets('enabling lock in Settings then backgrounding locks on return',
      (WidgetTester tester) async {
    final fake = FakeBiometricLockService();
    db = await pumpTestApp(tester, biometricLockService: fake);
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();

    final toggle = find.byType(SwitchListTile);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(fake.authCalls, 1);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);

    // Background and return: now the gate locks and prompts automatically.
    fake.authResult = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(fake.authCalls, 2);
    expect(find.text('التطبيق مقفل'), findsOneWidget);

    fake.authResult = true;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('التطبيق مقفل'), findsNothing);
    expect(find.text('قفل التطبيق بالبصمة'), findsOneWidget);
  });

  testWidgets(
      'transient inactive state obscures balances without requiring re-auth',
      (WidgetTester tester) async {
    final fake = FakeBiometricLockService()..authResult = true;
    db = await pumpTestApp(
      tester,
      biometricLockService: fake,
      seed: (_) async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('biometric_lock', true);
      },
    );
    expect(fake.authCalls, 1);
    expect(find.text('الرصيد المتاح'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('الرصيد المتاح'), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('الرصيد المتاح'), findsOneWidget);
    expect(fake.authCalls, 1);
  });

  testWidgets(
      'lifecycle pause during device PIN fallback does not re-lock after unlock',
      (WidgetTester tester) async {
    final completer = Completer<bool>();
    final fake = FakeBiometricLockService()..pendingAuth = completer;
    db = await pumpTestApp(
      tester,
      biometricLockService: fake,
      seed: (_) async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('biometric_lock', true);
      },
    );
    expect(fake.authCalls, 1);
    expect(find.text('التطبيق مقفل'), findsOneWidget);

    // System PIN screen pauses and resumes the Flutter activity while auth runs.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    completer.complete(true);
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(fake.authCalls, 1);
    expect(find.text('التطبيق مقفل'), findsNothing);
    expect(find.text('الرصيد المتاح'), findsOneWidget);
  });

  testWidgets(
      'shows unavailable message on lock screen when device credentials are removed',
      (WidgetTester tester) async {
    final fake = FakeBiometricLockService()..available = false;
    db = await pumpTestApp(
      tester,
      biometricLockService: fake,
      seed: (_) async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('biometric_lock', true);
      },
    );
    expect(fake.authCalls, 0);
    expect(find.text('التطبيق مقفل'), findsOneWidget);
    expect(
      find.text('لا توجد بصمة أو قفل جهاز متاح على هذا الجهاز.'),
      findsOneWidget,
    );
  });
}
