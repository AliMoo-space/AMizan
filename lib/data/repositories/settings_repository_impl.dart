import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/services/period_rules.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<AppSettings> load() async {
    final languageCode =
        _prefs.getString(AppConstants.prefsLocaleKey) ??
        AppConstants.defaultLanguageCode;
    final themeName = _prefs.getString(AppConstants.prefsThemeKey);
    final currencyCode =
        _prefs.getString(AppConstants.prefsCurrencyKey) ??
        AppConstants.defaultCurrencyCode;
    return AppSettings(
      locale: Locale(languageCode),
      themeMode: _themeModeFromName(themeName),
      currencyCode: currencyCode,
      biometricLockEnabled:
          _prefs.getBool(AppConstants.prefsBiometricLockKey) ?? false,
      hideBalance: _prefs.getBool(AppConstants.prefsHideBalanceKey) ?? false,
      defaultMonthlyBudgetMinor:
          _prefs.getInt(AppConstants.prefsDefaultMonthlyBudgetKey) ?? 0,
      defaultOpeningBalanceMinor:
          _prefs.getInt(AppConstants.prefsDefaultOpeningBalanceKey) ?? 0,
      defaultCashSeeded:
          _prefs.getBool(AppConstants.prefsDefaultPaymentMethodSeededKey) ??
          false,
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    PeriodRules.validateBudgetMinor(settings.defaultMonthlyBudgetMinor);
    PeriodRules.validateOpeningBalanceMinor(
      settings.defaultOpeningBalanceMinor,
    );
    await _prefs.setString(
      AppConstants.prefsLocaleKey,
      settings.locale.languageCode,
    );
    await _prefs.setString(
      AppConstants.prefsThemeKey,
      settings.themeMode.name,
    );
    await _prefs.setString(
      AppConstants.prefsCurrencyKey,
      settings.currencyCode,
    );
    await _prefs.setBool(
      AppConstants.prefsBiometricLockKey,
      settings.biometricLockEnabled,
    );
    await _prefs.setBool(
      AppConstants.prefsHideBalanceKey,
      settings.hideBalance,
    );
    await _prefs.setInt(
      AppConstants.prefsDefaultMonthlyBudgetKey,
      settings.defaultMonthlyBudgetMinor,
    );
    await _prefs.setInt(
      AppConstants.prefsDefaultOpeningBalanceKey,
      settings.defaultOpeningBalanceMinor,
    );
    await _prefs.setBool(
      AppConstants.prefsDefaultPaymentMethodSeededKey,
      settings.defaultCashSeeded,
    );
  }

  ThemeMode _themeModeFromName(String? name) => switch (name) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
}
