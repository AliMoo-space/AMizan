import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';

/// User preferences: locale, theme, display currency and the
/// optional biometric app lock.
///
/// The currency is display-only: changing it never converts or rewrites
/// stored transaction amounts.
class AppSettings extends Equatable {
  const AppSettings({
    required this.locale,
    required this.themeMode,
    required this.currencyCode,
    this.biometricLockEnabled = false,
    this.hideBalance = false,
    this.defaultMonthlyBudgetMinor = 0,
    this.defaultOpeningBalanceMinor = 0,
    this.defaultCashSeeded = false,
  });

  factory AppSettings.defaults() => const AppSettings(
    locale: Locale(AppConstants.defaultLanguageCode),
    themeMode: ThemeMode.system,
    currencyCode: AppConstants.defaultCurrencyCode,
  );

  final Locale locale;
  final ThemeMode themeMode;
  final String currencyCode;

  /// When true, the app asks for device authentication (biometric,
  /// or device PIN/pattern as fallback) on every launch.
  final bool biometricLockEnabled;

  /// When true, sensitive balance figures on the dashboard are masked.
  final bool hideBalance;

  /// Legacy / optional reference monthly salary/budget (minor units).
  /// Never automatically added to Available Balance.
  final int defaultMonthlyBudgetMinor;

  /// Latest user-defined default opening balance (minor units) used to
  /// initialize newly created periods (manual or automatic). Defaults to 0
  /// for first-time users and never retroactively modifies archived periods.
  final int defaultOpeningBalanceMinor;

  /// One-time flag recording whether the initial default Cash payment method
  /// has already been seeded so deleting Cash later is respected permanently.
  final bool defaultCashSeeded;

  AppSettings copyWith({
    Locale? locale,
    ThemeMode? themeMode,
    String? currencyCode,
    bool? biometricLockEnabled,
    bool? hideBalance,
    int? defaultMonthlyBudgetMinor,
    int? defaultOpeningBalanceMinor,
    bool? defaultCashSeeded,
  }) => AppSettings(
    locale: locale ?? this.locale,
    themeMode: themeMode ?? this.themeMode,
    currencyCode: currencyCode ?? this.currencyCode,
    biometricLockEnabled: biometricLockEnabled ?? this.biometricLockEnabled,
    hideBalance: hideBalance ?? this.hideBalance,
    defaultMonthlyBudgetMinor:
        defaultMonthlyBudgetMinor ?? this.defaultMonthlyBudgetMinor,
    defaultOpeningBalanceMinor:
        defaultOpeningBalanceMinor ?? this.defaultOpeningBalanceMinor,
    defaultCashSeeded: defaultCashSeeded ?? this.defaultCashSeeded,
  );

  @override
  List<Object?> get props => <Object?>[
    locale,
    themeMode,
    currencyCode,
    biometricLockEnabled,
    hideBalance,
    defaultMonthlyBudgetMinor,
    defaultOpeningBalanceMinor,
    defaultCashSeeded,
  ];
}
