import 'package:amizan/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Maps the stored icon name of a category or payment method to a
/// crisp rounded Material icon, provides semantically matched suggested
/// colors and localized labels for smart category creation, and offers
/// curated icon & color sets for both income and expense pickers.
/// Unknown names fall back cleanly so a bad value can never break the UI.
abstract final class CategoryIcons {
  static IconData fromName(String name) => switch (name) {
    // ── Expense / general icons ───────────────────────────────────────────
    'restaurant' => Icons.restaurant_rounded,
    'directions_car' => Icons.directions_car_rounded,
    'shopping_bag' => Icons.shopping_bag_rounded,
    'local_grocery_store' => Icons.local_grocery_store_rounded,
    'receipt_long' => Icons.receipt_long_rounded,
    'local_cafe' => Icons.local_cafe_rounded,
    'health_and_safety' => Icons.health_and_safety_rounded,
    'movie' => Icons.movie_rounded,
    'school' => Icons.school_rounded,
    'home' => Icons.home_rounded,
    'subscriptions' => Icons.subscriptions_rounded,
    'flight' => Icons.flight_rounded,
    'sports' => Icons.sports_soccer_rounded,
    'pets' => Icons.pets_rounded,
    'phone' => Icons.phone_android_rounded,
    'wifi' => Icons.wifi_rounded,
    'bolt' => Icons.bolt_rounded,
    'local_gas_station' => Icons.local_gas_station_rounded,
    'medical' => Icons.medical_services_rounded,
    'book' => Icons.menu_book_rounded,
    'music' => Icons.music_note_rounded,
    'credit_card' => Icons.credit_card_rounded,
    'more_horiz' => Icons.more_horiz_rounded,

    // ── Income & wealth icons ─────────────────────────────────────────────
    'work' => Icons.work_rounded,
    'laptop' => Icons.laptop_mac_rounded,
    'emoji_events' => Icons.emoji_events_rounded,
    'business' => Icons.business_center_rounded,
    'trending_up' => Icons.trending_up_rounded,
    'card_giftcard' => Icons.card_giftcard_rounded,
    'savings' => Icons.savings_rounded,
    'payments' => Icons.payments_rounded,
    'account_balance' => Icons.account_balance_rounded,
    'account_balance_wallet' => Icons.account_balance_wallet_rounded,
    'money' => Icons.attach_money_rounded,
    'monetization_on' => Icons.monetization_on_rounded,
    'paid' => Icons.paid_rounded,
    'attach_money' => Icons.attach_money_rounded,
    'currency_exchange' => Icons.currency_exchange_rounded,
    'real_estate_agent' => Icons.real_estate_agent_rounded,
    'storefront' => Icons.storefront_rounded,
    'handshake' => Icons.handshake_rounded,
    'redeem' => Icons.redeem_rounded,
    'workspace_premium' => Icons.workspace_premium_rounded,
    'sell' => Icons.sell_rounded,
    'volunteer_activism' => Icons.volunteer_activism_rounded,
    'pie_chart' => Icons.pie_chart_rounded,
    'request_quote' => Icons.request_quote_rounded,
    'price_check' => Icons.price_check_rounded,
    'diamond' => Icons.diamond_rounded,
    'assured_workload' => Icons.assured_workload_rounded,
    'auto_awesome' => Icons.auto_awesome_rounded,
    _ => Icons.circle_outlined,
  };

  /// Semantically matched vivid color from [pickerColors] for a given icon,
  /// used to auto-select an appropriate color when creating a new category.
  static int suggestedColorFor(String name) => switch (name) {
    // ── Income & wealth icons ─────────────────────────────────────────────
    'account_balance_wallet' => 0xFF059669, // Rich Emerald
    'monetization_on' => 0xFF0D9488, // Crisp Teal
    'work' => 0xFF2563EB, // Royal Blue
    'laptop' => 0xFF0284C7, // Vivid Sky
    'trending_up' => 0xFF16A34A, // Growth Green
    'paid' => 0xFF059669, // Rich Emerald
    'workspace_premium' => 0xFFD97706, // Rich Amber Gold
    'emoji_events' => 0xFFCA8A04, // Warm Gold
    'storefront' => 0xFF4F46E5, // Deep Indigo
    'real_estate_agent' => 0xFF0891B2, // Crisp Cyan
    'handshake' => 0xFF0F766E, // Deep Jade
    'price_check' => 0xFF65A30D, // Fresh Olive Green
    'payments' => 0xFF0D9488, // Crisp Teal
    'redeem' => 0xFF7C3AED, // Vivid Violet
    'card_giftcard' => 0xFF9333EA, // Royal Purple
    'pie_chart' => 0xFF16A34A, // Growth Green
    'currency_exchange' => 0xFF0284C7, // Vivid Sky
    'assured_workload' => 0xFF0F766E, // Deep Jade
    'account_balance' => 0xFF2563EB, // Royal Blue
    'sell' => 0xFFEA580C, // Vibrant Orange
    'diamond' => 0xFFCA8A04, // Warm Gold
    'request_quote' => 0xFF4F46E5, // Deep Indigo
    'volunteer_activism' => 0xFFDB2777, // Crisp Rose
    'savings' => 0xFF059669, // Rich Emerald
    'business' => 0xFF2563EB, // Royal Blue
    'auto_awesome' => 0xFF7C3AED, // Vivid Violet
    'money' || 'attach_money' => 0xFF059669,

    // ── Expense / general icons ───────────────────────────────────────────
    'restaurant' => 0xFFEA580C, // Vibrant Orange
    'directions_car' => 0xFF0284C7, // Vivid Sky
    'shopping_bag' => 0xFFDB2777, // Crisp Rose
    'local_grocery_store' => 0xFF16A34A, // Growth Green
    'receipt_long' => 0xFFD97706, // Rich Amber Gold
    'local_cafe' => 0xFFB45309, // Rich Coffee Bronze
    'health_and_safety' => 0xFFDC2626, // Vivid Crimson
    'movie' => 0xFF7C3AED, // Vivid Violet
    'school' => 0xFF4F46E5, // Deep Indigo
    'home' => 0xFF0891B2, // Crisp Cyan
    'subscriptions' => 0xFF9333EA, // Royal Purple
    'flight' => 0xFF0284C7, // Vivid Sky
    'sports' => 0xFF059669, // Rich Emerald
    'pets' => 0xFFD97706, // Rich Amber Gold
    'phone' => 0xFF2563EB, // Royal Blue
    'wifi' => 0xFF0891B2, // Crisp Cyan
    'bolt' => 0xFFCA8A04, // Warm Gold
    'local_gas_station' => 0xFFEA580C, // Vibrant Orange
    'medical' => 0xFFDC2626, // Vivid Crimson
    'book' => 0xFF4F46E5, // Deep Indigo
    'music' => 0xFF9333EA, // Royal Purple
    'credit_card' => 0xFF475569, // Crisp Slate
    'more_horiz' => 0xFF475569, // Crisp Slate
    _ => pickerColors.first,
  };

  /// Clear localized name suggestion for an icon, shown beneath each icon
  /// tile and used to suggest a category name automatically when tapped.
  static String labelFor(AppLocalizations l10n, String name) => switch (name) {
    // ── Income & wealth icons ─────────────────────────────────────────────
    'account_balance_wallet' => l10n.suggestedCatSalary,
    'monetization_on' => l10n.suggestedCatExtraIncome,
    'work' => l10n.catIconJob,
    'laptop' => l10n.suggestedCatFreelance,
    'trending_up' => l10n.suggestedCatInvestment,
    'paid' => l10n.catIconProfits,
    'workspace_premium' => l10n.suggestedCatBonuses,
    'emoji_events' => l10n.catIconIncentives,
    'storefront' => l10n.suggestedCatSales,
    'real_estate_agent' => l10n.suggestedCatRental,
    'handshake' => l10n.catIconCommission,
    'price_check' => l10n.suggestedCatCashback,
    'payments' => l10n.catIconPayouts,
    'redeem' => l10n.suggestedCatGifts,
    'card_giftcard' => l10n.catIconVouchers,
    'pie_chart' => l10n.catIconDividends,
    'currency_exchange' => l10n.catIconTransfers,
    'assured_workload' => l10n.catIconBankReturn,
    'account_balance' => l10n.catIconBank,
    'sell' => l10n.catIconResale,
    'diamond' => l10n.catIconGoldAssets,
    'request_quote' => l10n.catIconInvoices,
    'volunteer_activism' => l10n.catIconSupport,
    'savings' => l10n.catIconSavingsReturn,
    'business' => l10n.catIconBusiness,
    'auto_awesome' => l10n.catIconSpecialIncome,

    // ── Expense / general icons ───────────────────────────────────────────
    'restaurant' => l10n.suggestedCatFood,
    'directions_car' => l10n.suggestedCatTransport,
    'shopping_bag' => l10n.suggestedCatShopping,
    'local_grocery_store' => l10n.suggestedCatGroceries,
    'receipt_long' => l10n.suggestedCatBills,
    'local_cafe' => l10n.catIconCoffeeShort,
    'health_and_safety' => l10n.suggestedCatHealth,
    'movie' => l10n.suggestedCatEntertainment,
    'school' => l10n.suggestedCatEducation,
    'home' => l10n.suggestedCatHousing,
    'subscriptions' => l10n.suggestedCatSubscriptions,
    'flight' => l10n.suggestedCatTravelSavings,
    'sports' => l10n.catIconSports,
    'pets' => l10n.catIconPets,
    'phone' => l10n.catIconPhone,
    'wifi' => l10n.catIconInternet,
    'bolt' => l10n.catIconElectricity,
    'local_gas_station' => l10n.catIconFuel,
    'medical' => l10n.catIconPharmacy,
    'book' => l10n.catIconBooks,
    'music' => l10n.catIconMusic,
    'credit_card' => l10n.catIconInstallments,
    'more_horiz' => l10n.suggestedCatOther,
    _ => l10n.suggestedCatOther,
  };

  /// Curated icon names focused on income sources (shown first when creating
  /// or editing an income category).
  static const List<String> incomePickerIcons = <String>[
    'account_balance_wallet',
    'monetization_on',
    'work',
    'laptop',
    'trending_up',
    'paid',
    'workspace_premium',
    'emoji_events',
    'storefront',
    'real_estate_agent',
    'handshake',
    'price_check',
    'payments',
    'redeem',
    'card_giftcard',
    'pie_chart',
    'currency_exchange',
    'assured_workload',
    'account_balance',
    'sell',
    'diamond',
    'request_quote',
    'volunteer_activism',
    'savings',
    'business',
    'auto_awesome',
  ];

  /// Curated icon names focused on expense categories (shown first when
  /// creating or editing an expense category).
  static const List<String> expensePickerIcons = <String>[
    'restaurant',
    'directions_car',
    'shopping_bag',
    'local_grocery_store',
    'receipt_long',
    'local_cafe',
    'health_and_safety',
    'movie',
    'school',
    'home',
    'subscriptions',
    'flight',
    'sports',
    'pets',
    'phone',
    'wifi',
    'bolt',
    'local_gas_station',
    'medical',
    'book',
    'music',
    'credit_card',
    'more_horiz',
  ];

  /// Complete set of icon names offered in the category icon picker.
  static const List<String> pickerIcons = <String>[
    ...expensePickerIcons,
    ...incomePickerIcons,
  ];

  /// Vivid, high-clarity harmonized colors offered in the category color
  /// picker (ARGB values). All swatches are verified for contrast on both
  /// light and dark surfaces through [AppTheme.categoryColorOf].
  static const List<int> pickerColors = <int>[
    0xFF2563EB, // 0: Royal Blue
    0xFF0284C7, // 1: Vivid Sky
    0xFF059669, // 2: Rich Emerald
    0xFF0D9488, // 3: Crisp Teal
    0xFFDC2626, // 4: Vivid Crimson
    0xFFDB2777, // 5: Crisp Rose
    0xFFEA580C, // 6: Vibrant Orange
    0xFFD97706, // 7: Rich Amber Gold
    0xFF7C3AED, // 8: Vivid Violet
    0xFF475569, // 9: Crisp Slate
    0xFF0F766E, // 10: Deep Jade
    0xFFB45309, // 11: Rich Coffee Bronze
    0xFF16A34A, // 12: Bright Growth Green
    0xFF0891B2, // 13: Crisp Cyan
    0xFF4F46E5, // 14: Deep Indigo
    0xFF65A30D, // 15: Fresh Olive Green
    0xFF9333EA, // 16: Royal Purple
    0xFFCA8A04, // 17: Warm Gold
  ];

  /// Same 18 vivid swatches ordered with income-friendly emerald, teal,
  /// green, gold, and sapphire tones first when creating income categories.
  static const List<int> incomePickerColors = <int>[
    0xFF059669, // Rich Emerald
    0xFF16A34A, // Bright Growth Green
    0xFF0D9488, // Crisp Teal
    0xFF0F766E, // Deep Jade
    0xFF65A30D, // Fresh Olive Green
    0xFFD97706, // Rich Amber Gold
    0xFFCA8A04, // Warm Gold
    0xFF0891B2, // Crisp Cyan
    0xFF2563EB, // Royal Blue
    0xFF0284C7, // Vivid Sky
    0xFF4F46E5, // Deep Indigo
    0xFF7C3AED, // Vivid Violet
    0xFF9333EA, // Royal Purple
    0xFFDB2777, // Crisp Rose
    0xFFEA580C, // Vibrant Orange
    0xFFB45309, // Rich Coffee Bronze
    0xFFDC2626, // Vivid Crimson
    0xFF475569, // Crisp Slate
  ];

  /// Icon for a payment method type.
  static IconData paymentMethodIcon(String type) => switch (type) {
    'cash' => Icons.payments_rounded,
    'bank' => Icons.account_balance_rounded,
    'credit' => Icons.credit_card_rounded,
    'debit' => Icons.credit_card_rounded,
    'wallet' => Icons.account_balance_wallet_rounded,
    _ => Icons.payments_rounded,
  };

  /// Semantically matched color for each payment method type.
  static int paymentMethodColor(String type) => switch (type) {
    'cash' => 0xFF059669, // Rich Emerald
    'wallet' => 0xFF7C3AED, // Vivid Violet
    'bank' => 0xFF2563EB, // Royal Blue
    'debit' => 0xFF0891B2, // Crisp Cyan
    'credit' => 0xFFD97706, // Rich Amber Gold
    _ => 0xFF475569, // Crisp Slate
  };
}
