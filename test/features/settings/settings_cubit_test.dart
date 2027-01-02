import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:amizan/core/errors/failures.dart';
import 'package:amizan/data/repositories/settings_repository_impl.dart';
import 'package:amizan/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('SettingsCubit loads defaults (Arabic, system theme, EGP)', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final cubit = SettingsCubit(SettingsRepositoryImpl(prefs));

    await cubit.load();
    expect(cubit.state.locale.languageCode, 'ar');
    expect(cubit.state.themeMode, ThemeMode.system);
    expect(cubit.state.currencyCode, 'EGP');

    await cubit.setCurrency('SAR');
    expect(cubit.state.currencyCode, 'SAR');
    expect(prefs.getString('currency'), 'SAR');

    await cubit.setCurrency('USD');
    expect(cubit.state.currencyCode, 'USD');
    expect(prefs.getString('currency'), 'USD');

    await cubit.setLocale(const Locale('en'));
    expect(cubit.state.locale.languageCode, 'en');
    expect(prefs.getString('locale'), 'en');

    await cubit.setThemeMode(ThemeMode.dark);
    expect(cubit.state.themeMode, ThemeMode.dark);
    expect(prefs.getString('theme_mode'), 'dark');

    expect(cubit.state.settings.biometricLockEnabled, isFalse);
    await cubit.setBiometricLockEnabled(true);
    expect(cubit.state.settings.biometricLockEnabled, isTrue);
    expect(prefs.getBool('biometric_lock'), isTrue);

    expect(cubit.state.hideBalance, isFalse);
    await cubit.toggleHideBalance();
    expect(cubit.state.hideBalance, isTrue);
    expect(prefs.getBool('hide_balance'), isTrue);
    await cubit.toggleHideBalance();
    expect(cubit.state.hideBalance, isFalse);
    expect(prefs.getBool('hide_balance'), isFalse);

    expect(cubit.state.defaultOpeningBalanceMinor, 0);
    await cubit.setDefaultOpeningBalance(750000);
    expect(cubit.state.defaultOpeningBalanceMinor, 750000);
    expect(prefs.getInt('default_opening_balance_minor'), 750000);
    await expectLater(
      () => cubit.setDefaultOpeningBalance(-1),
      throwsA(isA<ValidationFailure>()),
    );

    // Refresh reloads updated settings without losing state.
    await prefs.setInt('default_opening_balance_minor', 900000);
    await cubit.refresh();
    expect(cubit.state.defaultOpeningBalanceMinor, 900000);

    expect(cubit.state.defaultMonthlyBudgetMinor, 0);
    await cubit.setDefaultMonthlyBudget(1000000);
    expect(cubit.state.defaultMonthlyBudgetMinor, 1000000);
    expect(prefs.getInt('default_monthly_budget_minor'), 1000000);
    await expectLater(
      () => cubit.setDefaultMonthlyBudget(-1),
      throwsA(isA<ValidationFailure>()),
    );

    await cubit.close();
  });
}
