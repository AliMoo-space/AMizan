// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get aboutDeveloperBuiltByLabel => 'BUILT BY';

  @override
  String get aboutDeveloperByline => 'by Ali Mohamed';

  @override
  String get aboutDeveloperConnectTitle => 'Connect & Links';

  @override
  String get aboutDeveloperCredit => 'Developed by Ali Mohamed';

  @override
  String get aboutDeveloperRole => 'Flutter Developer';

  @override
  String aboutLinkCopied(Object label) {
    return '$label link copied';
  }

  @override
  String get aboutLinkGitHub => 'GitHub';

  @override
  String get aboutLinkHint => 'Tap to open · Hold to copy';

  @override
  String get aboutLinkLinkedIn => 'LinkedIn';

  @override
  String get aboutLinkPortfolio => 'Portfolio';

  @override
  String get aboutShareApp => 'Share AMizan';

  @override
  String get aboutShareMessage =>
      'Try AMizan — an offline-first personal finance & projects tracker by Ali Mohamed.\nPortfolio: https://ali-mohamed-portfolio-pi.vercel.app';

  @override
  String get aboutSheetTooltip => 'About AMizan & developer';

  @override
  String get aboutSplashTagline => 'Private offline-first finance tracker';

  @override
  String get accumulatedSavings => 'Accumulated savings';

  @override
  String get actualBalance => 'Actual balance';

  @override
  String get appLockBody => 'Authenticate to see your data.';

  @override
  String get appLockReason => 'Unlock the app to see your expenses';

  @override
  String get appLockRetry => 'Try again';

  @override
  String get appLockTitle => 'App locked';

  @override
  String get appTitle => 'AMizan';

  @override
  String get availableBalance => 'Available balance';

  @override
  String get catIconBank => 'Bank';

  @override
  String get catIconBankReturn => 'Bank return';

  @override
  String get catIconBooks => 'Books';

  @override
  String get catIconBusiness => 'Business';

  @override
  String get catIconCoffeeShort => 'Coffee';

  @override
  String get catIconCommission => 'Commission';

  @override
  String get catIconDividends => 'Dividends';

  @override
  String get catIconElectricity => 'Electricity';

  @override
  String get catIconFuel => 'Fuel';

  @override
  String get catIconGoldAssets => 'Gold & assets';

  @override
  String get catIconIncentives => 'Incentives';

  @override
  String get catIconInstallments => 'Installments';

  @override
  String get catIconInternet => 'Internet';

  @override
  String get catIconInvoices => 'Invoices';

  @override
  String get catIconJob => 'Job';

  @override
  String get catIconMusic => 'Music';

  @override
  String get catIconPayouts => 'Payouts';

  @override
  String get catIconPets => 'Pets';

  @override
  String get catIconPharmacy => 'Pharmacy';

  @override
  String get catIconPhone => 'Phone';

  @override
  String get catIconProfits => 'Profits';

  @override
  String get catIconResale => 'Resale';

  @override
  String get catIconSavingsReturn => 'Savings return';

  @override
  String get catIconSpecialIncome => 'Special income';

  @override
  String get catIconSports => 'Sports';

  @override
  String get catIconSupport => 'Support';

  @override
  String get catIconTransfers => 'Transfers';

  @override
  String get catIconVouchers => 'Vouchers';

  @override
  String get categoriesAddExpense => 'New expense category';

  @override
  String get categoriesAddIncome => 'New income category';

  @override
  String get categoriesAddSavings => 'New savings category';

  @override
  String get categoriesAddTitle => 'New category';

  @override
  String get categoriesAutoColorHint =>
      'Color auto-matches the icon — tap any color to customize';

  @override
  String get categoriesColor => 'Color';

  @override
  String get categoriesDeleteBody => 'This category will be deleted.';

  @override
  String categoriesDeleteNeedsReplacement(Object count) {
    return 'This category is used by $count transactions, and there is no other category of this type to move them to. Create a replacement category first, then delete this one.';
  }

  @override
  String categoriesDeleteNeedsReplacementRecurring(Object count) {
    return 'This category is used by $count recurring rules, and there is no other category of this type to move them to. Create a replacement category first, then delete this one.';
  }

  @override
  String get categoriesDeleteTitle => 'Delete category?';

  @override
  String categoriesDeleteWithMixedUsage(Object recurring, Object transactions) {
    return 'This category is used by $transactions transactions and $recurring recurring rules. Choose a category to move them to.';
  }

  @override
  String categoriesDeleteWithRecurring(Object count) {
    return 'This category is used by $count recurring rules. Choose a category to move them to.';
  }

  @override
  String categoriesDeleteWithTransactions(Object count) {
    return 'This category is used by $count transactions. Choose a category to move them to.';
  }

  @override
  String get categoriesDeleted => 'Category deleted';

  @override
  String get categoriesEditTitle => 'Edit category';

  @override
  String get categoriesEmptyBody =>
      'Create your first category to organize your spending — for example Food or Transport.';

  @override
  String get categoriesEmptyTitle => 'No categories yet';

  @override
  String get categoriesExpense => 'Expense categories';

  @override
  String get categoriesIcon => 'Icon';

  @override
  String get categoriesIconsExpense => 'Expense';

  @override
  String get categoriesIconsIncome => 'Income';

  @override
  String get categoriesIncome => 'Income categories';

  @override
  String get categoriesMoveTo => 'Move transactions to';

  @override
  String get categoriesName => 'Name';

  @override
  String categoriesNameSuggestionHint(String name) {
    return 'Suggested: $name';
  }

  @override
  String get categoriesPresetBadge => 'Quick preset';

  @override
  String get categoriesPresetsRestored => 'Hidden preset categories restored';

  @override
  String get categoriesPreviewPlaceholder => 'Category preview';

  @override
  String categoriesRestorePresets(Object count) {
    return 'Restore hidden presets ($count)';
  }

  @override
  String get categoriesSaved => 'Category saved';

  @override
  String get categoriesSavings => 'Savings categories';

  @override
  String get categoriesSectionEmpty => 'No categories in this section yet.';

  @override
  String get categoriesTitle => 'Categories';

  @override
  String categoriesUsedBy(Object count) {
    return '$count transactions';
  }

  @override
  String categoriesUsedByRecurring(Object count) {
    return '$count recurring';
  }

  @override
  String get commonAdd => 'Add';

  @override
  String get commonAll => 'All';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonClose => 'Close';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonDone => 'Done';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonSave => 'Save';

  @override
  String get commonSearch => 'Search';

  @override
  String get commonShare => 'Share';

  @override
  String get commonUndo => 'Undo';

  @override
  String get currencyNameEGP => 'Egyptian Pound (EGP)';

  @override
  String get currencyNameEUR => 'Euro (EUR)';

  @override
  String get currencyNameGBP => 'British Pound (GBP)';

  @override
  String get currencyNameSAR => 'Saudi Riyal (SAR)';

  @override
  String get currencyNameUSD => 'US Dollar (USD)';

  @override
  String dailySpendingAverageLine(String amount, int days) {
    return 'Your daily average is $amount over $days days';
  }

  @override
  String dailySpendingAverageShort(String amount) {
    return 'Daily avg $amount';
  }

  @override
  String get dailySpendingCategoriesTitle => 'Spending by category';

  @override
  String dailySpendingDayPill(String amount) {
    return 'Spent $amount';
  }

  @override
  String get dailySpendingDayTotalLabel => 'Spent on this day';

  @override
  String get dailySpendingEmptyDay => 'No expenses recorded on this day';

  @override
  String dailySpendingFormulaNote(int days) {
    return 'Calculated as start-of-day balance ÷ $days remaining days';
  }

  @override
  String get dailySpendingLast7DaysTitle => 'Last 7 days spending';

  @override
  String dailySpendingOverBy(String amount) {
    return 'Over by $amount';
  }

  @override
  String dailySpendingOverShort(String amount) {
    return '+$amount over';
  }

  @override
  String dailySpendingRemainingShort(String amount) {
    return '$amount left';
  }

  @override
  String dailySpendingRemainingToday(String amount) {
    return '$amount left today';
  }

  @override
  String dailySpendingSafeLimitLine(String amount) {
    return 'Safe daily limit: $amount';
  }

  @override
  String dailySpendingSafeLimitShort(String amount) {
    return 'Daily limit $amount';
  }

  @override
  String get dailySpendingStatusNearLimit => 'Near limit';

  @override
  String get dailySpendingStatusNone => 'No spending';

  @override
  String get dailySpendingStatusOverLimit => 'Over daily limit';

  @override
  String get dailySpendingStatusSafe => 'On track';

  @override
  String get dailySpendingTapDayHint => 'Tap any day to inspect';

  @override
  String get dailySpendingTitle => 'Daily spending breakdown';

  @override
  String get dailySpendingTodayLabel => 'Today';

  @override
  String get dailySpendingTransactionsTitle => 'Day expenses';

  @override
  String get dailySpendingYesterdayLabel => 'Yesterday';

  @override
  String get dataManagementAboutBody =>
      'AMizan — an offline-first personal finance app for managing your money. Your data stays on your device only and is never sent to any server.';

  @override
  String get dataManagementAboutTitle => 'About the app';

  @override
  String get dataManagementBackupBody =>
      'A backup is a JSON file with all your data: periods, transactions, categories, projects, savings goals, recurring transactions, payment methods and settings. Keep it somewhere safe — anyone with the file can read your financial data.';

  @override
  String get dataManagementBackupSaved => 'Backup saved';

  @override
  String get dataManagementBackupShared => 'Share sheet opened';

  @override
  String get dataManagementBackupTitle => 'Backup';

  @override
  String get dataManagementClearAllBody =>
      'This deletes everything: financial periods, transactions, categories, projects, savings goals and their history, recurring transactions and payment methods. Your settings (currency, language, theme) stay as they are. This cannot be undone.';

  @override
  String get dataManagementClearAllConfirm => 'Delete everything';

  @override
  String get dataManagementClearAllTitle => 'Clear all data';

  @override
  String get dataManagementCleared => 'All data cleared';

  @override
  String get dataManagementDangerTitle => 'Danger zone';

  @override
  String get dataManagementExportBackup => 'Create a backup';

  @override
  String get dataManagementExportCsvTitle => 'CSV export';

  @override
  String get dataManagementExportPeriods => 'Export periods report (CSV)';

  @override
  String get dataManagementExportTransactions => 'Export transactions (CSV)';

  @override
  String get dataManagementExported => 'File saved';

  @override
  String get dataManagementImportBackup => 'Restore a backup';

  @override
  String get dataManagementImportBody =>
      'All your current data will be replaced with the backup\'s data. This cannot be undone after confirming.';

  @override
  String get dataManagementImportDone => 'Backup restored';

  @override
  String dataManagementImportSummary(
      Object date, Object periods, Object transactions) {
    return 'Backup from $date — $periods periods, $transactions transactions.';
  }

  @override
  String get dataManagementImportTitle => 'Restore a backup?';

  @override
  String get dataManagementPrivacyBody =>
      'The app collects no personal data, uses no analytics or tracking, and never logs your amounts. Backup files are private financial data — keep them somewhere safe.';

  @override
  String get dataManagementPrivacyTitle => 'Privacy';

  @override
  String get dataManagementShareBackup => 'Share a backup';

  @override
  String get dataManagementTitle => 'Data management';

  @override
  String dataManagementVersion(Object version) {
    return 'Version $version';
  }

  @override
  String get earlyCloseContinue => 'Continue early closing';

  @override
  String earlyCloseWarningBody(Object scheduledDate) {
    return 'This period is scheduled to end on $scheduledDate. Are you sure you want to close it early?';
  }

  @override
  String get earlyCloseWarningTitle => 'Close period early?';

  @override
  String get errorAmountTooLarge => 'The amount is too large';

  @override
  String get errorBackupFile => 'Could not access the file.';

  @override
  String get errorBackupInvalid => 'The backup file is not valid.';

  @override
  String get errorBackupReference =>
      'The backup has broken links between its data.';

  @override
  String get errorBackupVersion =>
      'This backup version is not compatible with this app.';

  @override
  String get errorCategoryAlreadyExists =>
      'A category with this name already exists';

  @override
  String get errorCategoryHasTransactions =>
      'This category is used by transactions. Create a replacement category of the same type and move them to it first.';

  @override
  String get errorCategoryMoveTargetInvalid =>
      'The replacement category is not valid';

  @override
  String get errorCategoryNameRequired => 'A category name is required';

  @override
  String get errorCategoryNotFound => 'Category not found';

  @override
  String get errorGeneric => 'An unexpected error occurred';

  @override
  String get errorPaymentMethodAlreadyExists =>
      'A payment method with this name already exists';

  @override
  String get errorPaymentMethodNameRequired =>
      'A payment method name is required';

  @override
  String get errorPaymentMethodNotFound => 'Payment method not found';

  @override
  String get errorPeriodAlreadyExists => 'A financial period already exists';

  @override
  String get errorPeriodBudgetNegative =>
      'The monthly budget cannot be negative';

  @override
  String get errorPeriodCloseBeforeLastTransaction =>
      'The closing date cannot be earlier than the last transaction in this period';

  @override
  String get errorPeriodClosedBudgetImmutable =>
      'Cannot change the budget of a closed period';

  @override
  String get errorPeriodClosedImmutable => 'Cannot modify a closed period';

  @override
  String get errorPeriodClosedOpeningBalanceImmutable =>
      'Cannot change the opening balance of a closed period';

  @override
  String get errorPeriodEndBeforeStart =>
      'The end date is before the start date';

  @override
  String get errorPeriodExtendNotLater =>
      'The new end date must be after the current end date';

  @override
  String get errorPeriodHasTransactions =>
      'This period has transactions and cannot be deleted';

  @override
  String get errorPeriodNameRequired => 'A period name is required';

  @override
  String get errorPeriodNameTooLong =>
      'The period name is too long (120 characters maximum)';

  @override
  String get errorPeriodNewStartBeforePreviousEnd =>
      'The new period must start after the previous period ends';

  @override
  String get errorPeriodNoActive => 'There is no active financial period';

  @override
  String get errorPeriodNotFound => 'Financial period not found';

  @override
  String get errorPeriodOpeningBalanceNegative =>
      'The opening balance cannot be negative';

  @override
  String get errorPeriodOverlapsExisting =>
      'The new period overlaps an existing period';

  @override
  String get errorProjectClosedImmutable =>
      'Closed projects cannot be modified';

  @override
  String get errorProjectEndBeforeStart =>
      'Closing date cannot be before start date';

  @override
  String get errorProjectEntryAmountInvalid =>
      'Amount must be greater than zero';

  @override
  String get errorProjectEntryNotFound => 'Entry not found';

  @override
  String get errorProjectEntryTitleRequired => 'Title is required';

  @override
  String get errorProjectEntryTypeInvalid => 'Invalid entry type';

  @override
  String get errorProjectInsufficientBalance =>
      'Amount exceeds the available balance in this project box';

  @override
  String get errorProjectMemberAgreedInvalid =>
      'Agreed amount must be greater than zero';

  @override
  String get errorProjectMemberNameRequired => 'Member name is required';

  @override
  String get errorProjectMemberNameTooLong =>
      'Member name is too long (120 characters maximum)';

  @override
  String get errorProjectMemberNotFound => 'Team member not found';

  @override
  String get errorProjectNameRequired => 'Project name is required';

  @override
  String get errorProjectNameTooLong =>
      'Project name is too long (120 characters maximum)';

  @override
  String get errorProjectNotFound => 'Project not found';

  @override
  String get errorProjectTargetInvalid =>
      'Agreed project value must be greater than zero';

  @override
  String get errorProjectTransferAmountInvalid =>
      'Transfer amount must be valid';

  @override
  String get errorRecurringAmountInvalid => 'The amount is not valid';

  @override
  String get errorRecurringCategoryRequired => 'Choose a category';

  @override
  String get errorRecurringEndBeforeStart =>
      'The end date is before the start date';

  @override
  String get errorRecurringNotFound => 'Recurring transaction not found';

  @override
  String get errorRecurringTitleRequired => 'A title is required';

  @override
  String get errorSavingsAmountInvalid => 'The amount is not valid';

  @override
  String get errorSavingsInsufficient =>
      'The amount is more than the saved balance';

  @override
  String get errorSavingsNameRequired => 'A goal name is required';

  @override
  String get errorSavingsNotFound => 'Savings goal not found';

  @override
  String get errorSavingsTargetInvalid => 'The target amount is not valid';

  @override
  String get errorTransactionAmountInvalid => 'The amount is not valid';

  @override
  String get errorTransactionCategoryRequired => 'Choose a category';

  @override
  String get errorTransactionNoPeriodForDate =>
      'No financial period covers this date';

  @override
  String get errorTransactionNotFound => 'Transaction not found';

  @override
  String get errorTransactionTitleRequired => 'A title is required';

  @override
  String get homeAddExpense => 'Add expense';

  @override
  String get homeAddFirstTransaction => 'Add your first transaction';

  @override
  String get homeAddIncome => 'Add income';

  @override
  String get homeBudgetTitle => 'Budget';

  @override
  String get homeCurrentPeriodSavings => 'This period';

  @override
  String get homeEditOpeningBalanceHint => 'Tap to edit opening balance';

  @override
  String get homeExpensesByCategory => 'Expenses by category';

  @override
  String get homeExpensesChart => 'Expenses';

  @override
  String get homeGreetingEvening => 'Good evening';

  @override
  String get homeGreetingMorning => 'Good morning';

  @override
  String get homeHideBalance => 'Hide balance';

  @override
  String get homeHistoryButton => 'Financial history';

  @override
  String get homeNewPeriodReadyBadge => 'New period ready';

  @override
  String get homeNoExpensesYet => 'No expenses in this period yet';

  @override
  String homePeriodDaysLeft(Object count) {
    return '$count days left';
  }

  @override
  String get homePeriodEndsToday => 'Ends today';

  @override
  String homePeriodOverdueDays(int count) {
    return 'Ended ${count}d ago';
  }

  @override
  String homePeriodStartsOn(Object date) {
    return 'Starts $date';
  }

  @override
  String get homePreviousSavings => 'Previous periods';

  @override
  String get homeRecentTransactions => 'Recent transactions';

  @override
  String get homeResetButton => 'Reset financial period';

  @override
  String get homeSavingsGoalsTitle => 'Savings goals';

  @override
  String get homeSavingsTitle => 'Savings';

  @override
  String get homeShowBalance => 'Show balance';

  @override
  String get homeSpentToday => 'Spent today';

  @override
  String get homeStartPeriodButton => 'Start your first financial period';

  @override
  String get homeSummaryTitle => 'Money summary';

  @override
  String get homeViewAll => 'View all';

  @override
  String get homeViewHistory => 'View transaction history';

  @override
  String get homeWelcomeBody =>
      'Your money moves in financial periods you start yourself — add your income and expenses, and always know where you stand.';

  @override
  String get homeWelcomeTitle => 'Start tracking your money';

  @override
  String homeZeroTransactionsBody(Object amount) {
    return 'Your opening balance is $amount. Add your first transaction to start tracking this period.';
  }

  @override
  String homeZeroTransactionsBudgetBody(Object amount) {
    return 'Your period budget is $amount. Add your first transaction to start tracking this period.';
  }

  @override
  String get homeZeroTransactionsTitle => 'No transactions yet';

  @override
  String get languageArabic => 'Arabic';

  @override
  String get languageEnglish => 'English';

  @override
  String get navHome => 'Home';

  @override
  String get navProjects => 'Projects';

  @override
  String get navSettings => 'Settings';

  @override
  String get navStatistics => 'Statistics';

  @override
  String get navSuggestions => 'Insights';

  @override
  String get navTransactions => 'Transactions';

  @override
  String get paymentMethodDefaultTag => 'Default';

  @override
  String get paymentMethodsAddTitle => 'New payment method';

  @override
  String get paymentMethodsAutoTypeHint =>
      'Type auto-detects from name — tap any type to change';

  @override
  String paymentMethodsDeleteBody(String name) {
    return '«$name» will be permanently deleted.';
  }

  @override
  String get paymentMethodsDeleteTitle => 'Delete payment method?';

  @override
  String paymentMethodsDeleteWithUsage(int count) {
    return 'This method is used by $count entries. Past transactions will stay safely intact — you can move them to another method or leave them unassigned.';
  }

  @override
  String get paymentMethodsDeleted => 'Payment method deleted';

  @override
  String get paymentMethodsDisabled => 'Disabled';

  @override
  String get paymentMethodsEditTitle => 'Edit payment method';

  @override
  String get paymentMethodsEmptyBody =>
      'Add your first payment method — for example Cash or your bank account.';

  @override
  String get paymentMethodsEmptyTitle => 'No payment methods yet';

  @override
  String get paymentMethodsKeepUnassigned => 'Leave unassigned';

  @override
  String get paymentMethodsMoveTo => 'Move linked entries to';

  @override
  String get paymentMethodsName => 'Name';

  @override
  String get paymentMethodsPreviewPlaceholder => 'Payment method preview';

  @override
  String get paymentMethodsQuickPresetsTitle => 'Popular methods (quick pick)';

  @override
  String get paymentMethodsSaved => 'Payment method saved';

  @override
  String get paymentMethodsTitle => 'Payment methods';

  @override
  String get paymentMethodsType => 'Type';

  @override
  String get paymentMethodsTypeBank => 'Bank Account';

  @override
  String get paymentMethodsTypeCash => 'Cash';

  @override
  String get paymentMethodsTypeCredit => 'Credit Card';

  @override
  String get paymentMethodsTypeDebit => 'Debit Card';

  @override
  String get paymentMethodsTypeOther => 'Other';

  @override
  String get paymentMethodsTypeWallet => 'Mobile Wallet';

  @override
  String get paymentPresetApplePay => 'Apple Pay';

  @override
  String get paymentPresetBankTransfer => 'Bank Transfer';

  @override
  String get paymentPresetInstapay => 'InstaPay';

  @override
  String get paymentPresetMada => 'Mada';

  @override
  String get paymentPresetStcPay => 'STC Pay';

  @override
  String get paymentPresetVodafoneCash => 'Vodafone Cash';

  @override
  String get periodActive => 'Active';

  @override
  String get periodBudgetUpdated => 'Period budget updated';

  @override
  String get periodClosed => 'Closed';

  @override
  String get periodCurrentOpeningBalance => 'Current opening balance';

  @override
  String get periodDeleteActiveNote =>
      'This is the active period. After deleting it there will be no active period, and Home returns to the welcome screen.';

  @override
  String periodDeleteBlockedBody(Object count) {
    return 'This period has $count transactions. Transactions are never deleted with a period — delete the transactions first or keep the period.';
  }

  @override
  String get periodDeleteBlockedTitle => 'This period cannot be deleted';

  @override
  String get periodDeleteBody =>
      'This period will be deleted permanently. This cannot be undone.';

  @override
  String get periodDeleteTitle => 'Delete period?';

  @override
  String get periodDeleted => 'Period deleted';

  @override
  String get periodEditBudgetBody =>
      'Changes only this active period\'s budget. Your default monthly salary and archived periods will not change.';

  @override
  String get periodEditBudgetTitle => 'Edit period budget';

  @override
  String get periodEditOpeningBalanceBody =>
      'Updates this active period\'s opening balance and saves it as the default starting balance for future periods. Transactions, savings, and archived periods will not change.';

  @override
  String get periodEditOpeningBalanceTitle => 'Edit opening balance';

  @override
  String get periodEndAction => 'End period';

  @override
  String periodEndAlertOverdueBody(int days) {
    return 'This cycle passed its scheduled end $days days ago. Extend it or close it to start a new one.';
  }

  @override
  String get periodEndAlertOverdueTitle => 'Cycle end date passed';

  @override
  String get periodEndAlertRemindLater => 'Remind me later';

  @override
  String get periodEndAlertTodayBody =>
      'Your active cycle ends today. Would you like to extend it or close it and start a new one?';

  @override
  String get periodEndAlertTodayTitle => 'Cycle ends today';

  @override
  String get periodEndAndStartNew => 'End period & start new';

  @override
  String periodEndBannerOverdueBody(String name, String date) {
    return '\"$name\" was scheduled to end on $date. Extend it or close it now.';
  }

  @override
  String periodEndBannerTodayBody(String name) {
    return '\"$name\" ends today — extend it or close and start a new cycle?';
  }

  @override
  String get periodEndCloseShort => 'Close & new';

  @override
  String get periodEndDate => 'End date';

  @override
  String get periodExpense => 'Expenses';

  @override
  String get periodExtendAction => 'Extend cycle';

  @override
  String get periodExtendChooseDuration => 'Choose extension';

  @override
  String get periodExtendConfirmAction => 'Confirm extension';

  @override
  String get periodExtendCustomDate => 'Custom date';

  @override
  String get periodExtendMakeOpenEnded => 'Open-ended';

  @override
  String get periodExtendNewEndDateLabel => 'New end date';

  @override
  String get periodExtendPickDate => 'Pick a date';

  @override
  String get periodExtendPlus15Days => '+15 days';

  @override
  String get periodExtendPlus1Month => '+1 month';

  @override
  String get periodExtendPlus7Days => '+7 days';

  @override
  String get periodExtendSubtitle =>
      'Add extra days or pick a new end date for your active cycle without affecting transactions.';

  @override
  String get periodExtendTitle => 'Extend financial cycle';

  @override
  String get periodExtendedDone => 'Cycle extended';

  @override
  String get periodHistoryTitle => 'Financial history';

  @override
  String get periodIncome => 'Income';

  @override
  String get periodMonthlyBudget => 'Monthly budget / salary';

  @override
  String get periodName => 'Period name';

  @override
  String get periodNet => 'Period net';

  @override
  String get periodNotes => 'Notes (optional)';

  @override
  String get periodOpenEnded => 'Open-ended';

  @override
  String get periodOpeningBalance => 'Opening balance';

  @override
  String get periodOpeningBalanceUpdated => 'Opening balance updated';

  @override
  String get periodRemainingBudget => 'Remaining budget';

  @override
  String get periodRenameTitle => 'Rename period';

  @override
  String get periodRenamed => 'Period renamed';

  @override
  String get periodSavings => 'Savings';

  @override
  String get periodScheduledEndDate => 'Scheduled end date';

  @override
  String get periodStartDate => 'Start date';

  @override
  String get periodTransactionCount => 'Transactions';

  @override
  String get periodUpdateDefaultSalary => 'Save as default monthly salary';

  @override
  String get periodsEmptyBody =>
      'No financial periods yet. Start your first period.';

  @override
  String get periodsEmptyTitle => 'No financial periods';

  @override
  String get periodsTitle => 'Financial periods';

  @override
  String get projectAddExpense => 'Add expense';

  @override
  String get projectAddPayment => 'Add payment';

  @override
  String get projectAvailableBox => 'Available in project box';

  @override
  String get projectClientHint => 'Client or partner name';

  @override
  String get projectClientLabel => 'Client / party (optional)';

  @override
  String projectClientOverCollected(Object extra) {
    return 'Collected $extra above target';
  }

  @override
  String get projectClientPaidFull => 'Fully collected';

  @override
  String get projectClientProgress => 'Client collection';

  @override
  String projectClientRemaining(Object amount) {
    return 'Remaining from client: $amount';
  }

  @override
  String get projectCloseAction => 'Close project';

  @override
  String get projectCloseConfirm => 'Confirm closing';

  @override
  String get projectCloseModeArchiveOnly =>
      'Close without transferring (archive only)';

  @override
  String get projectCloseModeMonthly => 'Move all to monthly cycle';

  @override
  String get projectCloseModeSavings => 'Move all to accumulated savings';

  @override
  String get projectCloseModeSplit => 'Split between monthly & savings';

  @override
  String get projectCloseSettlementNone =>
      'No remaining balance to settle. The project will be moved to the closed archive.';

  @override
  String get projectCloseSettlementTitle => 'Remaining box balance settlement';

  @override
  String get projectCloseSplitMismatch =>
      'Monthly + savings cannot exceed the remaining project balance.';

  @override
  String get projectCloseSplitMonthly => 'Amount for monthly cycle';

  @override
  String get projectCloseSplitSavings => 'Amount for accumulated savings';

  @override
  String get projectCloseTitle => 'Close project';

  @override
  String get projectCloseUnpaidTeamWarning =>
      'Heads up: some team members still have unpaid agreed amounts:';

  @override
  String get projectClosedDone => 'Project closed and archived';

  @override
  String projectClosedOn(Object date) {
    return 'Closed $date';
  }

  @override
  String get projectClosedReadOnlyNote =>
      'This project is closed and kept as a read-only archive.';

  @override
  String projectCollectedOf(Object collected, Object target) {
    return 'Collected $collected of $target';
  }

  @override
  String projectDaysRunning(Object count) {
    return 'Running for $count days';
  }

  @override
  String get projectDeleteBody =>
      'This project, its team members, and its entries will be deleted permanently. Transfers already sent to your monthly period will remain in your monthly history.';

  @override
  String get projectDeleteTitle => 'Delete project?';

  @override
  String get projectDeleted => 'Project deleted';

  @override
  String get projectEndDate => 'Closing date';

  @override
  String get projectEntryAmount => 'Amount';

  @override
  String get projectEntryDeleteBody =>
      'This entry will be permanently deleted.';

  @override
  String get projectEntryDeleteLinkedBody =>
      'This entry and its linked income transaction in your monthly period will both be permanently deleted.';

  @override
  String get projectEntryDeleteTitle => 'Delete entry?';

  @override
  String get projectEntryDeleted => 'Entry deleted';

  @override
  String get projectEntryExpense => 'Expense';

  @override
  String get projectEntryMember => 'Team member';

  @override
  String get projectEntryMemberPayout => 'Team payout';

  @override
  String get projectEntryPayment => 'Payment';

  @override
  String get projectEntrySaved => 'Entry saved';

  @override
  String get projectEntryTitle => 'Title / description';

  @override
  String get projectEntryTitleHintExpense =>
      'e.g. Server, Domain, Materials, Tool...';

  @override
  String get projectEntryTitleHintPayment =>
      'e.g. Deposit, Milestone 1, Final delivery...';

  @override
  String get projectEntryTitleHintPayout => 'e.g. First payout, Final share...';

  @override
  String get projectEntryTransferMonthly => 'To monthly cycle';

  @override
  String get projectEntryTransferSavings => 'To savings';

  @override
  String projectEntryUseRemaining(Object amount) {
    return 'Use remaining ($amount)';
  }

  @override
  String get projectExpenses => 'Project expenses';

  @override
  String get projectFilterAll => 'All';

  @override
  String get projectFilterExpense => 'Expenses';

  @override
  String get projectFilterIncome => 'Payments';

  @override
  String get projectFilterTeam => 'Team';

  @override
  String get projectFilterTransfers => 'Transfers';

  @override
  String get projectIncome => 'Payments received';

  @override
  String get projectLedgerEmpty => 'No movements in this project yet.';

  @override
  String get projectLedgerSection => 'Project history';

  @override
  String get projectMemberAgreed => 'Agreed amount (optional)';

  @override
  String get projectMemberAgreedHelper =>
      'Optional — enter the agreed fixed payout to see what is paid and what remains.';

  @override
  String get projectMemberDeleteBody =>
      'This member will be removed from the team list. Past payout entries will stay in the project history.';

  @override
  String get projectMemberDeleteTitle => 'Remove team member?';

  @override
  String get projectMemberDeleted => 'Team member removed';

  @override
  String get projectMemberFullyPaid => 'Paid in full';

  @override
  String get projectMemberName => 'Member name';

  @override
  String get projectMemberNameHint => 'e.g. Ahmed, Mohamed...';

  @override
  String projectMemberOverpaid(Object amount) {
    return 'Overpaid by $amount';
  }

  @override
  String get projectMemberPaid => 'Paid';

  @override
  String get projectMemberPayoutAction => 'Pay';

  @override
  String get projectMemberRemaining => 'Remaining';

  @override
  String get projectMemberRole => 'Role (optional)';

  @override
  String get projectMemberRoleHint => 'e.g. Designer, Developer, Assistant...';

  @override
  String get projectMemberSaved => 'Team member saved';

  @override
  String get projectNameHint =>
      'e.g. Mobile app, Website redesign, Store setup...';

  @override
  String get projectNameLabel => 'Project name';

  @override
  String get projectNetProfit => 'Net profit';

  @override
  String get projectNotesLabel => 'Notes (optional)';

  @override
  String get projectSaved => 'Project saved';

  @override
  String get projectStartDate => 'Start date';

  @override
  String projectStartedOn(Object date) {
    return 'Started $date';
  }

  @override
  String get projectStatusActive => 'Active';

  @override
  String get projectStatusClosed => 'Closed';

  @override
  String projectTargetBelowCollectedWarning(Object collected, Object extra) {
    return 'Heads up: this is $extra less than the $collected already collected.';
  }

  @override
  String get projectTargetClearAction => 'Remove value';

  @override
  String get projectTargetCleared => 'Agreed project value removed';

  @override
  String get projectTargetCollectedSoFar => 'Collected so far';

  @override
  String get projectTargetCurrent => 'Current total';

  @override
  String get projectTargetDecreaseAmountLabel => 'Discount / reduction';

  @override
  String get projectTargetDecreaseExceedsCurrent =>
      'Reduction must be less than the current total.';

  @override
  String get projectTargetEditTitle => 'Edit agreed project value';

  @override
  String get projectTargetHelper =>
      'Optional — enter the total agreed price to track collected payments and remaining balance owed by the client.';

  @override
  String get projectTargetHint => 'Leave empty if not fixed';

  @override
  String get projectTargetIncreaseAmountLabel => 'Increase amount';

  @override
  String get projectTargetLabel => 'Agreed project value (optional)';

  @override
  String get projectTargetModeDecrease => 'Decrease';

  @override
  String get projectTargetModeDirect => 'Set';

  @override
  String get projectTargetModeIncrease => 'Increase';

  @override
  String get projectTargetNewAmountLabel => 'Agreed project value';

  @override
  String get projectTargetPreviewNewRemaining => 'New remaining from client';

  @override
  String get projectTargetPreviewNewTotal => 'New agreed total';

  @override
  String get projectTargetSetAction => 'Set value';

  @override
  String get projectTargetSetPrompt =>
      'Track client collection progress and remaining balance';

  @override
  String get projectTargetSetTitle => 'Set agreed project value';

  @override
  String get projectTargetUpdated => 'Agreed project value updated';

  @override
  String get projectTeamAdd => 'Add member';

  @override
  String get projectTeamEdit => 'Edit member';

  @override
  String get projectTeamEmpty =>
      'Working with partners? Add team members to track their agreed shares and payouts.';

  @override
  String get projectTeamPaid => 'Paid to team';

  @override
  String get projectTeamSection => 'Team & partners';

  @override
  String get projectTransferAll => 'Transfer all';

  @override
  String projectTransferAvailable(Object amount) {
    return 'Available in box: $amount';
  }

  @override
  String get projectTransferCategoryName => 'Projects';

  @override
  String projectTransferDefaultTitle(Object name) {
    return 'Transfer from $name';
  }

  @override
  String get projectTransferDestination => 'Destination';

  @override
  String get projectTransferDone => 'Transfer completed';

  @override
  String get projectTransferFunds => 'Transfer to self';

  @override
  String get projectTransferNoFunds =>
      'No positive balance available in this project to transfer.';

  @override
  String get projectTransferTitle => 'Transfer from project';

  @override
  String get projectTransferToMonthly => 'Current monthly cycle';

  @override
  String get projectTransferToMonthlyHint =>
      'Added as income to your active monthly balance.';

  @override
  String get projectTransferToSavings => 'Accumulated savings';

  @override
  String get projectTransferToSavingsHint =>
      'Added directly to accumulated savings without affecting monthly spending.';

  @override
  String get projectTransferredOut => 'Transferred to you';

  @override
  String get projectsActiveBalanceTotal => 'Total balance in active projects';

  @override
  String projectsActiveCount(Object count) {
    return '$count active';
  }

  @override
  String get projectsActiveTab => 'Active';

  @override
  String get projectsAddTitle => 'New project';

  @override
  String get projectsClientRemainingTotal => 'Owed by clients';

  @override
  String get projectsClosedTab => 'Closed';

  @override
  String get projectsEditTitle => 'Edit project';

  @override
  String get projectsEmptyBody =>
      'Create an open-ended project to track client payments, work expenses, team payouts, and transfers to your personal balance.';

  @override
  String get projectsEmptyTitle => 'No projects yet';

  @override
  String get projectsIsolatedNote =>
      'Isolated from your Home balance until transferred';

  @override
  String get projectsNoActiveBody =>
      'Start a new project to track its payments, expenses, and team shares separately from your monthly cycle.';

  @override
  String get projectsNoActiveTitle => 'No active projects';

  @override
  String get projectsNoClosedBody =>
      'Finished projects will appear here as read-only archive records.';

  @override
  String get projectsNoClosedTitle => 'No closed projects yet';

  @override
  String get projectsSwitchProject => 'Switch project';

  @override
  String get projectsSwitcherTitle => 'Choose a project';

  @override
  String get projectsTeamRemainingTotal => 'Owed to team';

  @override
  String get projectsTitle => 'Projects';

  @override
  String get quickEntryDescriptionHint => 'Short description (optional)';

  @override
  String get recurringActive => 'Active';

  @override
  String recurringActiveCount(Object count) {
    return '$count active';
  }

  @override
  String get recurringAddTitle => 'New recurring transaction';

  @override
  String get recurringAmount => 'Amount';

  @override
  String get recurringCategory => 'Category';

  @override
  String get recurringDeleteBody =>
      'This recurring transaction will be deleted. Transactions already created will stay.';

  @override
  String get recurringDeleteTitle => 'Delete recurring transaction?';

  @override
  String get recurringDeleted => 'Recurring transaction deleted';

  @override
  String get recurringDueToday => 'Today';

  @override
  String get recurringDueTomorrow => 'Tomorrow';

  @override
  String get recurringEditTitle => 'Edit recurring transaction';

  @override
  String get recurringEmptyBody =>
      'Set up rent, subscriptions or a salary to be recorded automatically when they are due.';

  @override
  String get recurringEmptyTitle => 'No recurring transactions yet';

  @override
  String get recurringEndDate => 'End date (optional)';

  @override
  String get recurringEndDateNone => 'No end date';

  @override
  String get recurringFrequency => 'Repeat';

  @override
  String get recurringFrequencyDaily => 'Daily';

  @override
  String get recurringFrequencyMonthly => 'Monthly';

  @override
  String get recurringFrequencyWeekly => 'Weekly';

  @override
  String get recurringFrequencyYearly => 'Yearly';

  @override
  String recurringGenerated(Object count) {
    return '$count transactions created';
  }

  @override
  String get recurringMonthlyEstimate => 'Estimated monthly';

  @override
  String get recurringNeverGenerated => 'Not created yet';

  @override
  String get recurringNextDue => 'Next due';

  @override
  String get recurringNoDue => 'No upcoming date';

  @override
  String get recurringPausedBadge => 'Paused';

  @override
  String get recurringPaymentMethod => 'Payment method';

  @override
  String get recurringQuickTemplatesTitle => 'Quick start';

  @override
  String get recurringSaveButton => 'Save recurring';

  @override
  String get recurringSaved => 'Recurring transaction saved';

  @override
  String get recurringScheduleDetails => 'Schedule & payment';

  @override
  String get recurringStartDate => 'Start date';

  @override
  String get recurringStartNextMonth => '1st of next month';

  @override
  String get recurringStartToday => 'Today';

  @override
  String get recurringStartsToday => 'Starts today';

  @override
  String get recurringTemplateGym => 'Gym';

  @override
  String get recurringTemplateInternet => 'Internet';

  @override
  String get recurringTemplateRent => 'Rent';

  @override
  String get recurringTemplateSalary => 'Salary';

  @override
  String get recurringTemplateSubscription => 'Subscription';

  @override
  String get recurringTitle => 'Recurring transactions';

  @override
  String get recurringTitleField => 'Title';

  @override
  String get recurringType => 'Type';

  @override
  String get resetClosingEndDate => 'Current period closing date';

  @override
  String get resetConfirm => 'Confirm reset';

  @override
  String get resetDone => 'The period was closed and a new one started';

  @override
  String resetFinalConfirmBody(Object closingDate, Object nextStartDate) {
    return 'The current period will close on $closingDate and the next period will start on $nextStartDate. All historical transactions and accumulated savings will be preserved.';
  }

  @override
  String get resetFinalConfirmTitle => 'Confirm period closing?';

  @override
  String get resetImpactAccumulatedSavings => 'Accumulated savings (preserved)';

  @override
  String get resetImpactAvailableAfter => 'New available balance';

  @override
  String get resetImpactNewBudget => 'New period budget';

  @override
  String get resetImpactNewNet => 'New period net';

  @override
  String get resetImpactNewOpening => 'New period opening balance';

  @override
  String get resetImpactNextStartDate => 'Next period start date';

  @override
  String get resetImpactPeriodSavings => 'Current period savings';

  @override
  String get resetImpactPreviousClosing => 'Current period closing balance';

  @override
  String get resetImpactPreviousEnd => 'Current period closing date';

  @override
  String get resetImpactTitle => 'Reset impact';

  @override
  String get resetImpactTotalFundsAfter => 'Total funds after reset';

  @override
  String get resetImpactTotalUnchanged => 'Total balance does not change';

  @override
  String get resetNewEndDate => 'New period end date (optional)';

  @override
  String get resetNewPeriodBudget => 'New period budget / salary';

  @override
  String get resetNewPeriodOpeningBalance => 'New period opening balance';

  @override
  String get resetNewStartDate => 'New period start date';

  @override
  String get resetOpeningAdjustment => 'Opening adjustment (optional)';

  @override
  String get resetPeriodBody =>
      'The current period will be closed and a new one started. No transaction will be deleted and your total balance will not change.';

  @override
  String get resetPeriodTitle => 'Reset financial period';

  @override
  String get resetStepCloseCurrent => '1. Close current period';

  @override
  String get resetStepNewPeriod => '2. Set up new period';

  @override
  String get resetStepReview => '3. Review & confirm';

  @override
  String resetSuccessArchived(Object periodName) {
    return '\"$periodName\" has been closed and archived safely.';
  }

  @override
  String get resetSuccessCta => 'Start in new period';

  @override
  String get resetSuccessDuration => 'Duration';

  @override
  String get resetSuccessTitle => 'New period started';

  @override
  String get resetUpdateDefaultOpeningBalance =>
      'Also update default starting balance';

  @override
  String get resetUpdateDefaultSalary => 'Also update default monthly salary';

  @override
  String get savingsAddTitle => 'New savings goal';

  @override
  String get savingsAmount => 'Amount';

  @override
  String get savingsCompleted => 'Completed';

  @override
  String get savingsDeleteBody => 'This goal and its history will be deleted.';

  @override
  String get savingsDeleteTitle => 'Delete savings goal?';

  @override
  String get savingsDeposit => 'Add money';

  @override
  String get savingsDepositTitle => 'Add money to goal';

  @override
  String get savingsEditTitle => 'Edit savings goal';

  @override
  String get savingsEmptyBody =>
      'Create a goal to set money aside for something you want. Saving is not spending — your total balance does not change.';

  @override
  String get savingsEmptyTitle => 'No savings goals yet';

  @override
  String get savingsGoalDeleted => 'Savings goal deleted';

  @override
  String get savingsGoalSaved => 'Savings goal saved';

  @override
  String get savingsInfoBody =>
      'Money you move to a goal is set aside from your balance. It is not counted as an expense, and your total balance does not change.';

  @override
  String get savingsMovementDeposit => 'Deposit';

  @override
  String get savingsMovementWithdraw => 'Withdrawal';

  @override
  String get savingsMovementsEmpty => 'No deposits or withdrawals yet.';

  @override
  String get savingsMovementsTitle => 'History';

  @override
  String get savingsName => 'Goal name';

  @override
  String get savingsNote => 'Note (optional)';

  @override
  String get savingsRemaining => 'Remaining';

  @override
  String get savingsSaved => 'Saved';

  @override
  String get savingsTarget => 'Target amount';

  @override
  String get savingsTargetDate => 'Target date (optional)';

  @override
  String get savingsTargetDateNone => 'No target date';

  @override
  String get savingsTitle => 'Savings goals';

  @override
  String get savingsTotalSaved => 'Total saved';

  @override
  String get savingsWithdraw => 'Withdraw';

  @override
  String get savingsWithdrawTitle => 'Withdraw from goal';

  @override
  String get settingsBiometricEnabled => 'App lock enabled';

  @override
  String get settingsBiometricLock => 'Lock the app with biometrics';

  @override
  String get settingsBiometricLockBody =>
      'Ask for authentication every time the app opens.';

  @override
  String get settingsBiometricUnavailable =>
      'No biometrics or device lock is available on this device.';

  @override
  String get settingsCategories => 'Categories';

  @override
  String settingsCategoriesSummary(Object expenseCount, Object incomeCount) {
    return '$expenseCount expense · $incomeCount income';
  }

  @override
  String get settingsCurrency => 'Currency';

  @override
  String get settingsDataManagement => 'Data management';

  @override
  String get settingsDefaultMonthlySalary => 'Default monthly salary / budget';

  @override
  String get settingsDefaultMonthlySalaryBody =>
      'Suggested budget for new and automatically created periods. Changing it never modifies active or archived periods.';

  @override
  String get settingsDefaultMonthlySalaryEditTitle => 'Default monthly salary';

  @override
  String get settingsDefaultMonthlySalarySaved =>
      'Default monthly salary saved';

  @override
  String get settingsDefaultOpeningBalance => 'Default starting balance';

  @override
  String get settingsDefaultOpeningBalanceBody =>
      'Starting opening balance for new and automatically created periods. Changing it never modifies archived periods.';

  @override
  String get settingsDefaultOpeningBalanceSaved =>
      'Default starting balance saved';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsManagement => 'Management';

  @override
  String get settingsMonthlyBudgetSection => 'Monthly salary & budget';

  @override
  String get settingsPaymentMethods => 'Payment methods';

  @override
  String get settingsRecurring => 'Recurring transactions';

  @override
  String get settingsSavingsGoals => 'Savings goals';

  @override
  String get settingsSecurity => 'Security';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get startFirstPeriodBody =>
      'Pick the start date of your first financial period and its opening balance. You can start a new period on any date later.';

  @override
  String get startFirstPeriodTitle => 'Start your first financial period';

  @override
  String get statisticsAverageDaily => 'Average daily spending';

  @override
  String statisticsAverageDailyDays(int days) {
    return 'Over $days days';
  }

  @override
  String get statisticsCompareTitle => 'Compared to the previous period';

  @override
  String get statisticsDaily => 'Daily';

  @override
  String get statisticsEmptyBody =>
      'Charts and reports will appear here once you add transactions.';

  @override
  String get statisticsEmptyTitle => 'No data to analyze yet';

  @override
  String get statisticsIncomeVsExpense => 'Income vs expenses';

  @override
  String get statisticsMonthly => 'Monthly';

  @override
  String get statisticsNoPrevious => 'No previous period to compare with.';

  @override
  String get statisticsNoSavings => 'No savings goals yet.';

  @override
  String get statisticsNoTransactions => 'No transactions in this period.';

  @override
  String get statisticsTitle => 'Statistics';

  @override
  String get statisticsTopCategories => 'Top spending categories';

  @override
  String get statisticsTotalSavings => 'Total savings';

  @override
  String get statisticsWeekly => 'Weekly';

  @override
  String get statisticsYearly => 'Yearly';

  @override
  String get suggestedCatBills => 'Bills';

  @override
  String get suggestedCatBonuses => 'Bonuses';

  @override
  String get suggestedCatCashback => 'Cashback';

  @override
  String get suggestedCatCoffee => 'Coffee & Drinks';

  @override
  String get suggestedCatEducation => 'Education';

  @override
  String get suggestedCatEmergencyFund => 'Emergency fund';

  @override
  String get suggestedCatEntertainment => 'Entertainment';

  @override
  String get suggestedCatExtraIncome => 'Extra Income';

  @override
  String get suggestedCatFood => 'Food';

  @override
  String get suggestedCatFreelance => 'Freelance';

  @override
  String get suggestedCatGifts => 'Gifts';

  @override
  String get suggestedCatGroceries => 'Groceries';

  @override
  String get suggestedCatHealth => 'Health';

  @override
  String get suggestedCatHousing => 'Housing';

  @override
  String get suggestedCatInvestment => 'Investment';

  @override
  String get suggestedCatInvestments => 'Investments';

  @override
  String get suggestedCatMonthlySavings => 'Monthly savings';

  @override
  String get suggestedCatOther => 'Other';

  @override
  String get suggestedCatRental => 'Rental';

  @override
  String get suggestedCatSalary => 'Salary';

  @override
  String get suggestedCatSales => 'Sales';

  @override
  String get suggestedCatShopping => 'Shopping';

  @override
  String get suggestedCatSubscriptions => 'Subscriptions';

  @override
  String get suggestedCatTransport => 'Transport';

  @override
  String get suggestedCatTravelSavings => 'Travel';

  @override
  String get suggestionActionDailySpending => 'Daily spending details';

  @override
  String get suggestionActionManageCycle => 'Manage cycle';

  @override
  String get suggestionActionOpenSavings => 'Savings goals';

  @override
  String get suggestionActionReviewRecurring => 'Review recurring';

  @override
  String get suggestionActionViewCategory => 'View category entries';

  @override
  String get suggestionActionViewStats => 'Open statistics';

  @override
  String suggestionBurnRateBody(int days, String safeLimit) {
    return 'At your current pace, your balance could run out in ~$days days before the cycle ends. Aiming for $safeLimit/day keeps you safe.';
  }

  @override
  String get suggestionBurnRateTitle => 'Balance may run out early';

  @override
  String suggestionCycleEndingBody(String periodName, String balanceAmount) {
    return '\"$periodName\" is wrapping up with $balanceAmount available. Decide whether to extend it or close and start a new cycle.';
  }

  @override
  String suggestionCycleEndingTitle(int days) {
    return 'Cycle ends in $days days';
  }

  @override
  String suggestionDailyHealthyBody(String avgAmount, String surplusAmount) {
    return 'Your $avgAmount/day average sits comfortably below your safe limit, pointing to a projected $surplusAmount end-of-cycle surplus.';
  }

  @override
  String get suggestionDailyHealthyTitle => 'Healthy daily spending pace';

  @override
  String suggestionDailyOverBody(String overAmount, String limitAmount) {
    return 'Today\'s spending exceeded your safe daily limit ($limitAmount) by $overAmount. Try pacing lighter tomorrow to rebalance.';
  }

  @override
  String get suggestionDailyOverTitle => 'Over today\'s daily limit';

  @override
  String suggestionDeficitChip(String amount) {
    return 'Shortfall $amount';
  }

  @override
  String suggestionDropBody(String periodName, String deltaDaily) {
    return 'Nice work! You reduced your daily spending by $deltaDaily/day compared to \"$periodName\".';
  }

  @override
  String suggestionDropTitle(int percent) {
    return 'Spending down $percent% vs last cycle';
  }

  @override
  String suggestionOnboardingSavingsBody(String suggestedAmount) {
    return 'Your available balance gives room to set aside $suggestedAmount toward an emergency fund or personal goal.';
  }

  @override
  String get suggestionOnboardingSavingsTitle =>
      'Start your first savings goal';

  @override
  String get suggestionOnboardingTrackingBody =>
      'Once you log at least 2 expenses in the active cycle, the app will calculate your health score and tailored saving tips.';

  @override
  String get suggestionOnboardingTrackingTitle =>
      'Log a few expenses to unlock insights';

  @override
  String suggestionRecurringLoadBody(String monthlyTotal, int percent) {
    return 'Active recurring expenses total ~$monthlyTotal/month ($percent% of cycle funding). Review your subscriptions for unused ones.';
  }

  @override
  String get suggestionRecurringLoadTitle => 'Heavy recurring commitments';

  @override
  String suggestionSpikeBody(String periodName, String deltaDaily) {
    return 'Your daily spending pace is $deltaDaily/day higher than \"$periodName\". Check Statistics to spot which category drove the jump.';
  }

  @override
  String suggestionSpikeTitle(int percent) {
    return 'Spending up $percent% vs last cycle';
  }

  @override
  String suggestionSurplusChip(String amount) {
    return 'Proj. +$amount';
  }

  @override
  String suggestionSurplusSavingsBody(
      String suggestedAmount, String goalName, String remainingAmount) {
    return 'Your available cushion lets you put $suggestedAmount toward \"$goalName\" ($remainingAmount left to reach target).';
  }

  @override
  String suggestionSurplusSavingsTitle(String goalName) {
    return 'Boost your \"$goalName\" goal';
  }

  @override
  String suggestionTopCategoryBody(
      String category, int percent, String totalAmount, String savingAmount) {
    return '\"$category\" accounts for $percent% of your expenses ($totalAmount). Trimming it by just 15% would save around $savingAmount this cycle.';
  }

  @override
  String suggestionTopCategoryTitle(String category) {
    return 'High spend on \"$category\"';
  }

  @override
  String get suggestionsAllClearBody =>
      'You\'ve reviewed all current suggestions for this cycle.';

  @override
  String get suggestionsAllClearTitle => 'You\'re all caught up';

  @override
  String get suggestionsDismissTooltip => 'Dismiss suggestion';

  @override
  String get suggestionsEmptyTopicBody =>
      'Try switching topics or viewing all suggestions.';

  @override
  String get suggestionsEmptyTopicTitle => 'No suggestions in this section';

  @override
  String get suggestionsHealthAttentionBody =>
      'Spending is ahead of your safe limit — consider trimming non-essential costs.';

  @override
  String get suggestionsHealthAttentionTitle => 'High spending pace';

  @override
  String get suggestionsHealthCautionBody =>
      'Spending pace is creeping up — review the tips below to stay on budget.';

  @override
  String get suggestionsHealthCautionTitle => 'Needs a little care';

  @override
  String get suggestionsHealthExcellentBody =>
      'Your spending pace is well balanced — keep up the strong discipline.';

  @override
  String get suggestionsHealthExcellentTitle => 'Excellent financial pace';

  @override
  String get suggestionsHealthGettingStartedBody =>
      'Log daily expenses so the app can analyze your habits and suggest practical savings.';

  @override
  String get suggestionsHealthGettingStartedTitle =>
      'Your smart finance assistant';

  @override
  String get suggestionsHealthGoodBody =>
      'Steady trajectory with a few easy ways to save even more.';

  @override
  String get suggestionsHealthGoodTitle => 'Solid financial health';

  @override
  String get suggestionsOfflinePrivacyNote =>
      '100% offline on-device analysis — your data never leaves your phone';

  @override
  String get suggestionsPotentialSavingLabel => 'Savings opportunity';

  @override
  String get suggestionsPriorityHigh => 'Important';

  @override
  String get suggestionsPriorityInfo => 'Tip';

  @override
  String get suggestionsPriorityMedium => 'Optimize';

  @override
  String get suggestionsPriorityPositive => 'Great progress';

  @override
  String get suggestionsProjectedEndLabel => 'Projected end balance';

  @override
  String get suggestionsRefreshTooltip => 'Refresh insights';

  @override
  String get suggestionsRestoreAll => 'Restore all';

  @override
  String suggestionsRestoreDismissed(int count) {
    return 'Restore dismissed ($count)';
  }

  @override
  String get suggestionsTitle => 'Smart suggestions';

  @override
  String get suggestionsTopicPlanning => 'Planning';

  @override
  String get suggestionsTopicSaving => 'Saving';

  @override
  String get suggestionsTopicSpending => 'Spending';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get themeSystem => 'System';

  @override
  String get timePickerAm => 'AM';

  @override
  String get timePickerClear => 'Clear time';

  @override
  String get timePickerHour => 'Hour';

  @override
  String get timePickerMinute => 'Min';

  @override
  String get timePickerNow => 'Now';

  @override
  String get timePickerPm => 'PM';

  @override
  String get timePickerTitle => 'Select time';

  @override
  String get totalFunds => 'Total funds';

  @override
  String get transactionAddCategory => 'New category';

  @override
  String get transactionAddSuggestedCategories => 'Add suggested categories';

  @override
  String get transactionAddTitle => 'Add transaction';

  @override
  String get transactionAdditionalDetails => 'Additional details';

  @override
  String get transactionAllCategories => 'All categories';

  @override
  String get transactionAmount => 'Amount';

  @override
  String get transactionCategory => 'Category';

  @override
  String get transactionCategoryLongPressHint =>
      'Long-press a category to delete';

  @override
  String get transactionDate => 'Date';

  @override
  String transactionDeleteCategoryConfirm(Object name) {
    return 'Delete category \"$name\"?';
  }

  @override
  String get transactionDescription => 'Description (optional)';

  @override
  String get transactionDetailsTitle => 'Transaction details';

  @override
  String get transactionEditTitle => 'Edit transaction';

  @override
  String get transactionFewerCategories => 'Show less';

  @override
  String get transactionNoCategoriesForType =>
      'No categories yet. Create one or pick from suggestions.';

  @override
  String get transactionNotes => 'Notes (optional)';

  @override
  String get transactionOtherItemHint => 'e.g. Repair, gift, custom item...';

  @override
  String get transactionOtherItemLabel => 'Enter item name';

  @override
  String get transactionPaymentMethod => 'Payment method';

  @override
  String get transactionPaymentMethodNone => 'Not set';

  @override
  String get transactionSaveButton => 'Save transaction';

  @override
  String get transactionSavingsHint =>
      'Transferred from your available period budget to accumulated savings (not counted as an expense).';

  @override
  String transactionSuggestedAddCount(Object count) {
    return 'Add selected ($count)';
  }

  @override
  String transactionSuggestedAdded(Object count) {
    return 'Added $count categories';
  }

  @override
  String get transactionSuggestedAlreadyExists => 'Already added';

  @override
  String get transactionSuggestedBody =>
      'Choose the categories you want to add:';

  @override
  String get transactionSuggestedTitle => 'Suggested categories';

  @override
  String get transactionTime => 'Time (optional)';

  @override
  String get transactionTimeNone => 'Not set';

  @override
  String get transactionTitleField => 'Title';

  @override
  String get transactionTitleOptionalHint =>
      'Optional — defaults to category name';

  @override
  String get transactionType => 'Type';

  @override
  String get transactionUnknownCategory => 'Unknown category';

  @override
  String get transactionsClearFilters => 'Clear filters';

  @override
  String get transactionsClosedPeriodWarning =>
      'This date is inside a closed period. The transaction is kept in that period and the period stays closed.';

  @override
  String transactionsCountLabel(int count) {
    return '$count transactions';
  }

  @override
  String get transactionsDeleteBody =>
      'This transaction will be permanently deleted.';

  @override
  String get transactionsDeleteTitle => 'Delete transaction?';

  @override
  String get transactionsDeleted => 'Transaction deleted';

  @override
  String get transactionsEmptyBody =>
      'Transactions you add will appear here, grouped by date.';

  @override
  String get transactionsEmptyTitle => 'No transactions yet';

  @override
  String get transactionsFilterAllPeriods => 'All periods';

  @override
  String get transactionsFilterApply => 'Apply filters';

  @override
  String get transactionsFilterButton => 'Filter';

  @override
  String get transactionsFilterCategory => 'Category';

  @override
  String get transactionsFilterDateFrom => 'From';

  @override
  String get transactionsFilterDateRange => 'Date range';

  @override
  String get transactionsFilterDateTo => 'To';

  @override
  String get transactionsFilterExpense => 'Expense';

  @override
  String get transactionsFilterIncome => 'Income';

  @override
  String get transactionsFilterPaymentMethod => 'Payment method';

  @override
  String get transactionsFilterPeriod => 'Period';

  @override
  String get transactionsFilterPickRange => 'Pick custom range';

  @override
  String get transactionsFilterReset => 'Reset';

  @override
  String get transactionsFilterSavings => 'Savings';

  @override
  String get transactionsFilterSheetTitle => 'Filter transactions';

  @override
  String get transactionsFilterType => 'Type';

  @override
  String get transactionsNoPeriod =>
      'You need a financial period before adding transactions.';

  @override
  String get transactionsNoResults => 'No transactions match these filters';

  @override
  String get transactionsQuickLast7Days => 'Last 7 days';

  @override
  String get transactionsQuickThisPeriod => 'This cycle';

  @override
  String get transactionsQuickToday => 'Today';

  @override
  String get transactionsSaved => 'Transaction saved';

  @override
  String get transactionsSearchHint => 'Search by title or description';

  @override
  String get transactionsSort => 'Sort';

  @override
  String get transactionsSortAmountAsc => 'Lowest amount';

  @override
  String get transactionsSortAmountDesc => 'Highest amount';

  @override
  String get transactionsSortDateAsc => 'Oldest first';

  @override
  String get transactionsSortDateDesc => 'Newest first';

  @override
  String get transactionsTitle => 'Transactions';

  @override
  String get transactionsUpdated => 'Transaction updated';
}
