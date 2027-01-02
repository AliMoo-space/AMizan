// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get aboutDeveloperBuiltByLabel => 'تطوير';

  @override
  String get aboutDeveloperByline => 'تطوير Ali Mohamed';

  @override
  String get aboutDeveloperConnectTitle => 'التواصل والروابط';

  @override
  String get aboutDeveloperCredit => 'تطوير Ali Mohamed';

  @override
  String get aboutDeveloperRole => 'مطوّر Flutter';

  @override
  String aboutLinkCopied(Object label) {
    return 'تم نسخ رابط $label';
  }

  @override
  String get aboutLinkGitHub => 'GitHub';

  @override
  String get aboutLinkHint => 'اضغط للفتح · اضغط مطولًا للنسخ';

  @override
  String get aboutLinkLinkedIn => 'LinkedIn';

  @override
  String get aboutLinkPortfolio => 'معرض الأعمال';

  @override
  String get aboutShareApp => 'مشاركة تطبيق AMizan';

  @override
  String get aboutShareMessage =>
      'جرّب AMizan — تطبيق لإدارة المصاريف والدورات المالية والمشاريع بدون إنترنت، تطوير Ali Mohamed.\nPortfolio: https://ali-mohamed-portfolio-pi.vercel.app';

  @override
  String get aboutSheetTooltip => 'عن التطبيق والمطوّر';

  @override
  String get aboutSplashTagline => 'إدارة ذكية لمصاريفك بدون إنترنت';

  @override
  String get accumulatedSavings => 'الادخار التراكمي';

  @override
  String get actualBalance => 'الرصيد الفعلي';

  @override
  String get appLockBody => 'تحقق من هويتك لعرض بياناتك.';

  @override
  String get appLockReason => 'افتح التطبيق لعرض مصاريفك';

  @override
  String get appLockRetry => 'إعادة المحاولة';

  @override
  String get appLockTitle => 'التطبيق مقفل';

  @override
  String get appTitle => 'AMizan';

  @override
  String get availableBalance => 'الرصيد المتاح';

  @override
  String get catIconBank => 'البنك';

  @override
  String get catIconBankReturn => 'عائد بنكي';

  @override
  String get catIconBooks => 'الكتب';

  @override
  String get catIconBusiness => 'تجارة';

  @override
  String get catIconCoffeeShort => 'القهوة';

  @override
  String get catIconCommission => 'عمولة';

  @override
  String get catIconDividends => 'أسهم';

  @override
  String get catIconElectricity => 'الكهرباء';

  @override
  String get catIconFuel => 'الوقود';

  @override
  String get catIconGoldAssets => 'ذهب وأصول';

  @override
  String get catIconIncentives => 'حوافز';

  @override
  String get catIconInstallments => 'أقساط';

  @override
  String get catIconInternet => 'الإنترنت';

  @override
  String get catIconInvoices => 'فواتير عملاء';

  @override
  String get catIconJob => 'الوظيفة';

  @override
  String get catIconMusic => 'الموسيقى';

  @override
  String get catIconPayouts => 'مستحقات';

  @override
  String get catIconPets => 'حيوانات';

  @override
  String get catIconPharmacy => 'الصيدلية';

  @override
  String get catIconPhone => 'الموبايل';

  @override
  String get catIconProfits => 'أرباح';

  @override
  String get catIconResale => 'بيع مستعمل';

  @override
  String get catIconSavingsReturn => 'عائد ادخار';

  @override
  String get catIconSpecialIncome => 'دخل مميز';

  @override
  String get catIconSports => 'الرياضة';

  @override
  String get catIconSupport => 'دعم ومساعدة';

  @override
  String get catIconTransfers => 'تحويلات';

  @override
  String get catIconVouchers => 'قسائم';

  @override
  String get categoriesAddExpense => 'تصنيف مصروف جديد';

  @override
  String get categoriesAddIncome => 'تصنيف دخل جديد';

  @override
  String get categoriesAddSavings => 'تصنيف ادخار جديد';

  @override
  String get categoriesAddTitle => 'تصنيف جديد';

  @override
  String get categoriesAutoColorHint =>
      'يُختار اللون تلقائيًا مع الأيقونة ويمكنك تغييره';

  @override
  String get categoriesColor => 'اللون';

  @override
  String get categoriesDeleteBody => 'سيتم حذف هذا التصنيف.';

  @override
  String categoriesDeleteNeedsReplacement(Object count) {
    return 'التصنيف ده مستخدم في $count معاملة، ومفيش تصنيف تاني من نفس النوع تنقلهم عليه. أنشئ تصنيف بديل الأول، وبعدين احذف ده.';
  }

  @override
  String categoriesDeleteNeedsReplacementRecurring(Object count) {
    return 'التصنيف ده مستخدم في $count معاملة متكررة، ومفيش تصنيف تاني من نفس النوع تنقلهم عليه. أنشئ تصنيف بديل الأول، وبعدين احذف ده.';
  }

  @override
  String get categoriesDeleteTitle => 'حذف التصنيف؟';

  @override
  String categoriesDeleteWithMixedUsage(Object recurring, Object transactions) {
    return 'هذا التصنيف مستخدم في $transactions معاملة و$recurring معاملة متكررة. اختر تصنيفًا لنقلها إليه.';
  }

  @override
  String categoriesDeleteWithRecurring(Object count) {
    return 'هذا التصنيف مستخدم في $count معاملة متكررة. اختر تصنيفًا لنقلها إليه.';
  }

  @override
  String categoriesDeleteWithTransactions(Object count) {
    return 'هذا التصنيف مستخدم في $count معاملة. اختر تصنيفًا لنقلها إليه.';
  }

  @override
  String get categoriesDeleted => 'تم حذف التصنيف';

  @override
  String get categoriesEditTitle => 'تعديل التصنيف';

  @override
  String get categoriesEmptyBody =>
      'أنشئ أول تصنيف عشان تنظّم مصروفك — زي الأكل أو المواصلات.';

  @override
  String get categoriesEmptyTitle => 'لا توجد تصنيفات بعد';

  @override
  String get categoriesExpense => 'تصنيفات المصروفات';

  @override
  String get categoriesIcon => 'الأيقونة';

  @override
  String get categoriesIconsExpense => 'المصروف';

  @override
  String get categoriesIconsIncome => 'الدخل';

  @override
  String get categoriesIncome => 'تصنيفات الدخل';

  @override
  String get categoriesMoveTo => 'نقل المعاملات إلى';

  @override
  String get categoriesName => 'الاسم';

  @override
  String categoriesNameSuggestionHint(String name) {
    return 'مقترح: $name';
  }

  @override
  String get categoriesPresetBadge => 'جاهز';

  @override
  String get categoriesPresetsRestored => 'تمت استعادة التصنيفات الجاهزة';

  @override
  String get categoriesPreviewPlaceholder => 'معاينة التصنيف';

  @override
  String categoriesRestorePresets(Object count) {
    return 'استعادة التصنيفات الجاهزة ($count)';
  }

  @override
  String get categoriesSaved => 'تم حفظ التصنيف';

  @override
  String get categoriesSavings => 'تصنيفات الادخار';

  @override
  String get categoriesSectionEmpty => 'لا توجد تصنيفات في هذا القسم بعد.';

  @override
  String get categoriesTitle => 'التصنيفات';

  @override
  String categoriesUsedBy(Object count) {
    return '$count معاملة';
  }

  @override
  String categoriesUsedByRecurring(Object count) {
    return '$count متكررة';
  }

  @override
  String get commonAdd => 'إضافة';

  @override
  String get commonAll => 'الكل';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get commonClose => 'إغلاق';

  @override
  String get commonConfirm => 'تأكيد';

  @override
  String get commonDelete => 'حذف';

  @override
  String get commonDone => 'تم';

  @override
  String get commonEdit => 'تعديل';

  @override
  String get commonSave => 'حفظ';

  @override
  String get commonSearch => 'بحث';

  @override
  String get commonShare => 'مشاركة';

  @override
  String get commonUndo => 'تراجع';

  @override
  String get currencyNameEGP => 'جنيه مصري (EGP)';

  @override
  String get currencyNameEUR => 'يورو (EUR)';

  @override
  String get currencyNameGBP => 'جنيه إسترليني (GBP)';

  @override
  String get currencyNameSAR => 'ريال سعودي (SAR)';

  @override
  String get currencyNameUSD => 'دولار أمريكي (USD)';

  @override
  String dailySpendingAverageLine(String amount, int days) {
    return 'متوسط صرفك اليومي $amount خلال $days يوم في الدورة';
  }

  @override
  String dailySpendingAverageShort(String amount) {
    return 'المتوسط اليومي $amount';
  }

  @override
  String get dailySpendingCategoriesTitle => 'توزيع الصرف حسب التصنيف';

  @override
  String dailySpendingDayPill(String amount) {
    return 'صرف $amount';
  }

  @override
  String get dailySpendingDayTotalLabel => 'مصروف هذا اليوم';

  @override
  String get dailySpendingEmptyDay => 'لم تسجّل أي مصروفات في هذا اليوم';

  @override
  String dailySpendingFormulaNote(int days) {
    return 'محسوب بقسمة رصيد بداية اليوم على $days يوم متبقٍ في الدورة';
  }

  @override
  String get dailySpendingLast7DaysTitle => 'صرف آخر 7 أيام';

  @override
  String dailySpendingOverBy(String amount) {
    return 'تجاوز بـ $amount';
  }

  @override
  String dailySpendingOverShort(String amount) {
    return 'تجاوز $amount';
  }

  @override
  String dailySpendingRemainingShort(String amount) {
    return 'متبقي $amount';
  }

  @override
  String dailySpendingRemainingToday(String amount) {
    return 'متبقي لك $amount';
  }

  @override
  String dailySpendingSafeLimitLine(String amount) {
    return 'الحد اليومي المقترح: $amount';
  }

  @override
  String dailySpendingSafeLimitShort(String amount) {
    return 'الحد اليومي $amount';
  }

  @override
  String get dailySpendingStatusNearLimit => 'قريب من الحد';

  @override
  String get dailySpendingStatusNone => 'لا يوجد صرف';

  @override
  String get dailySpendingStatusOverLimit => 'تجاوز الحد اليومي';

  @override
  String get dailySpendingStatusSafe => 'ضمن الحد الآمن';

  @override
  String get dailySpendingTapDayHint => 'اضغط على أي يوم للتفاصيل';

  @override
  String get dailySpendingTitle => 'تفاصيل الصرف اليومي';

  @override
  String get dailySpendingTodayLabel => 'اليوم';

  @override
  String get dailySpendingTransactionsTitle => 'مصروفات اليوم المحدد';

  @override
  String get dailySpendingYesterdayLabel => 'أمس';

  @override
  String get dataManagementAboutBody =>
      'AMizan — تطبيق لإدارة أموالك ومصاريفك يعمل دون اتصال بالإنترنت بالكامل. بياناتك محفوظة على جهازك فقط، ولا تُرسل إلى أي خادم.';

  @override
  String get dataManagementAboutTitle => 'حول التطبيق';

  @override
  String get dataManagementBackupBody =>
      'النسخة الاحتياطية ملف JSON فيه كل بياناتك: الدورات والمعاملات والتصنيفات والمشاريع والأهداف والمعاملات المتكررة وطرق الدفع والإعدادات. احتفظ بها في مكان آمن — أي شخص لديه الملف يستطيع قراءة بياناتك المالية.';

  @override
  String get dataManagementBackupSaved => 'تم حفظ النسخة الاحتياطية';

  @override
  String get dataManagementBackupShared => 'تم فتح نافذة المشاركة';

  @override
  String get dataManagementBackupTitle => 'النسخ الاحتياطي';

  @override
  String get dataManagementClearAllBody =>
      'هيمسح كل حاجة: الدورات المالية، المعاملات، التصنيفات، المشاريع، أهداف الادخار وحركاتها، المعاملات المتكررة، وطرق الدفع. إعداداتك (العملة واللغة والمظهر) هتفضل زي ما هي. الإجراء ده مينفعش يتراجع عنه.';

  @override
  String get dataManagementClearAllConfirm => 'امسح كل حاجة';

  @override
  String get dataManagementClearAllTitle => 'مسح كل البيانات';

  @override
  String get dataManagementCleared => 'تم مسح كل البيانات';

  @override
  String get dataManagementDangerTitle => 'منطقة الخطر';

  @override
  String get dataManagementExportBackup => 'إنشاء نسخة احتياطية';

  @override
  String get dataManagementExportCsvTitle => 'تصدير CSV';

  @override
  String get dataManagementExportPeriods => 'تصدير تقرير الدورات (CSV)';

  @override
  String get dataManagementExportTransactions => 'تصدير المعاملات (CSV)';

  @override
  String get dataManagementExported => 'تم حفظ الملف';

  @override
  String get dataManagementImportBackup => 'استيراد نسخة احتياطية';

  @override
  String get dataManagementImportBody =>
      'سيتم استبدال كل بياناتك الحالية ببيانات النسخة. لا يمكن التراجع عن هذا بعد التأكيد.';

  @override
  String get dataManagementImportDone => 'تمت استعادة النسخة الاحتياطية';

  @override
  String dataManagementImportSummary(
      Object date, Object periods, Object transactions) {
    return 'النسخة من $date — $periods دورة، $transactions معاملة.';
  }

  @override
  String get dataManagementImportTitle => 'استيراد نسخة احتياطية؟';

  @override
  String get dataManagementPrivacyBody =>
      'لا يجمع التطبيق أي بيانات شخصية، ولا يستخدم تحليلات أو تتبعًا، ولا يسجّل مبالغك في أي سجلات. ملفات النسخ الاحتياطي بيانات مالية خاصة — احتفظ بها في مكان آمن.';

  @override
  String get dataManagementPrivacyTitle => 'الخصوصية';

  @override
  String get dataManagementShareBackup => 'مشاركة النسخة الاحتياطية';

  @override
  String get dataManagementTitle => 'إدارة البيانات';

  @override
  String dataManagementVersion(Object version) {
    return 'الإصدار $version';
  }

  @override
  String get earlyCloseContinue => 'متابعة الإغلاق المبكر';

  @override
  String earlyCloseWarningBody(Object scheduledDate) {
    return 'موعد انتهاء هذه الدورة المجدول هو $scheduledDate. هل أنت متأكد من رغبتك في إغلاقها مبكرًا؟';
  }

  @override
  String get earlyCloseWarningTitle => 'إغلاق الدورة مبكرًا؟';

  @override
  String get errorAmountTooLarge => 'المبلغ كبير جدًا';

  @override
  String get errorBackupFile => 'تعذّر الوصول إلى الملف.';

  @override
  String get errorBackupInvalid => 'ملف النسخة الاحتياطية غير صالح.';

  @override
  String get errorBackupReference =>
      'النسخة الاحتياطية فيها روابط مكسورة بين بياناتها.';

  @override
  String get errorBackupVersion =>
      'إصدار النسخة الاحتياطية غير متوافق مع هذا التطبيق.';

  @override
  String get errorCategoryAlreadyExists => 'يوجد تصنيف بهذا الاسم بالفعل';

  @override
  String get errorCategoryHasTransactions =>
      'هذا التصنيف مستخدم في معاملات. أنشئ تصنيفًا بديلًا من نفس النوع وانقلها إليه أولًا.';

  @override
  String get errorCategoryMoveTargetInvalid => 'التصنيف البديل غير صحيح';

  @override
  String get errorCategoryNameRequired => 'اسم التصنيف مطلوب';

  @override
  String get errorCategoryNotFound => 'التصنيف غير موجود';

  @override
  String get errorGeneric => 'حدث خطأ غير متوقع';

  @override
  String get errorPaymentMethodAlreadyExists =>
      'توجد طريقة دفع بهذا الاسم بالفعل';

  @override
  String get errorPaymentMethodNameRequired => 'اسم طريقة الدفع مطلوب';

  @override
  String get errorPaymentMethodNotFound => 'طريقة الدفع غير موجودة';

  @override
  String get errorPeriodAlreadyExists => 'توجد دورة مالية بالفعل';

  @override
  String get errorPeriodBudgetNegative =>
      'الميزانية الشهرية لا يمكن أن تكون سالبة';

  @override
  String get errorPeriodCloseBeforeLastTransaction =>
      'لا يمكن أن يكون تاريخ الإغلاق قبل آخر معاملة في هذه الدورة';

  @override
  String get errorPeriodClosedBudgetImmutable =>
      'لا يمكن تعديل ميزانية دورة مغلقة';

  @override
  String get errorPeriodClosedImmutable => 'لا يمكن تعديل دورة مغلقة';

  @override
  String get errorPeriodClosedOpeningBalanceImmutable =>
      'لا يمكن تعديل رصيد بداية دورة مغلقة';

  @override
  String get errorPeriodEndBeforeStart => 'تاريخ النهاية قبل تاريخ البداية';

  @override
  String get errorPeriodExtendNotLater =>
      'يجب أن يكون تاريخ النهاية الجديد بعد تاريخ النهاية الحالي';

  @override
  String get errorPeriodHasTransactions =>
      'هذه الدورة فيها معاملات ولا يمكن حذفها';

  @override
  String get errorPeriodNameRequired => 'اسم الدورة مطلوب';

  @override
  String get errorPeriodNameTooLong =>
      'اسم الدورة طويل جدًا (120 حرفًا كحد أقصى)';

  @override
  String get errorPeriodNewStartBeforePreviousEnd =>
      'يجب أن تبدأ الدورة الجديدة بعد نهاية الدورة السابقة';

  @override
  String get errorPeriodNoActive => 'لا توجد دورة مالية نشطة';

  @override
  String get errorPeriodNotFound => 'الدورة المالية غير موجودة';

  @override
  String get errorPeriodOpeningBalanceNegative =>
      'رصيد البداية لا يمكن أن يكون سالبًا';

  @override
  String get errorPeriodOverlapsExisting =>
      'الدورة الجديدة تتداخل مع دورة موجودة';

  @override
  String get errorProjectClosedImmutable => 'لا يمكن تعديل مشروع مغلق';

  @override
  String get errorProjectEndBeforeStart =>
      'تاريخ الإغلاق لا يمكن أن يكون قبل تاريخ البداية';

  @override
  String get errorProjectEntryAmountInvalid => 'المبلغ يجب أن يكون أكبر من صفر';

  @override
  String get errorProjectEntryNotFound => 'الحركة غير موجودة';

  @override
  String get errorProjectEntryTitleRequired => 'العنوان مطلوب';

  @override
  String get errorProjectEntryTypeInvalid => 'نوع الحركة غير صالح';

  @override
  String get errorProjectInsufficientBalance =>
      'المبلغ أكبر من الرصيد المتاح حاليًا في صندوق المشروع';

  @override
  String get errorProjectMemberAgreedInvalid =>
      'المبلغ المتفق عليه يجب أن يكون أكبر من صفر';

  @override
  String get errorProjectMemberNameRequired => 'اسم عضو الفريق مطلوب';

  @override
  String get errorProjectMemberNameTooLong =>
      'اسم عضو الفريق طويل جدًا (120 حرفًا كحد أقصى)';

  @override
  String get errorProjectMemberNotFound => 'عضو الفريق غير موجود';

  @override
  String get errorProjectNameRequired => 'اسم المشروع مطلوب';

  @override
  String get errorProjectNameTooLong =>
      'اسم المشروع طويل جدًا (120 حرفًا كحد أقصى)';

  @override
  String get errorProjectNotFound => 'المشروع غير موجود';

  @override
  String get errorProjectTargetInvalid =>
      'قيمة المشروع يجب أن تكون أكبر من صفر';

  @override
  String get errorProjectTransferAmountInvalid => 'مبلغ التحويل غير صحيح';

  @override
  String get errorRecurringAmountInvalid => 'المبلغ غير صحيح';

  @override
  String get errorRecurringCategoryRequired => 'اختر تصنيفًا';

  @override
  String get errorRecurringEndBeforeStart => 'تاريخ النهاية قبل تاريخ البداية';

  @override
  String get errorRecurringNotFound => 'المعاملة المتكررة غير موجودة';

  @override
  String get errorRecurringTitleRequired => 'العنوان مطلوب';

  @override
  String get errorSavingsAmountInvalid => 'المبلغ غير صحيح';

  @override
  String get errorSavingsInsufficient => 'المبلغ أكبر من الرصيد المدخر';

  @override
  String get errorSavingsNameRequired => 'اسم الهدف مطلوب';

  @override
  String get errorSavingsNotFound => 'هدف الادخار غير موجود';

  @override
  String get errorSavingsTargetInvalid => 'المبلغ المستهدف غير صحيح';

  @override
  String get errorTransactionAmountInvalid => 'المبلغ غير صحيح';

  @override
  String get errorTransactionCategoryRequired => 'اختر تصنيفًا';

  @override
  String get errorTransactionNoPeriodForDate =>
      'لا توجد دورة مالية تغطي هذا التاريخ';

  @override
  String get errorTransactionNotFound => 'المعاملة غير موجودة';

  @override
  String get errorTransactionTitleRequired => 'العنوان مطلوب';

  @override
  String get homeAddExpense => 'إضافة مصروف';

  @override
  String get homeAddFirstTransaction => 'أضف أول معاملة';

  @override
  String get homeAddIncome => 'إضافة دخل';

  @override
  String get homeBudgetTitle => 'الميزانية';

  @override
  String get homeCurrentPeriodSavings => 'الدورة الحالية';

  @override
  String get homeEditOpeningBalanceHint => 'اضغط لتعديل رصيد البداية';

  @override
  String get homeExpensesByCategory => 'المصروفات حسب التصنيف';

  @override
  String get homeExpensesChart => 'المصروفات';

  @override
  String get homeGreetingEvening => 'مساء الخير';

  @override
  String get homeGreetingMorning => 'صباح الخير';

  @override
  String get homeHideBalance => 'إخفاء الرصيد';

  @override
  String get homeHistoryButton => 'الدورات السابقة';

  @override
  String get homeNewPeriodReadyBadge => 'دورة جديدة جاهزة';

  @override
  String get homeNoExpensesYet => 'لا توجد مصروفات في هذه الدورة بعد';

  @override
  String homePeriodDaysLeft(Object count) {
    return 'متبقي $count يوم';
  }

  @override
  String get homePeriodEndsToday => 'تنتهي اليوم';

  @override
  String homePeriodOverdueDays(int count) {
    return 'انتهت منذ $count يوم';
  }

  @override
  String homePeriodStartsOn(Object date) {
    return 'تبدأ $date';
  }

  @override
  String get homePreviousSavings => 'الدورات السابقة';

  @override
  String get homeRecentTransactions => 'آخر المعاملات';

  @override
  String get homeResetButton => 'تصفير الدورة المالية';

  @override
  String get homeSavingsGoalsTitle => 'أهداف الادخار';

  @override
  String get homeSavingsTitle => 'الادخار';

  @override
  String get homeShowBalance => 'إظهار الرصيد';

  @override
  String get homeSpentToday => 'مصروف اليوم';

  @override
  String get homeStartPeriodButton => 'ابدأ دورتك المالية الأولى';

  @override
  String get homeSummaryTitle => 'ملخص أموالك';

  @override
  String get homeViewAll => 'عرض الكل';

  @override
  String get homeViewHistory => 'عرض سجل المعاملات';

  @override
  String get homeWelcomeBody =>
      'مصروفك بيمشي في دورات مالية بتبدأها بنفسك — سجّل دخلك ومصروفك، واعرف دايمًا فلوسك رايحة فين.';

  @override
  String get homeWelcomeTitle => 'ابدأ تتبّع مصروفك';

  @override
  String homeZeroTransactionsBody(Object amount) {
    return 'رصيد البداية $amount. أضف أول معاملة عشان تبدأ تتبّع الدورة دي.';
  }

  @override
  String homeZeroTransactionsBudgetBody(Object amount) {
    return 'ميزانية هذه الدورة $amount. أضف أول معاملة عشان تبدأ تتبّع الدورة دي.';
  }

  @override
  String get homeZeroTransactionsTitle => 'لسه مفيش معاملات';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navProjects => 'المشاريع';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get navStatistics => 'الإحصائيات';

  @override
  String get navSuggestions => 'الاقتراحات';

  @override
  String get navTransactions => 'المعاملات';

  @override
  String get paymentMethodDefaultTag => 'افتراضي';

  @override
  String get paymentMethodsAddTitle => 'طريقة دفع جديدة';

  @override
  String get paymentMethodsAutoTypeHint =>
      'يُحدَّد النوع تلقائيًا من الاسم ويمكنك تغييره';

  @override
  String paymentMethodsDeleteBody(String name) {
    return 'سيتم حذف «$name» نهائيًا.';
  }

  @override
  String get paymentMethodsDeleteTitle => 'حذف طريقة الدفع؟';

  @override
  String paymentMethodsDeleteWithUsage(int count) {
    return 'هذه الطريقة مستخدمة في $count عملية. المعاملات السابقة ستبقى كما هي ولن تُحذف، ويمكنك نقلها لطريقة أخرى أو إبقائها بدون طريقة دفع.';
  }

  @override
  String get paymentMethodsDeleted => 'تم حذف طريقة الدفع';

  @override
  String get paymentMethodsDisabled => 'معطلة';

  @override
  String get paymentMethodsEditTitle => 'تعديل طريقة الدفع';

  @override
  String get paymentMethodsEmptyBody =>
      'أضف أول طريقة دفع — زي الكاش أو حسابك البنكي.';

  @override
  String get paymentMethodsEmptyTitle => 'لا توجد طرق دفع بعد';

  @override
  String get paymentMethodsKeepUnassigned => 'إبقاء بدون طريقة دفع';

  @override
  String get paymentMethodsMoveTo => 'نقل المعاملات المرتبطة إلى';

  @override
  String get paymentMethodsName => 'الاسم';

  @override
  String get paymentMethodsPreviewPlaceholder => 'معاينة طريقة الدفع';

  @override
  String get paymentMethodsQuickPresetsTitle => 'طرق شائعة (اختيار سريع)';

  @override
  String get paymentMethodsSaved => 'تم حفظ طريقة الدفع';

  @override
  String get paymentMethodsTitle => 'طرق الدفع';

  @override
  String get paymentMethodsType => 'النوع';

  @override
  String get paymentMethodsTypeBank => 'حساب بنكي';

  @override
  String get paymentMethodsTypeCash => 'نقدي';

  @override
  String get paymentMethodsTypeCredit => 'بطاقة ائتمانية';

  @override
  String get paymentMethodsTypeDebit => 'بطاقة خصم';

  @override
  String get paymentMethodsTypeOther => 'أخرى';

  @override
  String get paymentMethodsTypeWallet => 'محفظة إلكترونية';

  @override
  String get paymentPresetApplePay => 'Apple Pay';

  @override
  String get paymentPresetBankTransfer => 'تحويل بنكي';

  @override
  String get paymentPresetInstapay => 'انستا باي';

  @override
  String get paymentPresetMada => 'مدى';

  @override
  String get paymentPresetStcPay => 'STC Pay';

  @override
  String get paymentPresetVodafoneCash => 'فودافون كاش';

  @override
  String get periodActive => 'نشطة';

  @override
  String get periodBudgetUpdated => 'تم تحديث ميزانية الدورة';

  @override
  String get periodClosed => 'مغلقة';

  @override
  String get periodCurrentOpeningBalance => 'رصيد البداية الحالي';

  @override
  String get periodDeleteActiveNote =>
      'هذه هي الدورة النشطة. بعد حذفها لن تكون هناك دورة نشطة وستعود الرئيسية إلى شاشة البداية.';

  @override
  String periodDeleteBlockedBody(Object count) {
    return 'هذه الدورة فيها $count معاملة. المعاملات لا تُحذف أبدًا مع الدورة — احذف المعاملات أولًا أو احتفظ بالدورة.';
  }

  @override
  String get periodDeleteBlockedTitle => 'لا يمكن حذف هذه الدورة';

  @override
  String get periodDeleteBody =>
      'سيتم حذف هذه الدورة نهائيًا. لا يمكن التراجع عن هذا.';

  @override
  String get periodDeleteTitle => 'حذف الدورة؟';

  @override
  String get periodDeleted => 'تم حذف الدورة';

  @override
  String get periodEditBudgetBody =>
      'يعدّل هذا ميزانية الدورة النشطة فقط. لن يتغير المرتب الشهري الافتراضي أو الدورات المؤرشفة.';

  @override
  String get periodEditBudgetTitle => 'تعديل ميزانية الدورة';

  @override
  String get periodEditOpeningBalanceBody =>
      'يعدّل رصيد بداية الدورة النشطة ويحفظه كرصيد بداية افتراضي للدورات القادمة. لن تتغير المعاملات أو الادخار أو الدورات المؤرشفة.';

  @override
  String get periodEditOpeningBalanceTitle => 'تعديل رصيد البداية';

  @override
  String get periodEndAction => 'إنهاء الدورة';

  @override
  String periodEndAlertOverdueBody(int days) {
    return 'تجاوزت الدورة تاريخ نهايتها منذ $days يوم. اختر تمديدها أو إغلاقها وبدء دورة جديدة.';
  }

  @override
  String get periodEndAlertOverdueTitle => 'انتهت مدة الدورة';

  @override
  String get periodEndAlertRemindLater => 'تذكيري لاحقًا';

  @override
  String get periodEndAlertTodayBody =>
      'تنتهي الدورة الحالية اليوم. هل تريد تمديدها أم إغلاقها وبدء دورة جديدة؟';

  @override
  String get periodEndAlertTodayTitle => 'وصلت لنهاية الدورة';

  @override
  String get periodEndAndStartNew => 'إنهاء الدورة وبدء دورة جديدة';

  @override
  String periodEndBannerOverdueBody(String name, String date) {
    return 'كان مقررًا انتهاء «$name» في $date. يمكنك تمديدها أو إغلاقها الآن.';
  }

  @override
  String periodEndBannerTodayBody(String name) {
    return 'تنتهي «$name» اليوم — هل تريد تمديدها أم إغلاقها وبدء دورة جديدة؟';
  }

  @override
  String get periodEndCloseShort => 'إغلاق وجديدة';

  @override
  String get periodEndDate => 'تاريخ النهاية';

  @override
  String get periodExpense => 'المصروفات';

  @override
  String get periodExtendAction => 'تمديد الدورة';

  @override
  String get periodExtendChooseDuration => 'اختر مدة التمديد';

  @override
  String get periodExtendConfirmAction => 'تأكيد التمديد';

  @override
  String get periodExtendCustomDate => 'تاريخ مخصص';

  @override
  String get periodExtendMakeOpenEnded => 'بدون نهاية';

  @override
  String get periodExtendNewEndDateLabel => 'تاريخ النهاية الجديد';

  @override
  String get periodExtendPickDate => 'اختر التاريخ';

  @override
  String get periodExtendPlus15Days => '+15 يومًا';

  @override
  String get periodExtendPlus1Month => '+شهر';

  @override
  String get periodExtendPlus7Days => '+7 أيام';

  @override
  String get periodExtendSubtitle =>
      'أضف أيامًا إضافية أو حدد تاريخ نهاية جديد للدورة النشطة دون التأثير على معاملاتك.';

  @override
  String get periodExtendTitle => 'تمديد الدورة المالية';

  @override
  String get periodExtendedDone => 'تم تمديد الدورة بنجاح';

  @override
  String get periodHistoryTitle => 'سجل الدورات المالية';

  @override
  String get periodIncome => 'الدخل';

  @override
  String get periodMonthlyBudget => 'الميزانية / المرتب الشهري';

  @override
  String get periodName => 'اسم الدورة';

  @override
  String get periodNet => 'صافي الدورة';

  @override
  String get periodNotes => 'ملاحظات (اختياري)';

  @override
  String get periodOpenEnded => 'بدون نهاية محددة';

  @override
  String get periodOpeningBalance => 'رصيد البداية';

  @override
  String get periodOpeningBalanceUpdated => 'تم تحديث رصيد البداية';

  @override
  String get periodRemainingBudget => 'المتبقي من الميزانية';

  @override
  String get periodRenameTitle => 'تعديل اسم الدورة';

  @override
  String get periodRenamed => 'تم تعديل اسم الدورة';

  @override
  String get periodSavings => 'الادخار';

  @override
  String get periodScheduledEndDate => 'تاريخ النهاية المجدول';

  @override
  String get periodStartDate => 'تاريخ البداية';

  @override
  String get periodTransactionCount => 'عدد المعاملات';

  @override
  String get periodUpdateDefaultSalary => 'حفظ كمرتب شهري افتراضي';

  @override
  String get periodsEmptyBody => 'لا توجد دورات مالية بعد. ابدأ دورتك الأولى.';

  @override
  String get periodsEmptyTitle => 'لا توجد دورات مالية';

  @override
  String get periodsTitle => 'الدورات المالية';

  @override
  String get projectAddExpense => 'إضافة مصروف';

  @override
  String get projectAddPayment => 'إضافة دفعة';

  @override
  String get projectAvailableBox => 'المتبقي في صندوق المشروع';

  @override
  String get projectClientHint => 'اسم العميل أو الجهة المتعاقدة';

  @override
  String get projectClientLabel => 'اسم العميل / الجهة (اختياري)';

  @override
  String projectClientOverCollected(Object extra) {
    return 'زيادة عن القيمة المتفق عليها بـ $extra';
  }

  @override
  String get projectClientPaidFull => 'تم التحصيل بالكامل';

  @override
  String get projectClientProgress => 'تحصيل المشروع';

  @override
  String projectClientRemaining(Object amount) {
    return 'المتبقي عند العميل: $amount';
  }

  @override
  String get projectCloseAction => 'إغلاق المشروع';

  @override
  String get projectCloseConfirm => 'تأكيد إغلاق المشروع';

  @override
  String get projectCloseModeArchiveOnly => 'إغلاق بدون تحويل (أرشفة فقط)';

  @override
  String get projectCloseModeMonthly => 'تحويل الكل للدورة الشهرية الحالية';

  @override
  String get projectCloseModeSavings => 'تحويل الكل للادخار التراكمي';

  @override
  String get projectCloseModeSplit => 'تقسيم بين الشهر والادخار';

  @override
  String get projectCloseSettlementNone =>
      'لا يوجد رصيد متبقٍ للتسوية. سيتم نقل المشروع إلى أرشيف المشاريع المغلقة.';

  @override
  String get projectCloseSettlementTitle => 'تسوية الرصيد المتبقي في الصندوق';

  @override
  String get projectCloseSplitMismatch =>
      'مجموع الشهر والادخار لا يمكن أن يتجاوز الرصيد المتبقي في المشروع.';

  @override
  String get projectCloseSplitMonthly => 'مبلغ للدورة الشهرية';

  @override
  String get projectCloseSplitSavings => 'مبلغ للادخار التراكمي';

  @override
  String get projectCloseTitle => 'إغلاق المشروع';

  @override
  String get projectCloseUnpaidTeamWarning =>
      'تنبيه: ما زال هناك مستحقات متبقية لبعض أعضاء الفريق:';

  @override
  String get projectClosedDone => 'تم إغلاق المشروع وأرشفته بنجاح';

  @override
  String projectClosedOn(Object date) {
    return 'أُغلق في $date';
  }

  @override
  String get projectClosedReadOnlyNote =>
      'هذا المشروع مغلق ومحفوظ في الأرشيف للقراءة فقط.';

  @override
  String projectCollectedOf(Object collected, Object target) {
    return 'تم تحصيل $collected من $target';
  }

  @override
  String projectDaysRunning(Object count) {
    return 'شغال منذ $count يوم';
  }

  @override
  String get projectDeleteBody =>
      'سيتم حذف هذا المشروع وأعضاء الفريق وكل حركاته نهائيًا. أي تحويلات سابقة لدورتك الشهرية ستبقى محفوظة في معاملاتك الشهرية.';

  @override
  String get projectDeleteTitle => 'حذف المشروع؟';

  @override
  String get projectDeleted => 'تم حذف المشروع';

  @override
  String get projectEndDate => 'تاريخ الإغلاق';

  @override
  String get projectEntryAmount => 'المبلغ';

  @override
  String get projectEntryDeleteBody => 'سيتم حذف هذه الحركة نهائيًا.';

  @override
  String get projectEntryDeleteLinkedBody =>
      'سيتم حذف هذه الحركة وحذف معاملة الدخل المرتبطة بها في دورتك الشهرية نهائيًا.';

  @override
  String get projectEntryDeleteTitle => 'حذف الحركة؟';

  @override
  String get projectEntryDeleted => 'تم حذف الحركة';

  @override
  String get projectEntryExpense => 'مصروف مشروع';

  @override
  String get projectEntryMember => 'عضو الفريق';

  @override
  String get projectEntryMemberPayout => 'تحويل لفريق العمل';

  @override
  String get projectEntryPayment => 'دفعة مستلمة';

  @override
  String get projectEntrySaved => 'تم تسجيل الحركة';

  @override
  String get projectEntryTitle => 'العنوان / الوصف';

  @override
  String get projectEntryTitleHintExpense =>
      'مثال: سيرفر، دومين، خامات، اشتراك أداة...';

  @override
  String get projectEntryTitleHintPayment =>
      'مثال: دفعة مقدم، دفعة ثانية، تسليم نهائي...';

  @override
  String get projectEntryTitleHintPayout => 'مثال: دفعة أولى، باقي الحساب...';

  @override
  String get projectEntryTransferMonthly => 'تحويل للدورة الشهرية';

  @override
  String get projectEntryTransferSavings => 'تحويل للادخار التراكمي';

  @override
  String projectEntryUseRemaining(Object amount) {
    return 'استخدام المتبقي ($amount)';
  }

  @override
  String get projectExpenses => 'مصاريف المشروع';

  @override
  String get projectFilterAll => 'الكل';

  @override
  String get projectFilterExpense => 'مصاريف';

  @override
  String get projectFilterIncome => 'دفعات';

  @override
  String get projectFilterTeam => 'الفريق';

  @override
  String get projectFilterTransfers => 'تحويلاتك';

  @override
  String get projectIncome => 'الدفعات المستلمة';

  @override
  String get projectLedgerEmpty => 'لا توجد حركات في هذا المشروع بعد.';

  @override
  String get projectLedgerSection => 'سجل حركات المشروع';

  @override
  String get projectMemberAgreed => 'المبلغ المتفق عليه (اختياري)';

  @override
  String get projectMemberAgreedHelper =>
      'اختياري — اكتب المبلغ المتفق عليه لمتابعة المدفوع والمتبقي له.';

  @override
  String get projectMemberDeleteBody =>
      'سيتم حذف هذا الشخص من قائمة الفريق، بينما تبقى التحويلات السابقة له محفوظة في سجل المشروع.';

  @override
  String get projectMemberDeleteTitle => 'حذف عضو الفريق؟';

  @override
  String get projectMemberDeleted => 'تم حذف عضو الفريق';

  @override
  String get projectMemberFullyPaid => 'تم السداد بالكامل';

  @override
  String get projectMemberName => 'اسم الشخص';

  @override
  String get projectMemberNameHint => 'مثال: أحمد، محمد...';

  @override
  String projectMemberOverpaid(Object amount) {
    return 'زيادة بمبلغ $amount';
  }

  @override
  String get projectMemberPaid => 'استلم';

  @override
  String get projectMemberPayoutAction => 'تحويل';

  @override
  String get projectMemberRemaining => 'باقي له';

  @override
  String get projectMemberRole => 'الدور / التخصص (اختياري)';

  @override
  String get projectMemberRoleHint => 'مثال: مصمم، مبرمج، مساعد...';

  @override
  String get projectMemberSaved => 'تم حفظ عضو الفريق';

  @override
  String get projectNameHint => 'مثال: تطبيق متجر، تصميم موقع، تشطيب شقة...';

  @override
  String get projectNameLabel => 'اسم المشروع';

  @override
  String get projectNetProfit => 'صافي ربحك الإجمالي';

  @override
  String get projectNotesLabel => 'ملاحظات (اختياري)';

  @override
  String get projectSaved => 'تم حفظ المشروع';

  @override
  String get projectStartDate => 'تاريخ البداية';

  @override
  String projectStartedOn(Object date) {
    return 'بدأ في $date';
  }

  @override
  String get projectStatusActive => 'نشط';

  @override
  String get projectStatusClosed => 'مغلق';

  @override
  String projectTargetBelowCollectedWarning(Object collected, Object extra) {
    return 'تنبيه: القيمة الجديدة أقل من المُحصَّل فعلًا ($collected) بمقدار $extra.';
  }

  @override
  String get projectTargetClearAction => 'إزالة القيمة';

  @override
  String get projectTargetCleared => 'تمت إزالة إجمالي قيمة المشروع';

  @override
  String get projectTargetCollectedSoFar => 'المُحصَّل حتى الآن';

  @override
  String get projectTargetCurrent => 'الإجمالي الحالي';

  @override
  String get projectTargetDecreaseAmountLabel => 'مبلغ الخصم';

  @override
  String get projectTargetDecreaseExceedsCurrent =>
      'مبلغ الخصم يجب أن يكون أقل من الإجمالي الحالي.';

  @override
  String get projectTargetEditTitle => 'تعديل إجمالي قيمة المشروع';

  @override
  String get projectTargetHelper =>
      'اختياري — اكتب المبلغ الإجمالي المتفق عليه لمتابعة ما تم تحصيله والمتبقي عند العميل.';

  @override
  String get projectTargetHint => 'اتركه فارغًا إن لم تكن محددة';

  @override
  String get projectTargetIncreaseAmountLabel => 'مبلغ الزيادة';

  @override
  String get projectTargetLabel => 'إجمالي قيمة المشروع المتفق عليها (اختياري)';

  @override
  String get projectTargetModeDecrease => 'خصم';

  @override
  String get projectTargetModeDirect => 'مباشر';

  @override
  String get projectTargetModeIncrease => 'زيادة';

  @override
  String get projectTargetNewAmountLabel => 'إجمالي قيمة المشروع';

  @override
  String get projectTargetPreviewNewRemaining => 'المتبقي الجديد عند العميل';

  @override
  String get projectTargetPreviewNewTotal => 'الإجمالي الجديد';

  @override
  String get projectTargetSetAction => 'تحديد القيمة';

  @override
  String get projectTargetSetPrompt => 'تابع نسبة التحصيل والمتبقي عند العميل';

  @override
  String get projectTargetSetTitle => 'تحديد إجمالي قيمة المشروع';

  @override
  String get projectTargetUpdated => 'تم تحديث إجمالي قيمة المشروع';

  @override
  String get projectTeamAdd => 'إضافة عضو';

  @override
  String get projectTeamEdit => 'تعديل عضو';

  @override
  String get projectTeamEmpty =>
      'شغال معاك حد في المشروع؟ أضف أعضاء الفريق لمتابعة مستحقاتهم والتحويلات ليهم.';

  @override
  String get projectTeamPaid => 'المدفوع للفريق';

  @override
  String get projectTeamSection => 'الفريق والشركاء';

  @override
  String get projectTransferAll => 'تحويل الكل';

  @override
  String projectTransferAvailable(Object amount) {
    return 'المتبقي في الصندوق: $amount';
  }

  @override
  String get projectTransferCategoryName => 'المشاريع';

  @override
  String projectTransferDefaultTitle(Object name) {
    return 'تحويل من مشروع: $name';
  }

  @override
  String get projectTransferDestination => 'وجهة التحويل';

  @override
  String get projectTransferDone => 'تم التحويل بنجاح';

  @override
  String get projectTransferFunds => 'تحويل لنفسك';

  @override
  String get projectTransferNoFunds =>
      'لا يوجد رصيد متاح حاليًا في صندوق المشروع للتحويل.';

  @override
  String get projectTransferTitle => 'تحويل من صندوق المشروع';

  @override
  String get projectTransferToMonthly => 'الدورة الشهرية الحالية';

  @override
  String get projectTransferToMonthlyHint =>
      'يُضاف كدخل في رصيدك المتاح للشهر الحالي.';

  @override
  String get projectTransferToSavings => 'الادخار التراكمي';

  @override
  String get projectTransferToSavingsHint =>
      'يُضاف مباشرة للادخار التراكمي بدون التأثير على مصروف الشهر.';

  @override
  String get projectTransferredOut => 'المحول لنفسك';

  @override
  String get projectsActiveBalanceTotal => 'إجمالي الرصيد في المشاريع النشطة';

  @override
  String projectsActiveCount(Object count) {
    return '$count نشط';
  }

  @override
  String get projectsActiveTab => 'النشطة';

  @override
  String get projectsAddTitle => 'مشروع جديد';

  @override
  String get projectsClientRemainingTotal => 'متبقي عند العملاء';

  @override
  String get projectsClosedTab => 'المغلقة';

  @override
  String get projectsEditTitle => 'تعديل المشروع';

  @override
  String get projectsEmptyBody =>
      'أنشئ مشروعًا مفتوح المدة لمتابعة الدفعات ومصاريف الشغل وتحويلات الفريق والتحويل لرصيدك الشخصي.';

  @override
  String get projectsEmptyTitle => 'لا توجد مشاريع بعد';

  @override
  String get projectsIsolatedNote => 'معزول عن رصيد الرئيسية حتى تقوم بالتحويل';

  @override
  String get projectsNoActiveBody =>
      'أضف مشروعًا جديدًا لمتابعة دفعاته ومصاريفه وحصص الشركاء بشكل مستقل عن دورتك الشهرية.';

  @override
  String get projectsNoActiveTitle => 'لا توجد مشاريع نشطة';

  @override
  String get projectsNoClosedBody =>
      'ستظهر المشاريع المنتهية هنا كأرشيف للقراءة فقط.';

  @override
  String get projectsNoClosedTitle => 'لا توجد مشاريع مغلقة بعد';

  @override
  String get projectsSwitchProject => 'تبديل المشروع';

  @override
  String get projectsSwitcherTitle => 'اختر مشروعًا';

  @override
  String get projectsTeamRemainingTotal => 'متبقي للفريق';

  @override
  String get projectsTitle => 'المشاريع';

  @override
  String get quickEntryDescriptionHint => 'وصف قصير (اختياري)';

  @override
  String get recurringActive => 'نشط';

  @override
  String recurringActiveCount(Object count) {
    return '$count نشطة';
  }

  @override
  String get recurringAddTitle => 'معاملة متكررة جديدة';

  @override
  String get recurringAmount => 'المبلغ';

  @override
  String get recurringCategory => 'التصنيف';

  @override
  String get recurringDeleteBody =>
      'سيتم حذف هذه المعاملة المتكررة. المعاملات التي تم إنشاؤها ستبقى.';

  @override
  String get recurringDeleteTitle => 'حذف المعاملة المتكررة؟';

  @override
  String get recurringDeleted => 'تم حذف المعاملة المتكررة';

  @override
  String get recurringDueToday => 'اليوم';

  @override
  String get recurringDueTomorrow => 'غدًا';

  @override
  String get recurringEditTitle => 'تعديل معاملة متكررة';

  @override
  String get recurringEmptyBody =>
      'أضف الإيجار أو الاشتراكات أو الراتب ليُسجَّل تلقائيًا عند استحقاقه.';

  @override
  String get recurringEmptyTitle => 'لا توجد معاملات متكررة بعد';

  @override
  String get recurringEndDate => 'تاريخ النهاية (اختياري)';

  @override
  String get recurringEndDateNone => 'بدون تاريخ نهاية';

  @override
  String get recurringFrequency => 'التكرار';

  @override
  String get recurringFrequencyDaily => 'يومي';

  @override
  String get recurringFrequencyMonthly => 'شهري';

  @override
  String get recurringFrequencyWeekly => 'أسبوعي';

  @override
  String get recurringFrequencyYearly => 'سنوي';

  @override
  String recurringGenerated(Object count) {
    return 'تم إنشاء $count من المعاملات';
  }

  @override
  String get recurringMonthlyEstimate => 'التقدير الشهري';

  @override
  String get recurringNeverGenerated => 'لم يُنشأ بعد';

  @override
  String get recurringNextDue => 'الاستحقاق التالي';

  @override
  String get recurringNoDue => 'لا يوجد تاريخ قادم';

  @override
  String get recurringPausedBadge => 'متوقفة';

  @override
  String get recurringPaymentMethod => 'طريقة الدفع';

  @override
  String get recurringQuickTemplatesTitle => 'ابدأ بسرعة';

  @override
  String get recurringSaveButton => 'حفظ المعاملة المتكررة';

  @override
  String get recurringSaved => 'تم حفظ المعاملة المتكررة';

  @override
  String get recurringScheduleDetails => 'الجدولة وطريقة الدفع';

  @override
  String get recurringStartDate => 'تاريخ البداية';

  @override
  String get recurringStartNextMonth => 'أول الشهر القادم';

  @override
  String get recurringStartToday => 'اليوم';

  @override
  String get recurringStartsToday => 'تبدأ اليوم';

  @override
  String get recurringTemplateGym => 'الجيم';

  @override
  String get recurringTemplateInternet => 'الإنترنت';

  @override
  String get recurringTemplateRent => 'إيجار';

  @override
  String get recurringTemplateSalary => 'الراتب';

  @override
  String get recurringTemplateSubscription => 'اشتراك';

  @override
  String get recurringTitle => 'المعاملات المتكررة';

  @override
  String get recurringTitleField => 'العنوان';

  @override
  String get recurringType => 'النوع';

  @override
  String get resetClosingEndDate => 'تاريخ إغلاق الدورة الحالية';

  @override
  String get resetConfirm => 'تأكيد التصفير';

  @override
  String get resetDone => 'تم إغلاق الدورة وبدء دورة جديدة';

  @override
  String resetFinalConfirmBody(Object closingDate, Object nextStartDate) {
    return 'سيتم إغلاق الدورة الحالية في $closingDate وبدء الدورة الجديدة في $nextStartDate. ستُحفظ جميع المعاملات السابقة والادخار التراكمي.';
  }

  @override
  String get resetFinalConfirmTitle => 'تأكيد إغلاق الدورة؟';

  @override
  String get resetImpactAccumulatedSavings => 'الادخار التراكمي (محفوظ)';

  @override
  String get resetImpactAvailableAfter => 'الرصيد المتاح الجديد';

  @override
  String get resetImpactNewBudget => 'ميزانية الدورة الجديدة';

  @override
  String get resetImpactNewNet => 'صافي الدورة الجديدة';

  @override
  String get resetImpactNewOpening => 'رصيد بداية الدورة الجديدة';

  @override
  String get resetImpactNextStartDate => 'تاريخ بداية الدورة الجديدة';

  @override
  String get resetImpactPeriodSavings => 'ادخار الدورة الحالية';

  @override
  String get resetImpactPreviousClosing => 'رصيد نهاية الدورة الحالية';

  @override
  String get resetImpactPreviousEnd => 'تاريخ إغلاق الدورة الحالية';

  @override
  String get resetImpactTitle => 'تأثير التصفير';

  @override
  String get resetImpactTotalFundsAfter => 'إجمالي الأموال بعد التصفير';

  @override
  String get resetImpactTotalUnchanged => 'الرصيد الإجمالي لا يتغير';

  @override
  String get resetNewEndDate => 'تاريخ نهاية الدورة الجديدة (اختياري)';

  @override
  String get resetNewPeriodBudget => 'ميزانية / مرتب الدورة الجديدة';

  @override
  String get resetNewPeriodOpeningBalance => 'رصيد بداية الدورة الجديدة';

  @override
  String get resetNewStartDate => 'تاريخ بداية الدورة الجديدة';

  @override
  String get resetOpeningAdjustment => 'تعديل افتتاحي (اختياري)';

  @override
  String get resetPeriodBody =>
      'سيتم إغلاق الدورة الحالية وبدء دورة جديدة. لن تُحذف أي معاملة ولن يتغير رصيدك الإجمالي.';

  @override
  String get resetPeriodTitle => 'تصفير الدورة المالية';

  @override
  String get resetStepCloseCurrent => '1. إغلاق الدورة الحالية';

  @override
  String get resetStepNewPeriod => '2. إعداد الدورة الجديدة';

  @override
  String get resetStepReview => '3. مراجعة وتأكيد';

  @override
  String resetSuccessArchived(Object periodName) {
    return 'تم إغلاق وأرشفة «$periodName» بنجاح وحفظ كل معاملاتها ومدخراتها.';
  }

  @override
  String get resetSuccessCta => 'ابدأ في الدورة الجديدة';

  @override
  String get resetSuccessDuration => 'المدة';

  @override
  String get resetSuccessTitle => 'بدأت دورتك الجديدة';

  @override
  String get resetUpdateDefaultOpeningBalance =>
      'تحديث رصيد البداية الافتراضي أيضًا';

  @override
  String get resetUpdateDefaultSalary => 'تحديث المرتب الشهري الافتراضي أيضًا';

  @override
  String get savingsAddTitle => 'هدف ادخار جديد';

  @override
  String get savingsAmount => 'المبلغ';

  @override
  String get savingsCompleted => 'مكتمل';

  @override
  String get savingsDeleteBody => 'سيتم حذف هذا الهدف وسجله.';

  @override
  String get savingsDeleteTitle => 'حذف هدف الادخار؟';

  @override
  String get savingsDeposit => 'أضف مبلغًا';

  @override
  String get savingsDepositTitle => 'إضافة مبلغ إلى الهدف';

  @override
  String get savingsEditTitle => 'تعديل هدف الادخار';

  @override
  String get savingsEmptyBody =>
      'أنشئ هدفًا لتخصيص مال لشيء تريده. الادخار ليس مصروفًا — رصيدك الإجمالي لا يتغير.';

  @override
  String get savingsEmptyTitle => 'لا توجد أهداف ادخار بعد';

  @override
  String get savingsGoalDeleted => 'تم حذف هدف الادخار';

  @override
  String get savingsGoalSaved => 'تم حفظ هدف الادخار';

  @override
  String get savingsInfoBody =>
      'المال الذي تنقله إلى هدف يُخصَّص من رصيدك. لا يُحتسب مصروفًا، ورصيدك الإجمالي لا يتغير.';

  @override
  String get savingsMovementDeposit => 'إيداع';

  @override
  String get savingsMovementWithdraw => 'سحب';

  @override
  String get savingsMovementsEmpty => 'لا توجد إيداعات أو سحوبات بعد.';

  @override
  String get savingsMovementsTitle => 'السجل';

  @override
  String get savingsName => 'اسم الهدف';

  @override
  String get savingsNote => 'ملاحظة (اختيارية)';

  @override
  String get savingsRemaining => 'المتبقي';

  @override
  String get savingsSaved => 'تم توفيره';

  @override
  String get savingsTarget => 'المبلغ المستهدف';

  @override
  String get savingsTargetDate => 'التاريخ المستهدف (اختياري)';

  @override
  String get savingsTargetDateNone => 'بدون تاريخ مستهدف';

  @override
  String get savingsTitle => 'أهداف الادخار';

  @override
  String get savingsTotalSaved => 'إجمالي المدخر';

  @override
  String get savingsWithdraw => 'اسحب';

  @override
  String get savingsWithdrawTitle => 'سحب مبلغ من الهدف';

  @override
  String get settingsBiometricEnabled => 'تم تفعيل قفل التطبيق';

  @override
  String get settingsBiometricLock => 'قفل التطبيق بالبصمة';

  @override
  String get settingsBiometricLockBody =>
      'اطلب التحقق من الهوية عند كل فتح للتطبيق.';

  @override
  String get settingsBiometricUnavailable =>
      'لا توجد بصمة أو قفل جهاز متاح على هذا الجهاز.';

  @override
  String get settingsCategories => 'التصنيفات';

  @override
  String settingsCategoriesSummary(Object expenseCount, Object incomeCount) {
    return '$expenseCount مصروف · $incomeCount دخل';
  }

  @override
  String get settingsCurrency => 'العملة';

  @override
  String get settingsDataManagement => 'إدارة البيانات';

  @override
  String get settingsDefaultMonthlySalary =>
      'المرتب / الميزانية الشهرية الافتراضية';

  @override
  String get settingsDefaultMonthlySalaryBody =>
      'الميزانية المقترحة للدورات الجديدة والتلقائية. تعديلها لا يغيّر الدورات النشطة أو المؤرشفة.';

  @override
  String get settingsDefaultMonthlySalaryEditTitle => 'المرتب الشهري الافتراضي';

  @override
  String get settingsDefaultMonthlySalarySaved =>
      'تم حفظ المرتب الشهري الافتراضي';

  @override
  String get settingsDefaultOpeningBalance => 'رصيد البداية الافتراضي';

  @override
  String get settingsDefaultOpeningBalanceBody =>
      'رصيد البداية للدورات الجديدة والتلقائية. تعديله لا يغيّر الدورات المؤرشفة.';

  @override
  String get settingsDefaultOpeningBalanceSaved =>
      'تم حفظ رصيد البداية الافتراضي';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get settingsManagement => 'الإدارة والتنظيم';

  @override
  String get settingsMonthlyBudgetSection => 'المرتب والميزانية الشهرية';

  @override
  String get settingsPaymentMethods => 'طرق الدفع';

  @override
  String get settingsRecurring => 'المعاملات المتكررة';

  @override
  String get settingsSavingsGoals => 'أهداف الادخار';

  @override
  String get settingsSecurity => 'الأمان';

  @override
  String get settingsTheme => 'المظهر';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get startFirstPeriodBody =>
      'حدد تاريخ بداية دورتك المالية الأولى ورصيد البداية. يمكنك بدء دورة جديدة في أي تاريخ لاحقًا.';

  @override
  String get startFirstPeriodTitle => 'ابدأ دورتك المالية الأولى';

  @override
  String get statisticsAverageDaily => 'متوسط الإنفاق اليومي';

  @override
  String statisticsAverageDailyDays(int days) {
    return 'خلال $days يوم';
  }

  @override
  String get statisticsCompareTitle => 'مقارنة بالدورة السابقة';

  @override
  String get statisticsDaily => 'يومي';

  @override
  String get statisticsEmptyBody =>
      'ستظهر الرسوم البيانية والتقارير هنا بعد إضافة معاملات.';

  @override
  String get statisticsEmptyTitle => 'لا توجد بيانات للتحليل بعد';

  @override
  String get statisticsIncomeVsExpense => 'الدخل مقابل المصروفات';

  @override
  String get statisticsMonthly => 'شهري';

  @override
  String get statisticsNoPrevious => 'لا توجد دورة سابقة للمقارنة.';

  @override
  String get statisticsNoSavings => 'لا توجد أهداف ادخار بعد.';

  @override
  String get statisticsNoTransactions => 'لا توجد معاملات في هذه الدورة.';

  @override
  String get statisticsTitle => 'الإحصائيات';

  @override
  String get statisticsTopCategories => 'أعلى التصنيفات إنفاقًا';

  @override
  String get statisticsTotalSavings => 'إجمالي الادخار';

  @override
  String get statisticsWeekly => 'أسبوعي';

  @override
  String get statisticsYearly => 'سنوي';

  @override
  String get suggestedCatBills => 'الفواتير';

  @override
  String get suggestedCatBonuses => 'المكافآت';

  @override
  String get suggestedCatCashback => 'استرداد';

  @override
  String get suggestedCatCoffee => 'القهوة والمشروبات';

  @override
  String get suggestedCatEducation => 'التعليم';

  @override
  String get suggestedCatEmergencyFund => 'صندوق الطوارئ';

  @override
  String get suggestedCatEntertainment => 'الترفيه';

  @override
  String get suggestedCatExtraIncome => 'دخل إضافي';

  @override
  String get suggestedCatFood => 'الطعام';

  @override
  String get suggestedCatFreelance => 'العمل الحر';

  @override
  String get suggestedCatGifts => 'الهدايا';

  @override
  String get suggestedCatGroceries => 'البقالة';

  @override
  String get suggestedCatHealth => 'الصحة';

  @override
  String get suggestedCatHousing => 'السكن';

  @override
  String get suggestedCatInvestment => 'الاستثمار';

  @override
  String get suggestedCatInvestments => 'استثمارات';

  @override
  String get suggestedCatMonthlySavings => 'ادخار شهري';

  @override
  String get suggestedCatOther => 'أخرى';

  @override
  String get suggestedCatRental => 'الإيجار';

  @override
  String get suggestedCatSalary => 'الراتب';

  @override
  String get suggestedCatSales => 'المبيعات';

  @override
  String get suggestedCatShopping => 'التسوق';

  @override
  String get suggestedCatSubscriptions => 'الاشتراكات';

  @override
  String get suggestedCatTransport => 'المواصلات';

  @override
  String get suggestedCatTravelSavings => 'السفر';

  @override
  String get suggestionActionDailySpending => 'تفاصيل الصرف اليومي';

  @override
  String get suggestionActionManageCycle => 'إدارة الدورة';

  @override
  String get suggestionActionOpenSavings => 'أهداف الادخار';

  @override
  String get suggestionActionReviewRecurring => 'مراجعة الاشتراكات';

  @override
  String get suggestionActionViewCategory => 'عرض معاملات التصنيف';

  @override
  String get suggestionActionViewStats => 'عرض الإحصائيات';

  @override
  String suggestionBurnRateBody(int days, String safeLimit) {
    return 'بالمعدل الحالي قد ينفد رصيدك خلال $days يوم قبل نهاية الدورة. الالتزام بحد يومي $safeLimit يساعدك على إكمال الشهر بأمان.';
  }

  @override
  String get suggestionBurnRateTitle => 'تحذير من سرعة نفاد الرصيد';

  @override
  String suggestionCycleEndingBody(String periodName, String balanceAmount) {
    return 'دورة «$periodName» تقترب من نهايتها برصيد متاح $balanceAmount. يمكنك تمديدها أو إغلاقها وبدء دورة جديدة.';
  }

  @override
  String suggestionCycleEndingTitle(int days) {
    return 'الدورة تنتهي خلال $days يوم';
  }

  @override
  String suggestionDailyHealthyBody(String avgAmount, String surplusAmount) {
    return 'متوسط صرفك اليومي $avgAmount أقل من حدك الآمن، مما يبشّر بفائض متوقع $surplusAmount بنهاية الدورة.';
  }

  @override
  String get suggestionDailyHealthyTitle => 'وتيرة صرفك ممتازة';

  @override
  String suggestionDailyOverBody(String overAmount, String limitAmount) {
    return 'صرفك اليوم أعلى من الحد اليومي المقترح ($limitAmount) بمقدار $overAmount. حاول تخفيف مصاريف الغد لتعويض الفارق.';
  }

  @override
  String get suggestionDailyOverTitle => 'تجاوزت الحد اليومي اليوم';

  @override
  String suggestionDeficitChip(String amount) {
    return 'عجز متوقع $amount';
  }

  @override
  String suggestionDropBody(String periodName, String deltaDaily) {
    return 'ممتاز! خفّضت معدل صرفك اليومي بمقدار $deltaDaily مقارنة بـ «$periodName».';
  }

  @override
  String suggestionDropTitle(int percent) {
    return 'توفير رائع بنسبة $percent%';
  }

  @override
  String suggestionOnboardingSavingsBody(String suggestedAmount) {
    return 'رصيدك المتاح يسمح بتخصيص $suggestedAmount كبداية ممتازة لصندوق طوارئ أو هدف شخصي.';
  }

  @override
  String get suggestionOnboardingSavingsTitle => 'ابدأ أول هدف ادخار لك';

  @override
  String get suggestionOnboardingTrackingBody =>
      'بمجرد تسجيل معاملتين مصروف على الأقل في الدورة الحالية، سيبدأ التطبيق بتحليل وتيرتك واقتراح فرص توفير مخصصة لك.';

  @override
  String get suggestionOnboardingTrackingTitle =>
      'أضف بضع معاملات لتفعيل التحليل';

  @override
  String suggestionRecurringLoadBody(String monthlyTotal, int percent) {
    return 'المعاملات المتكررة تقدّر بـ $monthlyTotal شهريًا ($percent% من رصيد ودخل الدورة). راجع اشتراكاتك الدورية لإلغاء غير الضروري.';
  }

  @override
  String get suggestionRecurringLoadTitle => 'التزامات متكررة مرتفعة';

  @override
  String suggestionSpikeBody(String periodName, String deltaDaily) {
    return 'معدل صرفك اليومي أعلى بـ $deltaDaily يوميًا مقارنة بـ «$periodName». راجع الإحصائيات لمعرفة التصنيف المسبب للزيادة.';
  }

  @override
  String suggestionSpikeTitle(int percent) {
    return 'زيادة في الصرف بنسبة $percent%';
  }

  @override
  String suggestionSurplusChip(String amount) {
    return 'فائض متوقع $amount';
  }

  @override
  String suggestionSurplusSavingsBody(
      String suggestedAmount, String goalName, String remainingAmount) {
    return 'لديك فائض متاح يسمح بتحويل $suggestedAmount لهدف «$goalName» (المتبقي لإكماله $remainingAmount).';
  }

  @override
  String suggestionSurplusSavingsTitle(String goalName) {
    return 'فرصة لدعم هدف «$goalName»';
  }

  @override
  String suggestionTopCategoryBody(
      String category, int percent, String totalAmount, String savingAmount) {
    return 'تصنيف «$category» يستهلك $percent% من مصاريفك ($totalAmount). تقليله بنسبة 15% فقط يوفّر لك نحو $savingAmount هذه الدورة.';
  }

  @override
  String suggestionTopCategoryTitle(String category) {
    return 'تركّز عالٍ في «$category»';
  }

  @override
  String get suggestionsAllClearBody =>
      'لقد راجعت كل الاقتراحات الحالية لهذه الدورة.';

  @override
  String get suggestionsAllClearTitle => 'كل شيء على ما يرام';

  @override
  String get suggestionsDismissTooltip => 'إخفاء الاقتراح';

  @override
  String get suggestionsEmptyTopicBody =>
      'جرّب اختيار قسم آخر أو عرض جميع الاقتراحات.';

  @override
  String get suggestionsEmptyTopicTitle => 'لا توجد اقتراحات في هذا القسم';

  @override
  String get suggestionsHealthAttentionBody =>
      'مصاريفك تتجاوز الحد الآمن للدورة — يُنصح بتقليل الصرف غير الضروري الآن.';

  @override
  String get suggestionsHealthAttentionTitle => 'تنبيه على وتيرة الصرف';

  @override
  String get suggestionsHealthCautionBody =>
      'معدل الصرف مرتفع قليلًا — راجع التوصيات التالية لضبط الميزانية.';

  @override
  String get suggestionsHealthCautionTitle => 'يحتاج بعض الانتباه';

  @override
  String get suggestionsHealthExcellentBody =>
      'معدل صرفك متوازن ومضبوط — استمر على هذا النسق.';

  @override
  String get suggestionsHealthExcellentTitle => 'أداء مالي ممتاز';

  @override
  String get suggestionsHealthGettingStartedBody =>
      'سجّل مصروفاتك اليومية ليحلّل التطبيق عاداتك ويقترح فرص توفير عملية.';

  @override
  String get suggestionsHealthGettingStartedTitle => 'مساعدك المالي الذكي';

  @override
  String get suggestionsHealthGoodBody =>
      'أداؤك مستقر مع فرص بسيطة لتحسين التوفير هذا الشهر.';

  @override
  String get suggestionsHealthGoodTitle => 'وضعك المالي جيد';

  @override
  String get suggestionsOfflinePrivacyNote =>
      'تحليل ذكي محلي بالكامل على جهازك بدون إنترنت';

  @override
  String get suggestionsPotentialSavingLabel => 'فرصة توفير مقترحة';

  @override
  String get suggestionsPriorityHigh => 'تنبيه مهم';

  @override
  String get suggestionsPriorityInfo => 'بداية ذكية';

  @override
  String get suggestionsPriorityMedium => 'فرصة تحسين';

  @override
  String get suggestionsPriorityPositive => 'فرصة وأداء رائع';

  @override
  String get suggestionsProjectedEndLabel => 'الرصيد المتوقع بنهاية الدورة';

  @override
  String get suggestionsRefreshTooltip => 'تحديث التحليل';

  @override
  String get suggestionsRestoreAll => 'استعادة الكل';

  @override
  String suggestionsRestoreDismissed(int count) {
    return 'استعادة الاقتراحات المخفية ($count)';
  }

  @override
  String get suggestionsTitle => 'اقتراحات ذكية';

  @override
  String get suggestionsTopicPlanning => 'التخطيط';

  @override
  String get suggestionsTopicSaving => 'الادخار';

  @override
  String get suggestionsTopicSpending => 'الصرف';

  @override
  String get themeDark => 'داكن';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeSystem => 'حسب النظام';

  @override
  String get timePickerAm => 'ص';

  @override
  String get timePickerClear => 'بدون وقت';

  @override
  String get timePickerHour => 'الساعة';

  @override
  String get timePickerMinute => 'الدقيقة';

  @override
  String get timePickerNow => 'الآن';

  @override
  String get timePickerPm => 'م';

  @override
  String get timePickerTitle => 'اختر الوقت';

  @override
  String get totalFunds => 'إجمالي الأموال';

  @override
  String get transactionAddCategory => 'تصنيف جديد';

  @override
  String get transactionAddSuggestedCategories => 'إضافة تصنيفات مقترحة';

  @override
  String get transactionAddTitle => 'إضافة معاملة';

  @override
  String get transactionAdditionalDetails => 'تفاصيل إضافية';

  @override
  String get transactionAllCategories => 'كل التصنيفات';

  @override
  String get transactionAmount => 'المبلغ';

  @override
  String get transactionCategory => 'التصنيف';

  @override
  String get transactionCategoryLongPressHint => 'اضغط مطولًا على تصنيف لحذفه';

  @override
  String get transactionDate => 'التاريخ';

  @override
  String transactionDeleteCategoryConfirm(Object name) {
    return 'هل تريد حذف تصنيف «$name»؟';
  }

  @override
  String get transactionDescription => 'الوصف (اختياري)';

  @override
  String get transactionDetailsTitle => 'تفاصيل المعاملة';

  @override
  String get transactionEditTitle => 'تعديل المعاملة';

  @override
  String get transactionFewerCategories => 'عرض أقل';

  @override
  String get transactionNoCategoriesForType =>
      'لا توجد تصنيفات متاحة بعد. أنشئ تصنيفًا أو اختر من المقترحات.';

  @override
  String get transactionNotes => 'ملاحظات (اختياري)';

  @override
  String get transactionOtherItemHint => 'مثال: صيانة، هدية، مصروف خاص...';

  @override
  String get transactionOtherItemLabel => 'اكتب اسم البند';

  @override
  String get transactionPaymentMethod => 'طريقة الدفع';

  @override
  String get transactionPaymentMethodNone => 'غير محددة';

  @override
  String get transactionSaveButton => 'حفظ المعاملة';

  @override
  String get transactionSavingsHint =>
      'يُحوَّل من رصيد الدورة المتاح إلى الادخار التراكمي (لا يُحتسب كمصروف).';

  @override
  String transactionSuggestedAddCount(Object count) {
    return 'إضافة المحدد ($count)';
  }

  @override
  String transactionSuggestedAdded(Object count) {
    return 'تمت إضافة $count تصنيف';
  }

  @override
  String get transactionSuggestedAlreadyExists => 'مضاف بالفعل';

  @override
  String get transactionSuggestedBody => 'اختر التصنيفات التي تريد إضافتها:';

  @override
  String get transactionSuggestedTitle => 'تصنيفات مقترحة';

  @override
  String get transactionTime => 'الوقت (اختياري)';

  @override
  String get transactionTimeNone => 'غير محدد';

  @override
  String get transactionTitleField => 'العنوان';

  @override
  String get transactionTitleOptionalHint =>
      'اختياري — يُستخدم اسم التصنيف تلقائيًا';

  @override
  String get transactionType => 'النوع';

  @override
  String get transactionUnknownCategory => 'تصنيف غير معروف';

  @override
  String get transactionsClearFilters => 'مسح الفلاتر';

  @override
  String get transactionsClosedPeriodWarning =>
      'هذا التاريخ داخل دورة مغلقة. ستُحفظ المعاملة في تلك الدورة وتبقى الدورة مغلقة.';

  @override
  String transactionsCountLabel(int count) {
    return '$count معاملة';
  }

  @override
  String get transactionsDeleteBody => 'سيتم حذف هذه المعاملة نهائيًا.';

  @override
  String get transactionsDeleteTitle => 'حذف المعاملة؟';

  @override
  String get transactionsDeleted => 'تم حذف المعاملة';

  @override
  String get transactionsEmptyBody =>
      'ستظهر المعاملات التي تضيفها هنا، مجمّعة حسب التاريخ.';

  @override
  String get transactionsEmptyTitle => 'لا توجد معاملات بعد';

  @override
  String get transactionsFilterAllPeriods => 'كل الدورات';

  @override
  String get transactionsFilterApply => 'تطبيق الفلاتر';

  @override
  String get transactionsFilterButton => 'تصفية';

  @override
  String get transactionsFilterCategory => 'التصنيف';

  @override
  String get transactionsFilterDateFrom => 'من';

  @override
  String get transactionsFilterDateRange => 'نطاق التاريخ';

  @override
  String get transactionsFilterDateTo => 'إلى';

  @override
  String get transactionsFilterExpense => 'مصروف';

  @override
  String get transactionsFilterIncome => 'دخل';

  @override
  String get transactionsFilterPaymentMethod => 'طريقة الدفع';

  @override
  String get transactionsFilterPeriod => 'الدورة المالية';

  @override
  String get transactionsFilterPickRange => 'اختر فترة مخصصة';

  @override
  String get transactionsFilterReset => 'إعادة ضبط';

  @override
  String get transactionsFilterSavings => 'ادخار';

  @override
  String get transactionsFilterSheetTitle => 'تصفية المعاملات';

  @override
  String get transactionsFilterType => 'النوع';

  @override
  String get transactionsNoPeriod => 'تحتاج إلى دورة مالية قبل إضافة معاملات.';

  @override
  String get transactionsNoResults => 'لا توجد معاملات مطابقة لهذه الفلاتر';

  @override
  String get transactionsQuickLast7Days => 'آخر 7 أيام';

  @override
  String get transactionsQuickThisPeriod => 'هذه الدورة';

  @override
  String get transactionsQuickToday => 'اليوم';

  @override
  String get transactionsSaved => 'تم حفظ المعاملة';

  @override
  String get transactionsSearchHint => 'ابحث بالعنوان أو الوصف';

  @override
  String get transactionsSort => 'الترتيب';

  @override
  String get transactionsSortAmountAsc => 'الأقل مبلغًا';

  @override
  String get transactionsSortAmountDesc => 'الأعلى مبلغًا';

  @override
  String get transactionsSortDateAsc => 'الأقدم أولًا';

  @override
  String get transactionsSortDateDesc => 'الأحدث أولًا';

  @override
  String get transactionsTitle => 'المعاملات';

  @override
  String get transactionsUpdated => 'تم تحديث المعاملة';
}
