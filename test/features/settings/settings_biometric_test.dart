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

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate({required String reason}) async {
    authCalls++;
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
}
