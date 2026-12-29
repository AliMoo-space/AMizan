import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en')
  ];

  /// No description provided for @aboutDeveloperBuiltByLabel.
  ///
  /// In en, this message translates to:
  /// **'BUILT BY'**
  String get aboutDeveloperBuiltByLabel;

  /// No description provided for @aboutDeveloperByline.
  ///
  /// In en, this message translates to:
  /// **'by Ali Mohamed'**
  String get aboutDeveloperByline;

  /// No description provided for @aboutDeveloperConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect & Links'**
  String get aboutDeveloperConnectTitle;

  /// No description provided for @aboutDeveloperCredit.
  ///
  /// In en, this message translates to:
  /// **'Developed by Ali Mohamed'**
  String get aboutDeveloperCredit;

  /// No description provided for @aboutDeveloperRole.
  ///
  /// In en, this message translates to:
  /// **'Flutter Developer'**
  String get aboutDeveloperRole;

  /// No description provided for @aboutLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'{label} link copied'**
  String aboutLinkCopied(Object label);

  /// No description provided for @aboutLinkGitHub.
  ///
  /// In en, this message translates to:
  /// **'GitHub'**
  String get aboutLinkGitHub;

  /// No description provided for @aboutLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to open · Hold to copy'**
  String get aboutLinkHint;

  /// No description provided for @aboutLinkLinkedIn.
  ///
  /// In en, this message translates to:
  /// **'LinkedIn'**
  String get aboutLinkLinkedIn;

  /// No description provided for @aboutLinkPortfolio.
  ///
  /// In en, this message translates to:
  /// **'Portfolio'**
  String get aboutLinkPortfolio;

  /// No description provided for @aboutShareApp.
  ///
  /// In en, this message translates to:
  /// **'Share AMizan'**
  String get aboutShareApp;

  /// No description provided for @aboutShareMessage.
  ///
  /// In en, this message translates to:
  /// **'Try AMizan — an offline-first personal finance & projects tracker by Ali Mohamed.\nPortfolio: https://ali-mohamed-portfolio-pi.vercel.app'**
  String get aboutShareMessage;

  /// No description provided for @aboutSheetTooltip.
  ///
  /// In en, this message translates to:
  /// **'About AMizan & developer'**
  String get aboutSheetTooltip;

  /// No description provided for @aboutSplashTagline.
  ///
  /// In en, this message translates to:
  /// **'Private offline-first finance tracker'**
  String get aboutSplashTagline;

  /// No description provided for @accumulatedSavings.
  ///
  /// In en, this message translates to:
  /// **'Accumulated savings'**
  String get accumulatedSavings;

  /// No description provided for @actualBalance.
  ///
  /// In en, this message translates to:
  /// **'Actual balance'**
  String get actualBalance;

  /// No description provided for @appLockBody.
  ///
  /// In en, this message translates to:
  /// **'Authenticate to see your data.'**
  String get appLockBody;

  /// No description provided for @appLockReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock the app to see your expenses'**
  String get appLockReason;

  /// No description provided for @appLockRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get appLockRetry;

  /// No description provided for @appLockTitle.
  ///
  /// In en, this message translates to:
  /// **'App locked'**
  String get appLockTitle;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'AMizan'**
  String get appTitle;

  /// No description provided for @availableBalance.
  ///
  /// In en, this message translates to:
  /// **'Available balance'**
  String get availableBalance;

  /// No description provided for @categoriesAddExpense.
  ///
  /// In en, this message translates to:
  /// **'New expense category'**
  String get categoriesAddExpense;

  /// No description provided for @categoriesAddIncome.
  ///
  /// In en, this message translates to:
  /// **'New income category'**
  String get categoriesAddIncome;

  /// No description provided for @categoriesAddSavings.
  ///
  /// In en, this message translates to:
  /// **'New savings category'**
  String get categoriesAddSavings;

  /// No description provided for @categoriesAddTitle.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get categoriesAddTitle;

  /// No description provided for @categoriesColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get categoriesColor;

  /// No description provided for @categoriesDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This category will be deleted.'**
  String get categoriesDeleteBody;

  /// No description provided for @categoriesDeleteNeedsReplacement.
  ///
  /// In en, this message translates to:
  /// **'This category is used by {count} transactions, and there is no other category of this type to move them to. Create a replacement category first, then delete this one.'**
  String categoriesDeleteNeedsReplacement(Object count);

  /// No description provided for @categoriesDeleteNeedsReplacementRecurring.
  ///
  /// In en, this message translates to:
  /// **'This category is used by {count} recurring rules, and there is no other category of this type to move them to. Create a replacement category first, then delete this one.'**
  String categoriesDeleteNeedsReplacementRecurring(Object count);

  /// No description provided for @categoriesDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete category?'**
  String get categoriesDeleteTitle;

  /// No description provided for @categoriesDeleteWithMixedUsage.
  ///
  /// In en, this message translates to:
  /// **'This category is used by {transactions} transactions and {recurring} recurring rules. Choose a category to move them to.'**
  String categoriesDeleteWithMixedUsage(Object recurring, Object transactions);

  /// No description provided for @categoriesDeleteWithRecurring.
  ///
  /// In en, this message translates to:
  /// **'This category is used by {count} recurring rules. Choose a category to move them to.'**
  String categoriesDeleteWithRecurring(Object count);

  /// No description provided for @categoriesDeleteWithTransactions.
  ///
  /// In en, this message translates to:
  /// **'This category is used by {count} transactions. Choose a category to move them to.'**
  String categoriesDeleteWithTransactions(Object count);

  /// No description provided for @categoriesDeleted.
  ///
  /// In en, this message translates to:
  /// **'Category deleted'**
  String get categoriesDeleted;

  /// No description provided for @categoriesEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get categoriesEditTitle;

  /// No description provided for @categoriesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create your first category to organize your spending — for example Food or Transport.'**
  String get categoriesEmptyBody;

  /// No description provided for @categoriesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No categories yet'**
  String get categoriesEmptyTitle;

  /// No description provided for @categoriesExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense categories'**
  String get categoriesExpense;

  /// No description provided for @categoriesIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get categoriesIcon;

  /// No description provided for @categoriesIncome.
  ///
  /// In en, this message translates to:
  /// **'Income categories'**
  String get categoriesIncome;

  /// No description provided for @categoriesMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move transactions to'**
  String get categoriesMoveTo;

  /// No description provided for @categoriesName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get categoriesName;

  /// No description provided for @categoriesPresetBadge.
  ///
  /// In en, this message translates to:
  /// **'Quick preset'**
  String get categoriesPresetBadge;

  /// No description provided for @categoriesPresetsRestored.
  ///
  /// In en, this message translates to:
  /// **'Hidden preset categories restored'**
  String get categoriesPresetsRestored;

  /// No description provided for @categoriesRestorePresets.
  ///
  /// In en, this message translates to:
  /// **'Restore hidden presets ({count})'**
  String categoriesRestorePresets(Object count);

  /// No description provided for @categoriesSaved.
  ///
  /// In en, this message translates to:
  /// **'Category saved'**
  String get categoriesSaved;

  /// No description provided for @categoriesSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings categories'**
  String get categoriesSavings;

  /// No description provided for @categoriesSectionEmpty.
  ///
  /// In en, this message translates to:
  /// **'No categories in this section yet.'**
  String get categoriesSectionEmpty;

  /// No description provided for @categoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesTitle;

  /// No description provided for @categoriesUsedBy.
  ///
  /// In en, this message translates to:
  /// **'{count} transactions'**
  String categoriesUsedBy(Object count);

  /// No description provided for @categoriesUsedByRecurring.
  ///
  /// In en, this message translates to:
  /// **'{count} recurring'**
  String categoriesUsedByRecurring(Object count);

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @commonAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get commonAll;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get commonConfirm;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get commonSearch;

  /// No description provided for @commonShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get commonShare;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @currencyNameEGP.
  ///
  /// In en, this message translates to:
  /// **'Egyptian Pound (EGP)'**
  String get currencyNameEGP;

  /// No description provided for @currencyNameEUR.
  ///
  /// In en, this message translates to:
  /// **'Euro (EUR)'**
  String get currencyNameEUR;

  /// No description provided for @currencyNameGBP.
  ///
  /// In en, this message translates to:
  /// **'British Pound (GBP)'**
  String get currencyNameGBP;

  /// No description provided for @currencyNameUSD.
  ///
  /// In en, this message translates to:
  /// **'US Dollar (USD)'**
  String get currencyNameUSD;

  /// No description provided for @dataManagementAboutBody.
  ///
  /// In en, this message translates to:
  /// **'AMizan — an offline-first personal finance app for managing your money. Your data stays on your device only and is never sent to any server.'**
  String get dataManagementAboutBody;

  /// No description provided for @dataManagementAboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About the app'**
  String get dataManagementAboutTitle;

  /// No description provided for @dataManagementBackupBody.
  ///
  /// In en, this message translates to:
  /// **'A backup is a JSON file with all your data: periods, transactions, categories, projects, savings goals, recurring transactions, payment methods and settings. Keep it somewhere safe — anyone with the file can read your financial data.'**
  String get dataManagementBackupBody;

  /// No description provided for @dataManagementBackupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get dataManagementBackupSaved;

  /// No description provided for @dataManagementBackupShared.
  ///
  /// In en, this message translates to:
  /// **'Share sheet opened'**
  String get dataManagementBackupShared;

  /// No description provided for @dataManagementBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get dataManagementBackupTitle;

  /// No description provided for @dataManagementClearAllBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes everything: financial periods, transactions, categories, projects, savings goals and their history, recurring transactions and payment methods. Your settings (currency, language, theme) stay as they are. This cannot be undone.'**
  String get dataManagementClearAllBody;

  /// No description provided for @dataManagementClearAllConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete everything'**
  String get dataManagementClearAllConfirm;

  /// No description provided for @dataManagementClearAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear all data'**
  String get dataManagementClearAllTitle;

  /// No description provided for @dataManagementCleared.
  ///
  /// In en, this message translates to:
  /// **'All data cleared'**
  String get dataManagementCleared;

  /// No description provided for @dataManagementDangerTitle.
  ///
  /// In en, this message translates to:
  /// **'Danger zone'**
  String get dataManagementDangerTitle;

  /// No description provided for @dataManagementExportBackup.
  ///
  /// In en, this message translates to:
  /// **'Create a backup'**
  String get dataManagementExportBackup;

  /// No description provided for @dataManagementExportCsvTitle.
  ///
  /// In en, this message translates to:
  /// **'CSV export'**
  String get dataManagementExportCsvTitle;

  /// No description provided for @dataManagementExportPeriods.
  ///
  /// In en, this message translates to:
  /// **'Export periods report (CSV)'**
  String get dataManagementExportPeriods;

  /// No description provided for @dataManagementExportTransactions.
  ///
  /// In en, this message translates to:
  /// **'Export transactions (CSV)'**
  String get dataManagementExportTransactions;

  /// No description provided for @dataManagementExported.
  ///
  /// In en, this message translates to:
  /// **'File saved'**
  String get dataManagementExported;

  /// No description provided for @dataManagementImportBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup'**
  String get dataManagementImportBackup;

  /// No description provided for @dataManagementImportBody.
  ///
  /// In en, this message translates to:
  /// **'All your current data will be replaced with the backup\'s data. This cannot be undone after confirming.'**
  String get dataManagementImportBody;

  /// No description provided for @dataManagementImportDone.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get dataManagementImportDone;

  /// No description provided for @dataManagementImportSummary.
  ///
  /// In en, this message translates to:
  /// **'Backup from {date} — {periods} periods, {transactions} transactions.'**
  String dataManagementImportSummary(
      Object date, Object periods, Object transactions);

  /// No description provided for @dataManagementImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup?'**
  String get dataManagementImportTitle;

  /// No description provided for @dataManagementPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'The app collects no personal data, uses no analytics or tracking, and never logs your amounts. Backup files are private financial data — keep them somewhere safe.'**
  String get dataManagementPrivacyBody;

  /// No description provided for @dataManagementPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get dataManagementPrivacyTitle;

  /// No description provided for @dataManagementShareBackup.
  ///
  /// In en, this message translates to:
  /// **'Share a backup'**
  String get dataManagementShareBackup;

  /// No description provided for @dataManagementTitle.
  ///
  /// In en, this message translates to:
  /// **'Data management'**
  String get dataManagementTitle;

  /// No description provided for @dataManagementVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String dataManagementVersion(Object version);

  /// No description provided for @earlyCloseContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue early closing'**
  String get earlyCloseContinue;

  /// No description provided for @earlyCloseWarningBody.
  ///
  /// In en, this message translates to:
  /// **'This period is scheduled to end on {scheduledDate}. Are you sure you want to close it early?'**
  String earlyCloseWarningBody(Object scheduledDate);

  /// No description provided for @earlyCloseWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Close period early?'**
  String get earlyCloseWarningTitle;

  /// No description provided for @errorAmountTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The amount is too large'**
  String get errorAmountTooLarge;

  /// No description provided for @errorBackupFile.
  ///
  /// In en, this message translates to:
  /// **'Could not access the file.'**
  String get errorBackupFile;

  /// No description provided for @errorBackupInvalid.
  ///
  /// In en, this message translates to:
  /// **'The backup file is not valid.'**
  String get errorBackupInvalid;

  /// No description provided for @errorBackupReference.
  ///
  /// In en, this message translates to:
  /// **'The backup has broken links between its data.'**
  String get errorBackupReference;

  /// No description provided for @errorBackupVersion.
  ///
  /// In en, this message translates to:
  /// **'This backup version is not compatible with this app.'**
  String get errorBackupVersion;

  /// No description provided for @errorCategoryAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'A category with this name already exists'**
  String get errorCategoryAlreadyExists;

  /// No description provided for @errorCategoryHasTransactions.
  ///
  /// In en, this message translates to:
  /// **'This category is used by transactions. Create a replacement category of the same type and move them to it first.'**
  String get errorCategoryHasTransactions;

  /// No description provided for @errorCategoryMoveTargetInvalid.
  ///
  /// In en, this message translates to:
  /// **'The replacement category is not valid'**
  String get errorCategoryMoveTargetInvalid;

  /// No description provided for @errorCategoryNameRequired.
  ///
  /// In en, this message translates to:
  /// **'A category name is required'**
  String get errorCategoryNameRequired;

  /// No description provided for @errorCategoryNotFound.
  ///
  /// In en, this message translates to:
  /// **'Category not found'**
  String get errorCategoryNotFound;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred'**
  String get errorGeneric;

  /// No description provided for @errorPaymentMethodAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'A payment method with this name already exists'**
  String get errorPaymentMethodAlreadyExists;

  /// No description provided for @errorPaymentMethodNameRequired.
  ///
  /// In en, this message translates to:
  /// **'A payment method name is required'**
  String get errorPaymentMethodNameRequired;

  /// No description provided for @errorPaymentMethodNotFound.
  ///
  /// In en, this message translates to:
  /// **'Payment method not found'**
  String get errorPaymentMethodNotFound;

  /// No description provided for @errorPeriodAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'A financial period already exists'**
  String get errorPeriodAlreadyExists;

  /// No description provided for @errorPeriodBudgetNegative.
  ///
  /// In en, this message translates to:
  /// **'The monthly budget cannot be negative'**
  String get errorPeriodBudgetNegative;

  /// No description provided for @errorPeriodCloseBeforeLastTransaction.
  ///
  /// In en, this message translates to:
  /// **'The closing date cannot be earlier than the last transaction in this period'**
  String get errorPeriodCloseBeforeLastTransaction;

  /// No description provided for @errorPeriodClosedBudgetImmutable.
  ///
  /// In en, this message translates to:
  /// **'Cannot change the budget of a closed period'**
  String get errorPeriodClosedBudgetImmutable;

  /// No description provided for @errorPeriodClosedOpeningBalanceImmutable.
  ///
  /// In en, this message translates to:
  /// **'Cannot change the opening balance of a closed period'**
  String get errorPeriodClosedOpeningBalanceImmutable;

  /// No description provided for @errorPeriodEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The end date is before the start date'**
  String get errorPeriodEndBeforeStart;

  /// No description provided for @errorPeriodHasTransactions.
  ///
  /// In en, this message translates to:
  /// **'This period has transactions and cannot be deleted'**
  String get errorPeriodHasTransactions;

  /// No description provided for @errorPeriodNameRequired.
  ///
  /// In en, this message translates to:
  /// **'A period name is required'**
  String get errorPeriodNameRequired;

  /// No description provided for @errorPeriodNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'The period name is too long (120 characters maximum)'**
  String get errorPeriodNameTooLong;

  /// No description provided for @errorPeriodNewStartBeforePreviousEnd.
  ///
  /// In en, this message translates to:
  /// **'The new period must start after the previous period ends'**
  String get errorPeriodNewStartBeforePreviousEnd;

  /// No description provided for @errorPeriodNoActive.
  ///
  /// In en, this message translates to:
  /// **'There is no active financial period'**
  String get errorPeriodNoActive;

  /// No description provided for @errorPeriodNotFound.
  ///
  /// In en, this message translates to:
  /// **'Financial period not found'**
  String get errorPeriodNotFound;

  /// No description provided for @errorPeriodOpeningBalanceNegative.
  ///
  /// In en, this message translates to:
  /// **'The opening balance cannot be negative'**
  String get errorPeriodOpeningBalanceNegative;

  /// No description provided for @errorPeriodOverlapsExisting.
  ///
  /// In en, this message translates to:
  /// **'The new period overlaps an existing period'**
  String get errorPeriodOverlapsExisting;

  /// No description provided for @errorProjectClosedImmutable.
  ///
  /// In en, this message translates to:
  /// **'Closed projects cannot be modified'**
  String get errorProjectClosedImmutable;

  /// No description provided for @errorProjectEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'Closing date cannot be before start date'**
  String get errorProjectEndBeforeStart;

  /// No description provided for @errorProjectEntryAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Amount must be greater than zero'**
  String get errorProjectEntryAmountInvalid;

  /// No description provided for @errorProjectEntryNotFound.
  ///
  /// In en, this message translates to:
  /// **'Entry not found'**
  String get errorProjectEntryNotFound;

  /// No description provided for @errorProjectEntryTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Title is required'**
  String get errorProjectEntryTitleRequired;

  /// No description provided for @errorProjectEntryTypeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid entry type'**
  String get errorProjectEntryTypeInvalid;

  /// No description provided for @errorProjectInsufficientBalance.
  ///
  /// In en, this message translates to:
  /// **'Amount exceeds the available balance in this project box'**
  String get errorProjectInsufficientBalance;

  /// No description provided for @errorProjectMemberAgreedInvalid.
  ///
  /// In en, this message translates to:
  /// **'Agreed amount must be greater than zero'**
  String get errorProjectMemberAgreedInvalid;

  /// No description provided for @errorProjectMemberNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Member name is required'**
  String get errorProjectMemberNameRequired;

  /// No description provided for @errorProjectMemberNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Member name is too long (120 characters maximum)'**
  String get errorProjectMemberNameTooLong;

  /// No description provided for @errorProjectMemberNotFound.
  ///
  /// In en, this message translates to:
  /// **'Team member not found'**
  String get errorProjectMemberNotFound;

  /// No description provided for @errorProjectNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Project name is required'**
  String get errorProjectNameRequired;

  /// No description provided for @errorProjectNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Project name is too long (120 characters maximum)'**
  String get errorProjectNameTooLong;

  /// No description provided for @errorProjectNotFound.
  ///
  /// In en, this message translates to:
  /// **'Project not found'**
  String get errorProjectNotFound;

  /// No description provided for @errorProjectTargetInvalid.
  ///
  /// In en, this message translates to:
  /// **'Agreed project value must be greater than zero'**
  String get errorProjectTargetInvalid;

  /// No description provided for @errorProjectTransferAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Transfer amount must be valid'**
  String get errorProjectTransferAmountInvalid;

  /// No description provided for @errorRecurringAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'The amount is not valid'**
  String get errorRecurringAmountInvalid;

  /// No description provided for @errorRecurringCategoryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get errorRecurringCategoryRequired;

  /// No description provided for @errorRecurringEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The end date is before the start date'**
  String get errorRecurringEndBeforeStart;

  /// No description provided for @errorRecurringNotFound.
  ///
  /// In en, this message translates to:
  /// **'Recurring transaction not found'**
  String get errorRecurringNotFound;

  /// No description provided for @errorRecurringTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'A title is required'**
  String get errorRecurringTitleRequired;

  /// No description provided for @errorSavingsAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'The amount is not valid'**
  String get errorSavingsAmountInvalid;

  /// No description provided for @errorSavingsInsufficient.
  ///
  /// In en, this message translates to:
  /// **'The amount is more than the saved balance'**
  String get errorSavingsInsufficient;

  /// No description provided for @errorSavingsNameRequired.
  ///
  /// In en, this message translates to:
  /// **'A goal name is required'**
  String get errorSavingsNameRequired;

  /// No description provided for @errorSavingsNotFound.
  ///
  /// In en, this message translates to:
  /// **'Savings goal not found'**
  String get errorSavingsNotFound;

  /// No description provided for @errorSavingsTargetInvalid.
  ///
  /// In en, this message translates to:
  /// **'The target amount is not valid'**
  String get errorSavingsTargetInvalid;

  /// No description provided for @errorTransactionAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'The amount is not valid'**
  String get errorTransactionAmountInvalid;

  /// No description provided for @errorTransactionCategoryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get errorTransactionCategoryRequired;

  /// No description provided for @errorTransactionNoPeriodForDate.
  ///
  /// In en, this message translates to:
  /// **'No financial period covers this date'**
  String get errorTransactionNoPeriodForDate;

  /// No description provided for @errorTransactionNotFound.
  ///
  /// In en, this message translates to:
  /// **'Transaction not found'**
  String get errorTransactionNotFound;

  /// No description provided for @errorTransactionTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'A title is required'**
  String get errorTransactionTitleRequired;

  /// No description provided for @homeAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get homeAddExpense;

  /// No description provided for @homeAddFirstTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add your first transaction'**
  String get homeAddFirstTransaction;

  /// No description provided for @homeAddIncome.
  ///
  /// In en, this message translates to:
  /// **'Add income'**
  String get homeAddIncome;

  /// No description provided for @homeBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get homeBudgetTitle;

  /// No description provided for @homeCurrentPeriodSavings.
  ///
  /// In en, this message translates to:
  /// **'This period'**
  String get homeCurrentPeriodSavings;

  /// No description provided for @homeEditOpeningBalanceHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to edit opening balance'**
  String get homeEditOpeningBalanceHint;

  /// No description provided for @homeExpensesByCategory.
  ///
  /// In en, this message translates to:
  /// **'Expenses by category'**
  String get homeExpensesByCategory;

  /// No description provided for @homeExpensesChart.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get homeExpensesChart;

  /// No description provided for @homeGreetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get homeGreetingEvening;

  /// No description provided for @homeGreetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get homeGreetingMorning;

  /// No description provided for @homeHideBalance.
  ///
  /// In en, this message translates to:
  /// **'Hide balance'**
  String get homeHideBalance;

  /// No description provided for @homeHistoryButton.
  ///
  /// In en, this message translates to:
  /// **'Financial history'**
  String get homeHistoryButton;

  /// No description provided for @homeNewPeriodReadyBadge.
  ///
  /// In en, this message translates to:
  /// **'New period ready'**
  String get homeNewPeriodReadyBadge;

  /// No description provided for @homeNoExpensesYet.
  ///
  /// In en, this message translates to:
  /// **'No expenses in this period yet'**
  String get homeNoExpensesYet;

  /// No description provided for @homePeriodDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} days left'**
  String homePeriodDaysLeft(Object count);

  /// No description provided for @homePeriodEndsToday.
  ///
  /// In en, this message translates to:
  /// **'Ends today'**
  String get homePeriodEndsToday;

  /// No description provided for @homePeriodStartsOn.
  ///
  /// In en, this message translates to:
  /// **'Starts {date}'**
  String homePeriodStartsOn(Object date);

  /// No description provided for @homePreviousSavings.
  ///
  /// In en, this message translates to:
  /// **'Previous periods'**
  String get homePreviousSavings;

  /// No description provided for @homeRecentTransactions.
  ///
  /// In en, this message translates to:
  /// **'Recent transactions'**
  String get homeRecentTransactions;

  /// No description provided for @homeResetButton.
  ///
  /// In en, this message translates to:
  /// **'Reset financial period'**
  String get homeResetButton;

  /// No description provided for @homeSavingsGoalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings goals'**
  String get homeSavingsGoalsTitle;

  /// No description provided for @homeSavingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get homeSavingsTitle;

  /// No description provided for @homeShowBalance.
  ///
  /// In en, this message translates to:
  /// **'Show balance'**
  String get homeShowBalance;

  /// No description provided for @homeSpentToday.
  ///
  /// In en, this message translates to:
  /// **'Spent today'**
  String get homeSpentToday;

  /// No description provided for @homeStartPeriodButton.
  ///
  /// In en, this message translates to:
  /// **'Start your first financial period'**
  String get homeStartPeriodButton;

  /// No description provided for @homeSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Money summary'**
  String get homeSummaryTitle;

  /// No description provided for @homeViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get homeViewAll;

  /// No description provided for @homeWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Your money moves in financial periods you start yourself — add your income and expenses, and always know where you stand.'**
  String get homeWelcomeBody;

  /// No description provided for @homeWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Start tracking your money'**
  String get homeWelcomeTitle;

  /// No description provided for @homeZeroTransactionsBody.
  ///
  /// In en, this message translates to:
  /// **'Your opening balance is {amount}. Add your first transaction to start tracking this period.'**
  String homeZeroTransactionsBody(Object amount);

  /// No description provided for @homeZeroTransactionsBudgetBody.
  ///
  /// In en, this message translates to:
  /// **'Your period budget is {amount}. Add your first transaction to start tracking this period.'**
  String homeZeroTransactionsBudgetBody(Object amount);

  /// No description provided for @homeZeroTransactionsTitle.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get homeZeroTransactionsTitle;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get navProjects;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navStatistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get navStatistics;

  /// No description provided for @navTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get navTransactions;

  /// No description provided for @paymentMethodsAddTitle.
  ///
  /// In en, this message translates to:
  /// **'New payment method'**
  String get paymentMethodsAddTitle;

  /// No description provided for @paymentMethodsDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get paymentMethodsDisabled;

  /// No description provided for @paymentMethodsEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit payment method'**
  String get paymentMethodsEditTitle;

  /// No description provided for @paymentMethodsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add your first payment method — for example Cash or your bank account.'**
  String get paymentMethodsEmptyBody;

  /// No description provided for @paymentMethodsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No payment methods yet'**
  String get paymentMethodsEmptyTitle;

  /// No description provided for @paymentMethodsName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get paymentMethodsName;

  /// No description provided for @paymentMethodsSaved.
  ///
  /// In en, this message translates to:
  /// **'Payment method saved'**
  String get paymentMethodsSaved;

  /// No description provided for @paymentMethodsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get paymentMethodsTitle;

  /// No description provided for @paymentMethodsType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get paymentMethodsType;

  /// No description provided for @paymentMethodsTypeBank.
  ///
  /// In en, this message translates to:
  /// **'Bank Account'**
  String get paymentMethodsTypeBank;

  /// No description provided for @paymentMethodsTypeCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get paymentMethodsTypeCash;

  /// No description provided for @paymentMethodsTypeCredit.
  ///
  /// In en, this message translates to:
  /// **'Credit Card'**
  String get paymentMethodsTypeCredit;

  /// No description provided for @paymentMethodsTypeDebit.
  ///
  /// In en, this message translates to:
  /// **'Debit Card'**
  String get paymentMethodsTypeDebit;

  /// No description provided for @paymentMethodsTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get paymentMethodsTypeOther;

  /// No description provided for @paymentMethodsTypeWallet.
  ///
  /// In en, this message translates to:
  /// **'Mobile Wallet'**
  String get paymentMethodsTypeWallet;

  /// No description provided for @periodActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get periodActive;

  /// No description provided for @periodBudgetUpdated.
  ///
  /// In en, this message translates to:
  /// **'Period budget updated'**
  String get periodBudgetUpdated;

  /// No description provided for @periodClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get periodClosed;

  /// No description provided for @periodCurrentOpeningBalance.
  ///
  /// In en, this message translates to:
  /// **'Current opening balance'**
  String get periodCurrentOpeningBalance;

  /// No description provided for @periodDeleteActiveNote.
  ///
  /// In en, this message translates to:
  /// **'This is the active period. After deleting it there will be no active period, and Home returns to the welcome screen.'**
  String get periodDeleteActiveNote;

  /// No description provided for @periodDeleteBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'This period has {count} transactions. Transactions are never deleted with a period — delete the transactions first or keep the period.'**
  String periodDeleteBlockedBody(Object count);

  /// No description provided for @periodDeleteBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'This period cannot be deleted'**
  String get periodDeleteBlockedTitle;

  /// No description provided for @periodDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This period will be deleted permanently. This cannot be undone.'**
  String get periodDeleteBody;

  /// No description provided for @periodDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete period?'**
  String get periodDeleteTitle;

  /// No description provided for @periodDeleted.
  ///
  /// In en, this message translates to:
  /// **'Period deleted'**
  String get periodDeleted;

  /// No description provided for @periodEditBudgetBody.
  ///
  /// In en, this message translates to:
  /// **'Changes only this active period\'s budget. Your default monthly salary and archived periods will not change.'**
  String get periodEditBudgetBody;

  /// No description provided for @periodEditBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit period budget'**
  String get periodEditBudgetTitle;

  /// No description provided for @periodEditOpeningBalanceBody.
  ///
  /// In en, this message translates to:
  /// **'Updates this active period\'s opening balance and saves it as the default starting balance for future periods. Transactions, savings, and archived periods will not change.'**
  String get periodEditOpeningBalanceBody;

  /// No description provided for @periodEditOpeningBalanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit opening balance'**
  String get periodEditOpeningBalanceTitle;

  /// No description provided for @periodEndAction.
  ///
  /// In en, this message translates to:
  /// **'End period'**
  String get periodEndAction;

  /// No description provided for @periodEndAndStartNew.
  ///
  /// In en, this message translates to:
  /// **'End period & start new'**
  String get periodEndAndStartNew;

  /// No description provided for @periodEndDate.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get periodEndDate;

  /// No description provided for @periodExpense.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get periodExpense;

  /// No description provided for @periodHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Financial history'**
  String get periodHistoryTitle;

  /// No description provided for @periodIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get periodIncome;

  /// No description provided for @periodMonthlyBudget.
  ///
  /// In en, this message translates to:
  /// **'Monthly budget / salary'**
  String get periodMonthlyBudget;

  /// No description provided for @periodName.
  ///
  /// In en, this message translates to:
  /// **'Period name'**
  String get periodName;

  /// No description provided for @periodNet.
  ///
  /// In en, this message translates to:
  /// **'Period net'**
  String get periodNet;

  /// No description provided for @periodNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get periodNotes;

  /// No description provided for @periodOpenEnded.
  ///
  /// In en, this message translates to:
  /// **'Open-ended'**
  String get periodOpenEnded;

  /// No description provided for @periodOpeningBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get periodOpeningBalance;

  /// No description provided for @periodOpeningBalanceUpdated.
  ///
  /// In en, this message translates to:
  /// **'Opening balance updated'**
  String get periodOpeningBalanceUpdated;

  /// No description provided for @periodRemainingBudget.
  ///
  /// In en, this message translates to:
  /// **'Remaining budget'**
  String get periodRemainingBudget;

  /// No description provided for @periodRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename period'**
  String get periodRenameTitle;

  /// No description provided for @periodRenamed.
  ///
  /// In en, this message translates to:
  /// **'Period renamed'**
  String get periodRenamed;

  /// No description provided for @periodSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get periodSavings;

  /// No description provided for @periodScheduledEndDate.
  ///
  /// In en, this message translates to:
  /// **'Scheduled end date'**
  String get periodScheduledEndDate;

  /// No description provided for @periodStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get periodStartDate;

  /// No description provided for @periodTransactionCount.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get periodTransactionCount;

  /// No description provided for @periodUpdateDefaultSalary.
  ///
  /// In en, this message translates to:
  /// **'Save as default monthly salary'**
  String get periodUpdateDefaultSalary;

  /// No description provided for @periodsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'No financial periods yet. Start your first period.'**
  String get periodsEmptyBody;

  /// No description provided for @periodsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No financial periods'**
  String get periodsEmptyTitle;

  /// No description provided for @periodsTitle.
  ///
  /// In en, this message translates to:
  /// **'Financial periods'**
  String get periodsTitle;

  /// No description provided for @projectAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get projectAddExpense;

  /// No description provided for @projectAddPayment.
  ///
  /// In en, this message translates to:
  /// **'Add payment'**
  String get projectAddPayment;

  /// No description provided for @projectAvailableBox.
  ///
  /// In en, this message translates to:
  /// **'Available in project box'**
  String get projectAvailableBox;

  /// No description provided for @projectClientHint.
  ///
  /// In en, this message translates to:
  /// **'Client or partner name'**
  String get projectClientHint;

  /// No description provided for @projectClientLabel.
  ///
  /// In en, this message translates to:
  /// **'Client / party (optional)'**
  String get projectClientLabel;

  /// No description provided for @projectClientOverCollected.
  ///
  /// In en, this message translates to:
  /// **'Collected {extra} above target'**
  String projectClientOverCollected(Object extra);

  /// No description provided for @projectClientPaidFull.
  ///
  /// In en, this message translates to:
  /// **'Fully collected'**
  String get projectClientPaidFull;

  /// No description provided for @projectClientProgress.
  ///
  /// In en, this message translates to:
  /// **'Client collection'**
  String get projectClientProgress;

  /// No description provided for @projectClientRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining from client: {amount}'**
  String projectClientRemaining(Object amount);

  /// No description provided for @projectCloseAction.
  ///
  /// In en, this message translates to:
  /// **'Close project'**
  String get projectCloseAction;

  /// No description provided for @projectCloseConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm closing'**
  String get projectCloseConfirm;

  /// No description provided for @projectCloseModeArchiveOnly.
  ///
  /// In en, this message translates to:
  /// **'Close without transferring (archive only)'**
  String get projectCloseModeArchiveOnly;

  /// No description provided for @projectCloseModeMonthly.
  ///
  /// In en, this message translates to:
  /// **'Move all to monthly cycle'**
  String get projectCloseModeMonthly;

  /// No description provided for @projectCloseModeSavings.
  ///
  /// In en, this message translates to:
  /// **'Move all to accumulated savings'**
  String get projectCloseModeSavings;

  /// No description provided for @projectCloseModeSplit.
  ///
  /// In en, this message translates to:
  /// **'Split between monthly & savings'**
  String get projectCloseModeSplit;

  /// No description provided for @projectCloseSettlementNone.
  ///
  /// In en, this message translates to:
  /// **'No remaining balance to settle. The project will be moved to the closed archive.'**
  String get projectCloseSettlementNone;

  /// No description provided for @projectCloseSettlementTitle.
  ///
  /// In en, this message translates to:
  /// **'Remaining box balance settlement'**
  String get projectCloseSettlementTitle;

  /// No description provided for @projectCloseSplitMismatch.
  ///
  /// In en, this message translates to:
  /// **'Monthly + savings cannot exceed the remaining project balance.'**
  String get projectCloseSplitMismatch;

  /// No description provided for @projectCloseSplitMonthly.
  ///
  /// In en, this message translates to:
  /// **'Amount for monthly cycle'**
  String get projectCloseSplitMonthly;

  /// No description provided for @projectCloseSplitSavings.
  ///
  /// In en, this message translates to:
  /// **'Amount for accumulated savings'**
  String get projectCloseSplitSavings;

  /// No description provided for @projectCloseTitle.
  ///
  /// In en, this message translates to:
  /// **'Close project'**
  String get projectCloseTitle;

  /// No description provided for @projectCloseUnpaidTeamWarning.
  ///
  /// In en, this message translates to:
  /// **'Heads up: some team members still have unpaid agreed amounts:'**
  String get projectCloseUnpaidTeamWarning;

  /// No description provided for @projectClosedDone.
  ///
  /// In en, this message translates to:
  /// **'Project closed and archived'**
  String get projectClosedDone;

  /// No description provided for @projectClosedOn.
  ///
  /// In en, this message translates to:
  /// **'Closed {date}'**
  String projectClosedOn(Object date);

  /// No description provided for @projectClosedReadOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'This project is closed and kept as a read-only archive.'**
  String get projectClosedReadOnlyNote;

  /// No description provided for @projectCollectedOf.
  ///
  /// In en, this message translates to:
  /// **'Collected {collected} of {target}'**
  String projectCollectedOf(Object collected, Object target);

  /// No description provided for @projectDaysRunning.
  ///
  /// In en, this message translates to:
  /// **'Running for {count} days'**
  String projectDaysRunning(Object count);

  /// No description provided for @projectDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This project, its team members, and its entries will be deleted permanently. Transfers already sent to your monthly period will remain in your monthly history.'**
  String get projectDeleteBody;

  /// No description provided for @projectDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete project?'**
  String get projectDeleteTitle;

  /// No description provided for @projectDeleted.
  ///
  /// In en, this message translates to:
  /// **'Project deleted'**
  String get projectDeleted;

  /// No description provided for @projectEndDate.
  ///
  /// In en, this message translates to:
  /// **'Closing date'**
  String get projectEndDate;

  /// No description provided for @projectEntryAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get projectEntryAmount;

  /// No description provided for @projectEntryDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This entry will be permanently deleted.'**
  String get projectEntryDeleteBody;

  /// No description provided for @projectEntryDeleteLinkedBody.
  ///
  /// In en, this message translates to:
  /// **'This entry and its linked income transaction in your monthly period will both be permanently deleted.'**
  String get projectEntryDeleteLinkedBody;

  /// No description provided for @projectEntryDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete entry?'**
  String get projectEntryDeleteTitle;

  /// No description provided for @projectEntryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Entry deleted'**
  String get projectEntryDeleted;

  /// No description provided for @projectEntryExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get projectEntryExpense;

  /// No description provided for @projectEntryMember.
  ///
  /// In en, this message translates to:
  /// **'Team member'**
  String get projectEntryMember;

  /// No description provided for @projectEntryMemberPayout.
  ///
  /// In en, this message translates to:
  /// **'Team payout'**
  String get projectEntryMemberPayout;

  /// No description provided for @projectEntryPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get projectEntryPayment;

  /// No description provided for @projectEntrySaved.
  ///
  /// In en, this message translates to:
  /// **'Entry saved'**
  String get projectEntrySaved;

  /// No description provided for @projectEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Title / description'**
  String get projectEntryTitle;

  /// No description provided for @projectEntryTitleHintExpense.
  ///
  /// In en, this message translates to:
  /// **'e.g. Server, Domain, Materials, Tool...'**
  String get projectEntryTitleHintExpense;

  /// No description provided for @projectEntryTitleHintPayment.
  ///
  /// In en, this message translates to:
  /// **'e.g. Deposit, Milestone 1, Final delivery...'**
  String get projectEntryTitleHintPayment;

  /// No description provided for @projectEntryTitleHintPayout.
  ///
  /// In en, this message translates to:
  /// **'e.g. First payout, Final share...'**
  String get projectEntryTitleHintPayout;

  /// No description provided for @projectEntryTransferMonthly.
  ///
  /// In en, this message translates to:
  /// **'To monthly cycle'**
  String get projectEntryTransferMonthly;

  /// No description provided for @projectEntryTransferSavings.
  ///
  /// In en, this message translates to:
  /// **'To savings'**
  String get projectEntryTransferSavings;

  /// No description provided for @projectEntryUseRemaining.
  ///
  /// In en, this message translates to:
  /// **'Use remaining ({amount})'**
  String projectEntryUseRemaining(Object amount);

  /// No description provided for @projectExpenses.
  ///
  /// In en, this message translates to:
  /// **'Project expenses'**
  String get projectExpenses;

  /// No description provided for @projectFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get projectFilterAll;

  /// No description provided for @projectFilterExpense.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get projectFilterExpense;

  /// No description provided for @projectFilterIncome.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get projectFilterIncome;

  /// No description provided for @projectFilterTeam.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get projectFilterTeam;

  /// No description provided for @projectFilterTransfers.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get projectFilterTransfers;

  /// No description provided for @projectIncome.
  ///
  /// In en, this message translates to:
  /// **'Payments received'**
  String get projectIncome;

  /// No description provided for @projectLedgerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No movements in this project yet.'**
  String get projectLedgerEmpty;

  /// No description provided for @projectLedgerSection.
  ///
  /// In en, this message translates to:
  /// **'Project history'**
  String get projectLedgerSection;

  /// No description provided for @projectMemberAgreed.
  ///
  /// In en, this message translates to:
  /// **'Agreed amount (optional)'**
  String get projectMemberAgreed;

  /// No description provided for @projectMemberAgreedHelper.
  ///
  /// In en, this message translates to:
  /// **'Optional — enter the agreed fixed payout to see what is paid and what remains.'**
  String get projectMemberAgreedHelper;

  /// No description provided for @projectMemberDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This member will be removed from the team list. Past payout entries will stay in the project history.'**
  String get projectMemberDeleteBody;

  /// No description provided for @projectMemberDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove team member?'**
  String get projectMemberDeleteTitle;

  /// No description provided for @projectMemberDeleted.
  ///
  /// In en, this message translates to:
  /// **'Team member removed'**
  String get projectMemberDeleted;

  /// No description provided for @projectMemberFullyPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid in full'**
  String get projectMemberFullyPaid;

  /// No description provided for @projectMemberName.
  ///
  /// In en, this message translates to:
  /// **'Member name'**
  String get projectMemberName;

  /// No description provided for @projectMemberNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Ahmed, Mohamed...'**
  String get projectMemberNameHint;

  /// No description provided for @projectMemberOverpaid.
  ///
  /// In en, this message translates to:
  /// **'Overpaid by {amount}'**
  String projectMemberOverpaid(Object amount);

  /// No description provided for @projectMemberPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get projectMemberPaid;

  /// No description provided for @projectMemberPayoutAction.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get projectMemberPayoutAction;

  /// No description provided for @projectMemberRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get projectMemberRemaining;

  /// No description provided for @projectMemberRole.
  ///
  /// In en, this message translates to:
  /// **'Role (optional)'**
  String get projectMemberRole;

  /// No description provided for @projectMemberRoleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Designer, Developer, Assistant...'**
  String get projectMemberRoleHint;

  /// No description provided for @projectMemberSaved.
  ///
  /// In en, this message translates to:
  /// **'Team member saved'**
  String get projectMemberSaved;

  /// No description provided for @projectNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Mobile app, Website redesign, Store setup...'**
  String get projectNameHint;

  /// No description provided for @projectNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Project name'**
  String get projectNameLabel;

  /// No description provided for @projectNetProfit.
  ///
  /// In en, this message translates to:
  /// **'Net profit'**
  String get projectNetProfit;

  /// No description provided for @projectNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get projectNotesLabel;

  /// No description provided for @projectSaved.
  ///
  /// In en, this message translates to:
  /// **'Project saved'**
  String get projectSaved;

  /// No description provided for @projectStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get projectStartDate;

  /// No description provided for @projectStartedOn.
  ///
  /// In en, this message translates to:
  /// **'Started {date}'**
  String projectStartedOn(Object date);

  /// No description provided for @projectStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get projectStatusActive;

  /// No description provided for @projectStatusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get projectStatusClosed;

  /// No description provided for @projectTargetBelowCollectedWarning.
  ///
  /// In en, this message translates to:
  /// **'Heads up: this is {extra} less than the {collected} already collected.'**
  String projectTargetBelowCollectedWarning(Object collected, Object extra);

  /// No description provided for @projectTargetClearAction.
  ///
  /// In en, this message translates to:
  /// **'Remove value'**
  String get projectTargetClearAction;

  /// No description provided for @projectTargetCleared.
  ///
  /// In en, this message translates to:
  /// **'Agreed project value removed'**
  String get projectTargetCleared;

  /// No description provided for @projectTargetCollectedSoFar.
  ///
  /// In en, this message translates to:
  /// **'Collected so far'**
  String get projectTargetCollectedSoFar;

  /// No description provided for @projectTargetCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current total'**
  String get projectTargetCurrent;

  /// No description provided for @projectTargetDecreaseAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Discount / reduction'**
  String get projectTargetDecreaseAmountLabel;

  /// No description provided for @projectTargetDecreaseExceedsCurrent.
  ///
  /// In en, this message translates to:
  /// **'Reduction must be less than the current total.'**
  String get projectTargetDecreaseExceedsCurrent;

  /// No description provided for @projectTargetEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit agreed project value'**
  String get projectTargetEditTitle;

  /// No description provided for @projectTargetHelper.
  ///
  /// In en, this message translates to:
  /// **'Optional — enter the total agreed price to track collected payments and remaining balance owed by the client.'**
  String get projectTargetHelper;

  /// No description provided for @projectTargetHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty if not fixed'**
  String get projectTargetHint;

  /// No description provided for @projectTargetIncreaseAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Increase amount'**
  String get projectTargetIncreaseAmountLabel;

  /// No description provided for @projectTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Agreed project value (optional)'**
  String get projectTargetLabel;

  /// No description provided for @projectTargetModeDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get projectTargetModeDecrease;

  /// No description provided for @projectTargetModeDirect.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get projectTargetModeDirect;

  /// No description provided for @projectTargetModeIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get projectTargetModeIncrease;

  /// No description provided for @projectTargetNewAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Agreed project value'**
  String get projectTargetNewAmountLabel;

  /// No description provided for @projectTargetPreviewNewRemaining.
  ///
  /// In en, this message translates to:
  /// **'New remaining from client'**
  String get projectTargetPreviewNewRemaining;

  /// No description provided for @projectTargetPreviewNewTotal.
  ///
  /// In en, this message translates to:
  /// **'New agreed total'**
  String get projectTargetPreviewNewTotal;

  /// No description provided for @projectTargetSetAction.
  ///
  /// In en, this message translates to:
  /// **'Set value'**
  String get projectTargetSetAction;

  /// No description provided for @projectTargetSetPrompt.
  ///
  /// In en, this message translates to:
  /// **'Track client collection progress and remaining balance'**
  String get projectTargetSetPrompt;

  /// No description provided for @projectTargetSetTitle.
  ///
  /// In en, this message translates to:
  /// **'Set agreed project value'**
  String get projectTargetSetTitle;

  /// No description provided for @projectTargetUpdated.
  ///
  /// In en, this message translates to:
  /// **'Agreed project value updated'**
  String get projectTargetUpdated;

  /// No description provided for @projectTeamAdd.
  ///
  /// In en, this message translates to:
  /// **'Add member'**
  String get projectTeamAdd;

  /// No description provided for @projectTeamEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit member'**
  String get projectTeamEdit;

  /// No description provided for @projectTeamEmpty.
  ///
  /// In en, this message translates to:
  /// **'Working with partners? Add team members to track their agreed shares and payouts.'**
  String get projectTeamEmpty;

  /// No description provided for @projectTeamPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid to team'**
  String get projectTeamPaid;

  /// No description provided for @projectTeamSection.
  ///
  /// In en, this message translates to:
  /// **'Team & partners'**
  String get projectTeamSection;

  /// No description provided for @projectTransferAll.
  ///
  /// In en, this message translates to:
  /// **'Transfer all'**
  String get projectTransferAll;

  /// No description provided for @projectTransferAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available in box: {amount}'**
  String projectTransferAvailable(Object amount);

  /// No description provided for @projectTransferCategoryName.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projectTransferCategoryName;

  /// No description provided for @projectTransferDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer from {name}'**
  String projectTransferDefaultTitle(Object name);

  /// No description provided for @projectTransferDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get projectTransferDestination;

  /// No description provided for @projectTransferDone.
  ///
  /// In en, this message translates to:
  /// **'Transfer completed'**
  String get projectTransferDone;

  /// No description provided for @projectTransferFunds.
  ///
  /// In en, this message translates to:
  /// **'Transfer to self'**
  String get projectTransferFunds;

  /// No description provided for @projectTransferNoFunds.
  ///
  /// In en, this message translates to:
  /// **'No positive balance available in this project to transfer.'**
  String get projectTransferNoFunds;

  /// No description provided for @projectTransferTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer from project'**
  String get projectTransferTitle;

  /// No description provided for @projectTransferToMonthly.
  ///
  /// In en, this message translates to:
  /// **'Current monthly cycle'**
  String get projectTransferToMonthly;

  /// No description provided for @projectTransferToMonthlyHint.
  ///
  /// In en, this message translates to:
  /// **'Added as income to your active monthly balance.'**
  String get projectTransferToMonthlyHint;

  /// No description provided for @projectTransferToSavings.
  ///
  /// In en, this message translates to:
  /// **'Accumulated savings'**
  String get projectTransferToSavings;

  /// No description provided for @projectTransferToSavingsHint.
  ///
  /// In en, this message translates to:
  /// **'Added directly to accumulated savings without affecting monthly spending.'**
  String get projectTransferToSavingsHint;

  /// No description provided for @projectTransferredOut.
  ///
  /// In en, this message translates to:
  /// **'Transferred to you'**
  String get projectTransferredOut;

  /// No description provided for @projectsActiveBalanceTotal.
  ///
  /// In en, this message translates to:
  /// **'Total balance in active projects'**
  String get projectsActiveBalanceTotal;

  /// No description provided for @projectsActiveCount.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String projectsActiveCount(Object count);

  /// No description provided for @projectsActiveTab.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get projectsActiveTab;

  /// No description provided for @projectsAddTitle.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get projectsAddTitle;

  /// No description provided for @projectsClientRemainingTotal.
  ///
  /// In en, this message translates to:
  /// **'Owed by clients'**
  String get projectsClientRemainingTotal;

  /// No description provided for @projectsClosedTab.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get projectsClosedTab;

  /// No description provided for @projectsEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit project'**
  String get projectsEditTitle;

  /// No description provided for @projectsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create an open-ended project to track client payments, work expenses, team payouts, and transfers to your personal balance.'**
  String get projectsEmptyBody;

  /// No description provided for @projectsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get projectsEmptyTitle;

  /// No description provided for @projectsIsolatedNote.
  ///
  /// In en, this message translates to:
  /// **'Isolated from your Home balance until transferred'**
  String get projectsIsolatedNote;

  /// No description provided for @projectsNoActiveBody.
  ///
  /// In en, this message translates to:
  /// **'Start a new project to track its payments, expenses, and team shares separately from your monthly cycle.'**
  String get projectsNoActiveBody;

  /// No description provided for @projectsNoActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'No active projects'**
  String get projectsNoActiveTitle;

  /// No description provided for @projectsNoClosedBody.
  ///
  /// In en, this message translates to:
  /// **'Finished projects will appear here as read-only archive records.'**
  String get projectsNoClosedBody;

  /// No description provided for @projectsNoClosedTitle.
  ///
  /// In en, this message translates to:
  /// **'No closed projects yet'**
  String get projectsNoClosedTitle;

  /// No description provided for @projectsSwitchProject.
  ///
  /// In en, this message translates to:
  /// **'Switch project'**
  String get projectsSwitchProject;

  /// No description provided for @projectsSwitcherTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a project'**
  String get projectsSwitcherTitle;

  /// No description provided for @projectsTeamRemainingTotal.
  ///
  /// In en, this message translates to:
  /// **'Owed to team'**
  String get projectsTeamRemainingTotal;

  /// No description provided for @projectsTitle.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projectsTitle;

  /// No description provided for @quickEntryDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Short description (optional)'**
  String get quickEntryDescriptionHint;

  /// No description provided for @recurringActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get recurringActive;

  /// No description provided for @recurringActiveCount.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String recurringActiveCount(Object count);

  /// No description provided for @recurringAddTitle.
  ///
  /// In en, this message translates to:
  /// **'New recurring transaction'**
  String get recurringAddTitle;

  /// No description provided for @recurringAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get recurringAmount;

  /// No description provided for @recurringCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get recurringCategory;

  /// No description provided for @recurringDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This recurring transaction will be deleted. Transactions already created will stay.'**
  String get recurringDeleteBody;

  /// No description provided for @recurringDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete recurring transaction?'**
  String get recurringDeleteTitle;

  /// No description provided for @recurringDeleted.
  ///
  /// In en, this message translates to:
  /// **'Recurring transaction deleted'**
  String get recurringDeleted;

  /// No description provided for @recurringDueToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get recurringDueToday;

  /// No description provided for @recurringDueTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get recurringDueTomorrow;

  /// No description provided for @recurringEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit recurring transaction'**
  String get recurringEditTitle;

  /// No description provided for @recurringEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Set up rent, subscriptions or a salary to be recorded automatically when they are due.'**
  String get recurringEmptyBody;

  /// No description provided for @recurringEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No recurring transactions yet'**
  String get recurringEmptyTitle;

  /// No description provided for @recurringEndDate.
  ///
  /// In en, this message translates to:
  /// **'End date (optional)'**
  String get recurringEndDate;

  /// No description provided for @recurringEndDateNone.
  ///
  /// In en, this message translates to:
  /// **'No end date'**
  String get recurringEndDateNone;

  /// No description provided for @recurringFrequency.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get recurringFrequency;

  /// No description provided for @recurringFrequencyDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get recurringFrequencyDaily;

  /// No description provided for @recurringFrequencyMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get recurringFrequencyMonthly;

  /// No description provided for @recurringFrequencyWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get recurringFrequencyWeekly;

  /// No description provided for @recurringFrequencyYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get recurringFrequencyYearly;

  /// No description provided for @recurringGenerated.
  ///
  /// In en, this message translates to:
  /// **'{count} transactions created'**
  String recurringGenerated(Object count);

  /// No description provided for @recurringMonthlyEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimated monthly'**
  String get recurringMonthlyEstimate;

  /// No description provided for @recurringNeverGenerated.
  ///
  /// In en, this message translates to:
  /// **'Not created yet'**
  String get recurringNeverGenerated;

  /// No description provided for @recurringNextDue.
  ///
  /// In en, this message translates to:
  /// **'Next due'**
  String get recurringNextDue;

  /// No description provided for @recurringNoDue.
  ///
  /// In en, this message translates to:
  /// **'No upcoming date'**
  String get recurringNoDue;

  /// No description provided for @recurringPausedBadge.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get recurringPausedBadge;

  /// No description provided for @recurringPaymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get recurringPaymentMethod;

  /// No description provided for @recurringQuickTemplatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick start'**
  String get recurringQuickTemplatesTitle;

  /// No description provided for @recurringSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save recurring'**
  String get recurringSaveButton;

  /// No description provided for @recurringSaved.
  ///
  /// In en, this message translates to:
  /// **'Recurring transaction saved'**
  String get recurringSaved;

  /// No description provided for @recurringScheduleDetails.
  ///
  /// In en, this message translates to:
  /// **'Schedule & payment'**
  String get recurringScheduleDetails;

  /// No description provided for @recurringStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get recurringStartDate;

  /// No description provided for @recurringStartNextMonth.
  ///
  /// In en, this message translates to:
  /// **'1st of next month'**
  String get recurringStartNextMonth;

  /// No description provided for @recurringStartToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get recurringStartToday;

  /// No description provided for @recurringStartsToday.
  ///
  /// In en, this message translates to:
  /// **'Starts today'**
  String get recurringStartsToday;

  /// No description provided for @recurringTemplateGym.
  ///
  /// In en, this message translates to:
  /// **'Gym'**
  String get recurringTemplateGym;

  /// No description provided for @recurringTemplateInternet.
  ///
  /// In en, this message translates to:
  /// **'Internet'**
  String get recurringTemplateInternet;

  /// No description provided for @recurringTemplateRent.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get recurringTemplateRent;

  /// No description provided for @recurringTemplateSalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get recurringTemplateSalary;

  /// No description provided for @recurringTemplateSubscription.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get recurringTemplateSubscription;

  /// No description provided for @recurringTitle.
  ///
  /// In en, this message translates to:
  /// **'Recurring transactions'**
  String get recurringTitle;

  /// No description provided for @recurringTitleField.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get recurringTitleField;

  /// No description provided for @recurringType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get recurringType;

  /// No description provided for @resetClosingEndDate.
  ///
  /// In en, this message translates to:
  /// **'Current period closing date'**
  String get resetClosingEndDate;

  /// No description provided for @resetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm reset'**
  String get resetConfirm;

  /// No description provided for @resetDone.
  ///
  /// In en, this message translates to:
  /// **'The period was closed and a new one started'**
  String get resetDone;

  /// No description provided for @resetFinalConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The current period will close on {closingDate} and the next period will start on {nextStartDate}. All historical transactions and accumulated savings will be preserved.'**
  String resetFinalConfirmBody(Object closingDate, Object nextStartDate);

  /// No description provided for @resetFinalConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm period closing?'**
  String get resetFinalConfirmTitle;

  /// No description provided for @resetImpactAccumulatedSavings.
  ///
  /// In en, this message translates to:
  /// **'Accumulated savings (preserved)'**
  String get resetImpactAccumulatedSavings;

  /// No description provided for @resetImpactAvailableAfter.
  ///
  /// In en, this message translates to:
  /// **'New available balance'**
  String get resetImpactAvailableAfter;

  /// No description provided for @resetImpactNewBudget.
  ///
  /// In en, this message translates to:
  /// **'New period budget'**
  String get resetImpactNewBudget;

  /// No description provided for @resetImpactNewNet.
  ///
  /// In en, this message translates to:
  /// **'New period net'**
  String get resetImpactNewNet;

  /// No description provided for @resetImpactNewOpening.
  ///
  /// In en, this message translates to:
  /// **'New period opening balance'**
  String get resetImpactNewOpening;

  /// No description provided for @resetImpactNextStartDate.
  ///
  /// In en, this message translates to:
  /// **'Next period start date'**
  String get resetImpactNextStartDate;

  /// No description provided for @resetImpactPeriodSavings.
  ///
  /// In en, this message translates to:
  /// **'Current period savings'**
  String get resetImpactPeriodSavings;

  /// No description provided for @resetImpactPreviousClosing.
  ///
  /// In en, this message translates to:
  /// **'Current period closing balance'**
  String get resetImpactPreviousClosing;

  /// No description provided for @resetImpactPreviousEnd.
  ///
  /// In en, this message translates to:
  /// **'Current period closing date'**
  String get resetImpactPreviousEnd;

  /// No description provided for @resetImpactTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset impact'**
  String get resetImpactTitle;

  /// No description provided for @resetImpactTotalFundsAfter.
  ///
  /// In en, this message translates to:
  /// **'Total funds after reset'**
  String get resetImpactTotalFundsAfter;

  /// No description provided for @resetImpactTotalUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Total balance does not change'**
  String get resetImpactTotalUnchanged;

  /// No description provided for @resetNewEndDate.
  ///
  /// In en, this message translates to:
  /// **'New period end date (optional)'**
  String get resetNewEndDate;

  /// No description provided for @resetNewPeriodBudget.
  ///
  /// In en, this message translates to:
  /// **'New period budget / salary'**
  String get resetNewPeriodBudget;

  /// No description provided for @resetNewPeriodOpeningBalance.
  ///
  /// In en, this message translates to:
  /// **'New period opening balance'**
  String get resetNewPeriodOpeningBalance;

  /// No description provided for @resetNewStartDate.
  ///
  /// In en, this message translates to:
  /// **'New period start date'**
  String get resetNewStartDate;

  /// No description provided for @resetOpeningAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Opening adjustment (optional)'**
  String get resetOpeningAdjustment;

  /// No description provided for @resetPeriodBody.
  ///
  /// In en, this message translates to:
  /// **'The current period will be closed and a new one started. No transaction will be deleted and your total balance will not change.'**
  String get resetPeriodBody;

  /// No description provided for @resetPeriodTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset financial period'**
  String get resetPeriodTitle;

  /// No description provided for @resetStepCloseCurrent.
  ///
  /// In en, this message translates to:
  /// **'1. Close current period'**
  String get resetStepCloseCurrent;

  /// No description provided for @resetStepNewPeriod.
  ///
  /// In en, this message translates to:
  /// **'2. Set up new period'**
  String get resetStepNewPeriod;

  /// No description provided for @resetStepReview.
  ///
  /// In en, this message translates to:
  /// **'3. Review & confirm'**
  String get resetStepReview;

  /// No description provided for @resetSuccessArchived.
  ///
  /// In en, this message translates to:
  /// **'\"{periodName}\" has been closed and archived safely.'**
  String resetSuccessArchived(Object periodName);

  /// No description provided for @resetSuccessCta.
  ///
  /// In en, this message translates to:
  /// **'Start in new period'**
  String get resetSuccessCta;

  /// No description provided for @resetSuccessDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get resetSuccessDuration;

  /// No description provided for @resetSuccessTitle.
  ///
  /// In en, this message translates to:
  /// **'New period started'**
  String get resetSuccessTitle;

  /// No description provided for @resetUpdateDefaultOpeningBalance.
  ///
  /// In en, this message translates to:
  /// **'Also update default starting balance'**
  String get resetUpdateDefaultOpeningBalance;

  /// No description provided for @resetUpdateDefaultSalary.
  ///
  /// In en, this message translates to:
  /// **'Also update default monthly salary'**
  String get resetUpdateDefaultSalary;

  /// No description provided for @savingsAddTitle.
  ///
  /// In en, this message translates to:
  /// **'New savings goal'**
  String get savingsAddTitle;

  /// No description provided for @savingsAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get savingsAmount;

  /// No description provided for @savingsCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get savingsCompleted;

  /// No description provided for @savingsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This goal and its history will be deleted.'**
  String get savingsDeleteBody;

  /// No description provided for @savingsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete savings goal?'**
  String get savingsDeleteTitle;

  /// No description provided for @savingsDeposit.
  ///
  /// In en, this message translates to:
  /// **'Add money'**
  String get savingsDeposit;

  /// No description provided for @savingsDepositTitle.
  ///
  /// In en, this message translates to:
  /// **'Add money to goal'**
  String get savingsDepositTitle;

  /// No description provided for @savingsEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit savings goal'**
  String get savingsEditTitle;

  /// No description provided for @savingsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create a goal to set money aside for something you want. Saving is not spending — your total balance does not change.'**
  String get savingsEmptyBody;

  /// No description provided for @savingsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No savings goals yet'**
  String get savingsEmptyTitle;

  /// No description provided for @savingsGoalDeleted.
  ///
  /// In en, this message translates to:
  /// **'Savings goal deleted'**
  String get savingsGoalDeleted;

  /// No description provided for @savingsGoalSaved.
  ///
  /// In en, this message translates to:
  /// **'Savings goal saved'**
  String get savingsGoalSaved;

  /// No description provided for @savingsInfoBody.
  ///
  /// In en, this message translates to:
  /// **'Money you move to a goal is set aside from your balance. It is not counted as an expense, and your total balance does not change.'**
  String get savingsInfoBody;

  /// No description provided for @savingsMovementDeposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get savingsMovementDeposit;

  /// No description provided for @savingsMovementWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal'**
  String get savingsMovementWithdraw;

  /// No description provided for @savingsMovementsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No deposits or withdrawals yet.'**
  String get savingsMovementsEmpty;

  /// No description provided for @savingsMovementsTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get savingsMovementsTitle;

  /// No description provided for @savingsName.
  ///
  /// In en, this message translates to:
  /// **'Goal name'**
  String get savingsName;

  /// No description provided for @savingsNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get savingsNote;

  /// No description provided for @savingsRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get savingsRemaining;

  /// No description provided for @savingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savingsSaved;

  /// No description provided for @savingsTarget.
  ///
  /// In en, this message translates to:
  /// **'Target amount'**
  String get savingsTarget;

  /// No description provided for @savingsTargetDate.
  ///
  /// In en, this message translates to:
  /// **'Target date (optional)'**
  String get savingsTargetDate;

  /// No description provided for @savingsTargetDateNone.
  ///
  /// In en, this message translates to:
  /// **'No target date'**
  String get savingsTargetDateNone;

  /// No description provided for @savingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings goals'**
  String get savingsTitle;

  /// No description provided for @savingsTotalSaved.
  ///
  /// In en, this message translates to:
  /// **'Total saved'**
  String get savingsTotalSaved;

  /// No description provided for @savingsWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get savingsWithdraw;

  /// No description provided for @savingsWithdrawTitle.
  ///
  /// In en, this message translates to:
  /// **'Withdraw from goal'**
  String get savingsWithdrawTitle;

  /// No description provided for @settingsBiometricEnabled.
  ///
  /// In en, this message translates to:
  /// **'App lock enabled'**
  String get settingsBiometricEnabled;

  /// No description provided for @settingsBiometricLock.
  ///
  /// In en, this message translates to:
  /// **'Lock the app with biometrics'**
  String get settingsBiometricLock;

  /// No description provided for @settingsBiometricLockBody.
  ///
  /// In en, this message translates to:
  /// **'Ask for authentication every time the app opens.'**
  String get settingsBiometricLockBody;

  /// No description provided for @settingsBiometricUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No biometrics or device lock is available on this device.'**
  String get settingsBiometricUnavailable;

  /// No description provided for @settingsCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get settingsCategories;

  /// No description provided for @settingsCategoriesSummary.
  ///
  /// In en, this message translates to:
  /// **'{expenseCount} expense · {incomeCount} income'**
  String settingsCategoriesSummary(Object expenseCount, Object incomeCount);

  /// No description provided for @settingsCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get settingsCurrency;

  /// No description provided for @settingsDataManagement.
  ///
  /// In en, this message translates to:
  /// **'Data management'**
  String get settingsDataManagement;

  /// No description provided for @settingsDefaultMonthlySalary.
  ///
  /// In en, this message translates to:
  /// **'Default monthly salary / budget'**
  String get settingsDefaultMonthlySalary;

  /// No description provided for @settingsDefaultMonthlySalaryBody.
  ///
  /// In en, this message translates to:
  /// **'Suggested budget for new and automatically created periods. Changing it never modifies active or archived periods.'**
  String get settingsDefaultMonthlySalaryBody;

  /// No description provided for @settingsDefaultMonthlySalaryEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Default monthly salary'**
  String get settingsDefaultMonthlySalaryEditTitle;

  /// No description provided for @settingsDefaultMonthlySalarySaved.
  ///
  /// In en, this message translates to:
  /// **'Default monthly salary saved'**
  String get settingsDefaultMonthlySalarySaved;

  /// No description provided for @settingsDefaultOpeningBalance.
  ///
  /// In en, this message translates to:
  /// **'Default starting balance'**
  String get settingsDefaultOpeningBalance;

  /// No description provided for @settingsDefaultOpeningBalanceBody.
  ///
  /// In en, this message translates to:
  /// **'Starting opening balance for new and automatically created periods. Changing it never modifies archived periods.'**
  String get settingsDefaultOpeningBalanceBody;

  /// No description provided for @settingsDefaultOpeningBalanceSaved.
  ///
  /// In en, this message translates to:
  /// **'Default starting balance saved'**
  String get settingsDefaultOpeningBalanceSaved;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsManagement.
  ///
  /// In en, this message translates to:
  /// **'Management'**
  String get settingsManagement;

  /// No description provided for @settingsMonthlyBudgetSection.
  ///
  /// In en, this message translates to:
  /// **'Monthly salary & budget'**
  String get settingsMonthlyBudgetSection;

  /// No description provided for @settingsPaymentMethods.
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get settingsPaymentMethods;

  /// No description provided for @settingsRecurring.
  ///
  /// In en, this message translates to:
  /// **'Recurring transactions'**
  String get settingsRecurring;

  /// No description provided for @settingsSavingsGoals.
  ///
  /// In en, this message translates to:
  /// **'Savings goals'**
  String get settingsSavingsGoals;

  /// No description provided for @settingsSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSecurity;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @startFirstPeriodBody.
  ///
  /// In en, this message translates to:
  /// **'Pick the start date of your first financial period and its opening balance. You can start a new period on any date later.'**
  String get startFirstPeriodBody;

  /// No description provided for @startFirstPeriodTitle.
  ///
  /// In en, this message translates to:
  /// **'Start your first financial period'**
  String get startFirstPeriodTitle;

  /// No description provided for @statisticsAverageDaily.
  ///
  /// In en, this message translates to:
  /// **'Average daily spending'**
  String get statisticsAverageDaily;

  /// No description provided for @statisticsCompareTitle.
  ///
  /// In en, this message translates to:
  /// **'Compared to the previous period'**
  String get statisticsCompareTitle;

  /// No description provided for @statisticsDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get statisticsDaily;

  /// No description provided for @statisticsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Charts and reports will appear here once you add transactions.'**
  String get statisticsEmptyBody;

  /// No description provided for @statisticsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No data to analyze yet'**
  String get statisticsEmptyTitle;

  /// No description provided for @statisticsIncomeVsExpense.
  ///
  /// In en, this message translates to:
  /// **'Income vs expenses'**
  String get statisticsIncomeVsExpense;

  /// No description provided for @statisticsMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get statisticsMonthly;

  /// No description provided for @statisticsNoPrevious.
  ///
  /// In en, this message translates to:
  /// **'No previous period to compare with.'**
  String get statisticsNoPrevious;

  /// No description provided for @statisticsNoSavings.
  ///
  /// In en, this message translates to:
  /// **'No savings goals yet.'**
  String get statisticsNoSavings;

  /// No description provided for @statisticsNoTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions in this period.'**
  String get statisticsNoTransactions;

  /// No description provided for @statisticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statisticsTitle;

  /// No description provided for @statisticsTopCategories.
  ///
  /// In en, this message translates to:
  /// **'Top spending categories'**
  String get statisticsTopCategories;

  /// No description provided for @statisticsTotalSavings.
  ///
  /// In en, this message translates to:
  /// **'Total savings'**
  String get statisticsTotalSavings;

  /// No description provided for @statisticsWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get statisticsWeekly;

  /// No description provided for @statisticsYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get statisticsYearly;

  /// No description provided for @suggestedCatBills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get suggestedCatBills;

  /// No description provided for @suggestedCatBonuses.
  ///
  /// In en, this message translates to:
  /// **'Bonuses'**
  String get suggestedCatBonuses;

  /// No description provided for @suggestedCatCoffee.
  ///
  /// In en, this message translates to:
  /// **'Coffee & Drinks'**
  String get suggestedCatCoffee;

  /// No description provided for @suggestedCatEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get suggestedCatEducation;

  /// No description provided for @suggestedCatEmergencyFund.
  ///
  /// In en, this message translates to:
  /// **'Emergency fund'**
  String get suggestedCatEmergencyFund;

  /// No description provided for @suggestedCatEntertainment.
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get suggestedCatEntertainment;

  /// No description provided for @suggestedCatExtraIncome.
  ///
  /// In en, this message translates to:
  /// **'Extra Income'**
  String get suggestedCatExtraIncome;

  /// No description provided for @suggestedCatFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get suggestedCatFood;

  /// No description provided for @suggestedCatFreelance.
  ///
  /// In en, this message translates to:
  /// **'Freelance'**
  String get suggestedCatFreelance;

  /// No description provided for @suggestedCatGifts.
  ///
  /// In en, this message translates to:
  /// **'Gifts'**
  String get suggestedCatGifts;

  /// No description provided for @suggestedCatGroceries.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get suggestedCatGroceries;

  /// No description provided for @suggestedCatHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get suggestedCatHealth;

  /// No description provided for @suggestedCatHousing.
  ///
  /// In en, this message translates to:
  /// **'Housing'**
  String get suggestedCatHousing;

  /// No description provided for @suggestedCatInvestment.
  ///
  /// In en, this message translates to:
  /// **'Investment'**
  String get suggestedCatInvestment;

  /// No description provided for @suggestedCatInvestments.
  ///
  /// In en, this message translates to:
  /// **'Investments'**
  String get suggestedCatInvestments;

  /// No description provided for @suggestedCatMonthlySavings.
  ///
  /// In en, this message translates to:
  /// **'Monthly savings'**
  String get suggestedCatMonthlySavings;

  /// No description provided for @suggestedCatOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get suggestedCatOther;

  /// No description provided for @suggestedCatSalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get suggestedCatSalary;

  /// No description provided for @suggestedCatShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get suggestedCatShopping;

  /// No description provided for @suggestedCatSubscriptions.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get suggestedCatSubscriptions;

  /// No description provided for @suggestedCatTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get suggestedCatTransport;

  /// No description provided for @suggestedCatTravelSavings.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get suggestedCatTravelSavings;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @totalFunds.
  ///
  /// In en, this message translates to:
  /// **'Total funds'**
  String get totalFunds;

  /// No description provided for @transactionAddCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get transactionAddCategory;

  /// No description provided for @transactionAddSuggestedCategories.
  ///
  /// In en, this message translates to:
  /// **'Add suggested categories'**
  String get transactionAddSuggestedCategories;

  /// No description provided for @transactionAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add transaction'**
  String get transactionAddTitle;

  /// No description provided for @transactionAdditionalDetails.
  ///
  /// In en, this message translates to:
  /// **'Additional details'**
  String get transactionAdditionalDetails;

  /// No description provided for @transactionAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get transactionAllCategories;

  /// No description provided for @transactionAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get transactionAmount;

  /// No description provided for @transactionCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get transactionCategory;

  /// No description provided for @transactionCategoryLongPressHint.
  ///
  /// In en, this message translates to:
  /// **'Long-press a category to delete'**
  String get transactionCategoryLongPressHint;

  /// No description provided for @transactionDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get transactionDate;

  /// No description provided for @transactionDeleteCategoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete category \"{name}\"?'**
  String transactionDeleteCategoryConfirm(Object name);

  /// No description provided for @transactionDescription.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get transactionDescription;

  /// No description provided for @transactionDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Transaction details'**
  String get transactionDetailsTitle;

  /// No description provided for @transactionEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit transaction'**
  String get transactionEditTitle;

  /// No description provided for @transactionFewerCategories.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get transactionFewerCategories;

  /// No description provided for @transactionNoCategoriesForType.
  ///
  /// In en, this message translates to:
  /// **'No categories yet. Create one or pick from suggestions.'**
  String get transactionNoCategoriesForType;

  /// No description provided for @transactionNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get transactionNotes;

  /// No description provided for @transactionOtherItemHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Repair, gift, custom item...'**
  String get transactionOtherItemHint;

  /// No description provided for @transactionOtherItemLabel.
  ///
  /// In en, this message translates to:
  /// **'Enter item name'**
  String get transactionOtherItemLabel;

  /// No description provided for @transactionPaymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get transactionPaymentMethod;

  /// No description provided for @transactionPaymentMethodNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get transactionPaymentMethodNone;

  /// No description provided for @transactionSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save transaction'**
  String get transactionSaveButton;

  /// No description provided for @transactionSavingsHint.
  ///
  /// In en, this message translates to:
  /// **'Transferred from your available period budget to accumulated savings (not counted as an expense).'**
  String get transactionSavingsHint;

  /// No description provided for @transactionSuggestedAddCount.
  ///
  /// In en, this message translates to:
  /// **'Add selected ({count})'**
  String transactionSuggestedAddCount(Object count);

  /// No description provided for @transactionSuggestedAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {count} categories'**
  String transactionSuggestedAdded(Object count);

  /// No description provided for @transactionSuggestedAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'Already added'**
  String get transactionSuggestedAlreadyExists;

  /// No description provided for @transactionSuggestedBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the categories you want to add:'**
  String get transactionSuggestedBody;

  /// No description provided for @transactionSuggestedTitle.
  ///
  /// In en, this message translates to:
  /// **'Suggested categories'**
  String get transactionSuggestedTitle;

  /// No description provided for @transactionTime.
  ///
  /// In en, this message translates to:
  /// **'Time (optional)'**
  String get transactionTime;

  /// No description provided for @transactionTimeNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get transactionTimeNone;

  /// No description provided for @transactionTitleField.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get transactionTitleField;

  /// No description provided for @transactionTitleOptionalHint.
  ///
  /// In en, this message translates to:
  /// **'Optional — defaults to category name'**
  String get transactionTitleOptionalHint;

  /// No description provided for @transactionType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get transactionType;

  /// No description provided for @transactionUnknownCategory.
  ///
  /// In en, this message translates to:
  /// **'Unknown category'**
  String get transactionUnknownCategory;

  /// No description provided for @transactionsClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get transactionsClearFilters;

  /// No description provided for @transactionsClosedPeriodWarning.
  ///
  /// In en, this message translates to:
  /// **'This date is inside a closed period. The transaction is kept in that period and the period stays closed.'**
  String get transactionsClosedPeriodWarning;

  /// No description provided for @transactionsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This transaction will be permanently deleted.'**
  String get transactionsDeleteBody;

  /// No description provided for @transactionsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete transaction?'**
  String get transactionsDeleteTitle;

  /// No description provided for @transactionsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted'**
  String get transactionsDeleted;

  /// No description provided for @transactionsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Transactions you add will appear here, grouped by date.'**
  String get transactionsEmptyBody;

  /// No description provided for @transactionsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get transactionsEmptyTitle;

  /// No description provided for @transactionsFilterAllPeriods.
  ///
  /// In en, this message translates to:
  /// **'All periods'**
  String get transactionsFilterAllPeriods;

  /// No description provided for @transactionsFilterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get transactionsFilterCategory;

  /// No description provided for @transactionsFilterDateFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get transactionsFilterDateFrom;

  /// No description provided for @transactionsFilterDateTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get transactionsFilterDateTo;

  /// No description provided for @transactionsFilterExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get transactionsFilterExpense;

  /// No description provided for @transactionsFilterIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get transactionsFilterIncome;

  /// No description provided for @transactionsFilterPaymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get transactionsFilterPaymentMethod;

  /// No description provided for @transactionsFilterPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get transactionsFilterPeriod;

  /// No description provided for @transactionsFilterSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get transactionsFilterSavings;

  /// No description provided for @transactionsFilterType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get transactionsFilterType;

  /// No description provided for @transactionsNoPeriod.
  ///
  /// In en, this message translates to:
  /// **'You need a financial period before adding transactions.'**
  String get transactionsNoPeriod;

  /// No description provided for @transactionsNoResults.
  ///
  /// In en, this message translates to:
  /// **'No transactions match these filters'**
  String get transactionsNoResults;

  /// No description provided for @transactionsSaved.
  ///
  /// In en, this message translates to:
  /// **'Transaction saved'**
  String get transactionsSaved;

  /// No description provided for @transactionsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by title or description'**
  String get transactionsSearchHint;

  /// No description provided for @transactionsSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get transactionsSort;

  /// No description provided for @transactionsSortAmountAsc.
  ///
  /// In en, this message translates to:
  /// **'Lowest amount'**
  String get transactionsSortAmountAsc;

  /// No description provided for @transactionsSortAmountDesc.
  ///
  /// In en, this message translates to:
  /// **'Highest amount'**
  String get transactionsSortAmountDesc;

  /// No description provided for @transactionsSortDateAsc.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get transactionsSortDateAsc;

  /// No description provided for @transactionsSortDateDesc.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get transactionsSortDateDesc;

  /// No description provided for @transactionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get transactionsTitle;

  /// No description provided for @transactionsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Transaction updated'**
  String get transactionsUpdated;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
