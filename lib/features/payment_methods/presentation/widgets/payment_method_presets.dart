import 'package:amizan/l10n/app_localizations.dart';

import '../../../../domain/entities/payment_method.dart';

/// A curated 1-tap quick preset for adding common payment methods without
/// manual typing or picking the type manually.
class PaymentMethodPreset {
  const PaymentMethodPreset({required this.name, required this.type});

  final String name;
  final PaymentMethodType type;
}

/// Popular localized payment methods offered as 1-tap quick picks.
List<PaymentMethodPreset> popularPaymentMethodPresets(
  AppLocalizations l10n,
) => <PaymentMethodPreset>[
  PaymentMethodPreset(
    name: l10n.paymentMethodsTypeCash,
    type: PaymentMethodType.cash,
  ),
  PaymentMethodPreset(
    name: l10n.paymentPresetInstapay,
    type: PaymentMethodType.wallet,
  ),
  PaymentMethodPreset(
    name: l10n.paymentPresetVodafoneCash,
    type: PaymentMethodType.wallet,
  ),
  PaymentMethodPreset(
    name: l10n.paymentPresetBankTransfer,
    type: PaymentMethodType.bank,
  ),
  PaymentMethodPreset(
    name: l10n.paymentMethodsTypeCredit,
    type: PaymentMethodType.credit,
  ),
  PaymentMethodPreset(
    name: l10n.paymentMethodsTypeDebit,
    type: PaymentMethodType.debit,
  ),
  PaymentMethodPreset(
    name: l10n.paymentPresetMada,
    type: PaymentMethodType.debit,
  ),
  PaymentMethodPreset(
    name: l10n.paymentPresetApplePay,
    type: PaymentMethodType.wallet,
  ),
  PaymentMethodPreset(
    name: l10n.paymentPresetStcPay,
    type: PaymentMethodType.wallet,
  ),
];

/// Returns popular presets that do not already exist (case-insensitive) in
/// [existingMethods].
List<PaymentMethodPreset> availablePaymentMethodPresets(
  AppLocalizations l10n,
  List<PaymentMethod> existingMethods,
) {
  final existingNames = existingMethods
      .map((PaymentMethod m) => m.name.trim().toLowerCase())
      .toSet();
  return popularPaymentMethodPresets(l10n)
      .where(
        (PaymentMethodPreset p) =>
            !existingNames.contains(p.name.trim().toLowerCase()),
      )
      .toList();
}

/// Infers the most likely [PaymentMethodType] from a user-typed Arabic or
/// English payment method name, or returns `null` when no clear match exists.
PaymentMethodType? inferPaymentMethodTypeFromName(String raw) {
  final q = raw.trim().toLowerCase();
  if (q.isEmpty) return null;

  // Check mobile/digital wallets BEFORE cash so "فودافون كاش" / "Vodafone Cash"
  // maps to wallet instead of cash.
  const walletKeywords = <String>[
    'انستا',
    'إنستا',
    'instapay',
    'فودافون',
    'vodafone',
    'اتصالات كاش',
    'اورنج كاش',
    'أورنج كاش',
    'orange',
    'etisalat',
    'وي باي',
    'wepay',
    'telda',
    'تيلدا',
    'fawry',
    'فوري',
    'stc',
    'apple pay',
    'google pay',
    'محفظ',
    'wallet',
    'باي',
    'pay',
  ];
  for (final k in walletKeywords) {
    if (q.contains(k)) return PaymentMethodType.wallet;
  }

  const creditKeywords = <String>[
    'ائتمان',
    'كريدت',
    'credit',
    'فيزا',
    'visa',
    'ماستر',
    'master',
    'amex',
  ];
  for (final k in creditKeywords) {
    if (q.contains(k)) return PaymentMethodType.credit;
  }

  const debitKeywords = <String>[
    'مدى',
    'mada',
    'ميزة',
    'ميعزة',
    'meeza',
    'خصم',
    'ديبت',
    'debit',
    'atm',
  ];
  for (final k in debitKeywords) {
    if (q.contains(k)) return PaymentMethodType.debit;
  }

  const bankKeywords = <String>[
    'بنك',
    'تحويل',
    'حساب',
    'الاهلي',
    'الأهلي',
    'الراجحي',
    'مصر',
    'cib',
    'qnb',
    'hsbc',
    'nbk',
    'bank',
    'transfer',
    'iban',
  ];
  for (final k in bankKeywords) {
    if (q.contains(k)) return PaymentMethodType.bank;
  }

  const cashKeywords = <String>['نقد', 'كاش', 'فلوس', 'cash'];
  for (final k in cashKeywords) {
    if (q.contains(k)) return PaymentMethodType.cash;
  }

  return null;
}
