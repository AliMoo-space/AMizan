/// App-wide constants. No business logic lives here, only values.
abstract final class AppConstants {
  static const String defaultCurrencyCode = 'EGP';
  static const String defaultLanguageCode = 'ar';
  static const List<String> supportedCurrencyCodes = <String>[
    'EGP',
    'SAR',
    'USD',
    'EUR',
    'GBP',
  ];
  static const List<String> supportedLanguageCodes = <String>['ar', 'en'];

  static const String databaseName = 'expense_tracker';
  static const int databaseSchemaVersion = 3;

  // SharedPreferences keys (simple settings only).
  static const String prefsLocaleKey = 'locale';
  static const String prefsThemeKey = 'theme_mode';
  static const String prefsCurrencyKey = 'currency';
  static const String prefsBiometricLockKey = 'biometric_lock';
  static const String prefsHideBalanceKey = 'hide_balance';
  static const String prefsDefaultMonthlyBudgetKey =
      'default_monthly_budget_minor';
  static const String prefsDefaultOpeningBalanceKey =
      'default_opening_balance_minor';
  static const String prefsHiddenPresetCategoriesKey =
      'hidden_preset_categories';
  static const String prefsDefaultPaymentMethodSeededKey =
      'default_payment_method_seeded';
  static const String prefsPeriodEndPromptSnoozedKey =
      'period_end_prompt_snoozed';

  /// Current backup file format version. A restore only accepts files
  /// whose `schemaVersion` matches this number.
  static const int backupSchemaVersion = 1;

  static const String backupAppId = 'personal_expense_tracker';

  /// Display version shown in About & App Information sections.
  static const String appVersion = '1.0.0+1';

  // Developer identity & social profiles (name is intentionally English-only).
  static const String developerName = 'Ali Mohamed';
  static const String developerLinkedInUrl =
      'https://www.linkedin.com/in/ali-flutter-dev';
  static const String developerLinkedInDisplay =
      'linkedin.com/in/ali-flutter-dev';
  static const String developerGitHubUrl = 'https://github.com/AliMoo-space';
  static const String developerGitHubDisplay = 'github.com/AliMoo-space';
  static const String developerPortfolioUrl =
      'https://ali-mohamed-portfolio-pi.vercel.app';
  static const String developerPortfolioDisplay =
      'ali-mohamed-portfolio-pi.vercel.app';
}
