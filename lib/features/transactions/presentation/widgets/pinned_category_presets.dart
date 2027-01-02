import 'package:get_it/get_it.dart';
import 'package:amizan/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../domain/entities/category.dart';

/// A curated quick-pick category pinned on the Add Transaction sheet.
///
/// Presets are shown directly in the category grid so the user has ready-to-use
/// options without extra dialogs. They are only inserted into the database when
/// the user saves a transaction with them, and any preset can be removed via
/// long-press (persisted in [HiddenPresetCategoriesStore]).
class PinnedCategoryPreset {
  const PinnedCategoryPreset({
    required this.key,
    required this.name,
    required this.icon,
    required this.color,
  });

  /// Stable locale-independent key (e.g. `expense:food`).
  final String key;
  final String name;
  final String icon;
  final int color;
}

/// Curated pinned categories shown by default for [type] (excluding "Other").
List<PinnedCategoryPreset> pinnedCategoriesFor(
  AppLocalizations l10n,
  CategoryType type,
) {
  if (type == CategoryType.expense) {
    return <PinnedCategoryPreset>[
      PinnedCategoryPreset(
        key: 'expense:food',
        name: l10n.suggestedCatFood,
        icon: 'restaurant',
        color: CategoryIcons.pickerColors[0],
      ),
      PinnedCategoryPreset(
        key: 'expense:transport',
        name: l10n.suggestedCatTransport,
        icon: 'directions_car',
        color: CategoryIcons.pickerColors[1],
      ),
      PinnedCategoryPreset(
        key: 'expense:bills',
        name: l10n.suggestedCatBills,
        icon: 'receipt_long',
        color: CategoryIcons.pickerColors[6],
      ),
      PinnedCategoryPreset(
        key: 'expense:groceries',
        name: l10n.suggestedCatGroceries,
        icon: 'local_grocery_store',
        color: CategoryIcons.pickerColors[2],
      ),
      PinnedCategoryPreset(
        key: 'expense:shopping',
        name: l10n.suggestedCatShopping,
        icon: 'shopping_bag',
        color: CategoryIcons.pickerColors[4],
      ),
      PinnedCategoryPreset(
        key: 'expense:coffee',
        name: l10n.suggestedCatCoffee,
        icon: 'local_cafe',
        color: CategoryIcons.pickerColors[11],
      ),
      PinnedCategoryPreset(
        key: 'expense:health',
        name: l10n.suggestedCatHealth,
        icon: 'health_and_safety',
        color: CategoryIcons.pickerColors[5],
      ),
    ];
  }
  if (type == CategoryType.income) {
    return <PinnedCategoryPreset>[
      PinnedCategoryPreset(
        key: 'income:salary',
        name: l10n.suggestedCatSalary,
        icon: 'account_balance_wallet',
        color: CategoryIcons.pickerColors[2],
      ),
      PinnedCategoryPreset(
        key: 'income:freelance',
        name: l10n.suggestedCatFreelance,
        icon: 'laptop',
        color: CategoryIcons.pickerColors[0],
      ),
      PinnedCategoryPreset(
        key: 'income:bonuses',
        name: l10n.suggestedCatBonuses,
        icon: 'workspace_premium',
        color: CategoryIcons.pickerColors[7],
      ),
      PinnedCategoryPreset(
        key: 'income:extra_income',
        name: l10n.suggestedCatExtraIncome,
        icon: 'monetization_on',
        color: CategoryIcons.pickerColors[3],
      ),
      PinnedCategoryPreset(
        key: 'income:investment',
        name: l10n.suggestedCatInvestment,
        icon: 'trending_up',
        color: CategoryIcons.pickerColors[12],
      ),
      PinnedCategoryPreset(
        key: 'income:rental',
        name: l10n.suggestedCatRental,
        icon: 'real_estate_agent',
        color: CategoryIcons.pickerColors[13],
      ),
      PinnedCategoryPreset(
        key: 'income:sales',
        name: l10n.suggestedCatSales,
        icon: 'storefront',
        color: CategoryIcons.pickerColors[14],
      ),
      PinnedCategoryPreset(
        key: 'income:cashback',
        name: l10n.suggestedCatCashback,
        icon: 'price_check',
        color: CategoryIcons.pickerColors[15],
      ),
      PinnedCategoryPreset(
        key: 'income:gifts',
        name: l10n.suggestedCatGifts,
        icon: 'redeem',
        color: CategoryIcons.pickerColors[8],
      ),
    ];
  }
  return const <PinnedCategoryPreset>[];
}

/// The fallback "Other" category preset for [type].
PinnedCategoryPreset otherCategoryPresetFor(
  AppLocalizations l10n,
  CategoryType type,
) => PinnedCategoryPreset(
  key: '${type.name}:other',
  name: l10n.suggestedCatOther,
  icon: 'more_horiz',
  color: type == CategoryType.expense
      ? CategoryIcons.pickerColors[10]
      : CategoryIcons.pickerColors[9],
);

/// Returns the preset key matching [name] (case-insensitive) for [type], or
/// null if [name] does not match a built-in pinned preset.
String? findMatchingPresetKey(
  AppLocalizations l10n,
  CategoryType type,
  String name,
) {
  final normalized = name.trim().toLowerCase();
  for (final preset in pinnedCategoriesFor(l10n, type)) {
    if (preset.name.trim().toLowerCase() == normalized) {
      return preset.key;
    }
  }
  return null;
}

/// Returns the visible unpersisted pinned presets for [type], excluding any
/// preset that the user hid or that already exists by name in
/// [savedCategories].
List<PinnedCategoryPreset> visiblePresetsFor(
  AppLocalizations l10n,
  CategoryType type,
  List<Category> savedCategories,
  Set<String> hiddenPresetKeys,
) {
  final existingNames = savedCategories
      .where((Category c) => c.type == type)
      .map((Category c) => c.name.trim().toLowerCase())
      .toSet();
  return pinnedCategoriesFor(l10n, type)
      .where(
        (PinnedCategoryPreset p) =>
            !hiddenPresetKeys.contains(p.key) &&
            !existingNames.contains(p.name.trim().toLowerCase()),
      )
      .toList();
}

/// Total number of available categories for [type] (saved categories plus
/// visible unpersisted presets).
int countVisibleCategoriesForType(
  AppLocalizations l10n,
  CategoryType type,
  List<Category> savedCategories,
  Set<String> hiddenPresetKeys,
) {
  final savedCount = savedCategories.where((Category c) => c.type == type).length;
  final presetCount = visiblePresetsFor(
    l10n,
    type,
    savedCategories,
    hiddenPresetKeys,
  ).length;
  return savedCount + presetCount;
}

/// Persists preset keys that the user removed via long-press or the Categories
/// screen so they stay hidden across sessions.
abstract final class HiddenPresetCategoriesStore {
  static Set<String> load() {
    if (!GetIt.instance.isRegistered<SharedPreferences>()) return <String>{};
    final stored = GetIt.instance<SharedPreferences>().getStringList(
      AppConstants.prefsHiddenPresetCategoriesKey,
    );
    return stored == null ? <String>{} : stored.toSet();
  }

  static Future<void> hide(String key) async {
    if (!GetIt.instance.isRegistered<SharedPreferences>()) return;
    final prefs = GetIt.instance<SharedPreferences>();
    final updated = load()..add(key);
    await prefs.setStringList(
      AppConstants.prefsHiddenPresetCategoriesKey,
      updated.toList(),
    );
  }

  static Future<void> unhide(String key) async {
    if (!GetIt.instance.isRegistered<SharedPreferences>()) return;
    final prefs = GetIt.instance<SharedPreferences>();
    final updated = load()..remove(key);
    await prefs.setStringList(
      AppConstants.prefsHiddenPresetCategoriesKey,
      updated.toList(),
    );
  }

  static Future<void> clear() async {
    if (!GetIt.instance.isRegistered<SharedPreferences>()) return;
    await GetIt.instance<SharedPreferences>().remove(
      AppConstants.prefsHiddenPresetCategoriesKey,
    );
  }
}
