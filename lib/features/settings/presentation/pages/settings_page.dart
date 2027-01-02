import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:amizan/l10n/app_localizations.dart';
import '../../../common/widgets/app_about_card.dart';
import '../../../common/widgets/app_snack_bar.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/digits.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/category.dart';
import '../../../../domain/services/biometric_lock_service.dart';
import '../../../categories/presentation/cubit/categories_cubit.dart';
import '../../../categories/presentation/pages/categories_page.dart';
import '../../../data_management/presentation/pages/data_management_page.dart';
import '../../../payment_methods/presentation/pages/payment_methods_page.dart';
import '../../../periods/presentation/pages/periods_page.dart';
import '../../../recurring/presentation/cubit/recurring_cubit.dart';
import '../../../recurring/presentation/pages/recurring_page.dart';
import '../../../savings_goals/presentation/pages/savings_goals_page.dart';
import '../../../transactions/presentation/widgets/pinned_category_presets.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';

/// Settings screen with elevated grouped cards for preferences, management,
/// data tools, and security.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.aboutSheetTooltip,
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: () => showAppAboutSheet(context),
          ),
        ],
      ),
      body: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (BuildContext context, SettingsState state) {
          final cubit = context.read<SettingsCubit>();
          final categoriesState = context.watch<CategoriesCubit>().state;
          final expenseCategoryCount = countVisibleCategoriesForType(
            l10n,
            CategoryType.expense,
            categoriesState.categories,
            categoriesState.hiddenPresetKeys,
          );
          final incomeCategoryCount = countVisibleCategoriesForType(
            l10n,
            CategoryType.income,
            categoriesState.categories,
            categoriesState.hiddenPresetKeys,
          );
          int? activeRecurringCount;
          try {
            activeRecurringCount = context
                .watch<RecurringCubit>()
                .state
                .rules
                .where((r) => r.isActive)
                .length;
          } catch (_) {
            activeRecurringCount = null;
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 104),
            children: <Widget>[
              _SectionHeader(l10n.settingsCurrency),
              _SettingsCard(
                child: RadioGroup<String>(
                  groupValue: state.currencyCode,
                  onChanged: (String? value) {
                    if (value != null) cubit.setCurrency(value);
                  },
                  child: Column(
                    children: <Widget>[
                      for (var i = 0;
                          i < AppConstants.supportedCurrencyCodes.length;
                          i++) ...<Widget>[
                        RadioListTile<String>(
                          title: Text(
                            _currencyLabel(
                              l10n,
                              AppConstants.supportedCurrencyCodes[i],
                            ),
                          ),
                          value: AppConstants.supportedCurrencyCodes[i],
                        ),
                        if (i < AppConstants.supportedCurrencyCodes.length - 1)
                          const Divider(height: 1, indent: 16, endIndent: 16),
                      ],
                    ],
                  ),
                ),
              ),
              _SectionHeader(l10n.settingsLanguage),
              _SettingsCard(
                child: RadioGroup<String>(
                  groupValue: state.locale.languageCode,
                  onChanged: (String? value) {
                    if (value != null) cubit.setLocale(Locale(value));
                  },
                  child: Column(
                    children: <Widget>[
                      RadioListTile<String>(
                        title: Text(l10n.languageArabic),
                        value: 'ar',
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      RadioListTile<String>(
                        title: Text(l10n.languageEnglish),
                        value: 'en',
                      ),
                    ],
                  ),
                ),
              ),
              _SectionHeader(l10n.settingsTheme),
              _SettingsCard(
                child: RadioGroup<ThemeMode>(
                  groupValue: state.themeMode,
                  onChanged: (ThemeMode? value) {
                    if (value != null) cubit.setThemeMode(value);
                  },
                  child: Column(
                    children: <Widget>[
                      RadioListTile<ThemeMode>(
                        title: Text(l10n.themeLight),
                        value: ThemeMode.light,
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      RadioListTile<ThemeMode>(
                        title: Text(l10n.themeDark),
                        value: ThemeMode.dark,
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      RadioListTile<ThemeMode>(
                        title: Text(l10n.themeSystem),
                        value: ThemeMode.system,
                      ),
                    ],
                  ),
                ),
              ),
              _SectionHeader(l10n.periodOpeningBalance),
              _SettingsCard(
                child: ListTile(
                  leading: const _IconBadge(
                    icon: Icons.account_balance_wallet_outlined,
                  ),
                  title: Text(
                    l10n.settingsDefaultOpeningBalance,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                  subtitle: Text(
                    '${Money.format(state.defaultOpeningBalanceMinor, currencyCode: state.currencyCode)}\n'
                    '${l10n.settingsDefaultOpeningBalanceBody}',
                  ),
                  isThreeLine: true,
                  trailing: Icon(
                    Icons.edit_outlined,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  onTap: () => _editDefaultOpeningBalance(
                    context,
                    cubit,
                    state,
                    l10n,
                  ),
                ),
              ),
              _SectionHeader(l10n.settingsManagement),
              _SettingsCard(
                child: Column(
                  children: <Widget>[
                    _NavTile(
                      icon: Icons.history_rounded,
                      title: l10n.periodsTitle,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PeriodsPage(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 64, endIndent: 16),
                    _NavTile(
                      icon: Icons.category_outlined,
                      title: l10n.categoriesTitle,
                      subtitle: l10n.settingsCategoriesSummary(
                        expenseCategoryCount,
                        incomeCategoryCount,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const CategoriesPage(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 64, endIndent: 16),
                    _NavTile(
                      icon: Icons.payments_outlined,
                      title: l10n.paymentMethodsTitle,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PaymentMethodsPage(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 64, endIndent: 16),
                    _NavTile(
                      icon: Icons.savings_outlined,
                      title: l10n.settingsSavingsGoals,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SavingsGoalsPage(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 64, endIndent: 16),
                    _NavTile(
                      icon: Icons.event_repeat_outlined,
                      title: l10n.settingsRecurring,
                      subtitle: activeRecurringCount != null &&
                              activeRecurringCount > 0
                          ? l10n.recurringActiveCount(activeRecurringCount)
                          : null,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const RecurringPage(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _SectionHeader(l10n.settingsDataManagement),
              _SettingsCard(
                child: _NavTile(
                  icon: Icons.backup_outlined,
                  title: l10n.dataManagementTitle,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DataManagementPage(),
                    ),
                  ),
                ),
              ),
              _SectionHeader(l10n.settingsSecurity),
              _SettingsCard(
                child: SwitchListTile(
                  secondary: _IconBadge(icon: Icons.fingerprint),
                  title: Text(l10n.settingsBiometricLock),
                  subtitle: Text(l10n.settingsBiometricLockBody),
                  value: state.settings.biometricLockEnabled,
                  onChanged: (bool value) =>
                      _onBiometricToggle(context, cubit, value, l10n),
                ),
              ),
              _SectionHeader(l10n.dataManagementAboutTitle),
              const AppAboutCard(),
            ],
          );
        },
      ),
    );
  }

  Future<void> _editDefaultOpeningBalance(
    BuildContext context,
    SettingsCubit cubit,
    SettingsState state,
    AppLocalizations l10n,
  ) async {
    final savedMinor = await showDialog<int>(
      context: context,
      builder: (BuildContext dialogContext) => _DefaultOpeningBalanceDialog(
        initialMinor: state.defaultOpeningBalanceMinor,
        currencyCode: state.currencyCode,
      ),
    );
    if (savedMinor == null || !context.mounted) return;
    await cubit.setDefaultOpeningBalance(savedMinor);
    if (!context.mounted) return;
    showSuccessSnackBar(context, l10n.settingsDefaultOpeningBalanceSaved);
  }

  Future<void> _onBiometricToggle(
    BuildContext context,
    SettingsCubit cubit,
    bool enable,
    AppLocalizations l10n,
  ) async {
    if (!enable) {
      await cubit.setBiometricLockEnabled(false);
      return;
    }
    final service = getIt<BiometricLockService>();
    if (!await service.isAvailable()) {
      if (context.mounted) {
        showErrorSnackBar(context, l10n.settingsBiometricUnavailable);
      }
      return;
    }
    final ok = await service.authenticate(reason: l10n.appLockReason);
    if (!ok) return;
    await cubit.setBiometricLockEnabled(true);
    if (context.mounted) {
      showSuccessSnackBar(context, l10n.settingsBiometricEnabled);
    }
  }

  String _currencyLabel(AppLocalizations l10n, String code) => switch (code) {
        'EGP' => l10n.currencyNameEGP,
        'SAR' => l10n.currencyNameSAR,
        'USD' => l10n.currencyNameUSD,
        'EUR' => l10n.currencyNameEUR,
        'GBP' => l10n.currencyNameGBP,
        _ => code,
      };
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.cardDecoration(context, radius: 18),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: child,
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 20, color: theme.colorScheme.primary),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: _IconBadge(icon: icon),
      title: Text(
        title,
        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
      trailing: Icon(
        Icons.chevron_right,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }
}

class _DefaultOpeningBalanceDialog extends StatefulWidget {
  const _DefaultOpeningBalanceDialog({
    required this.initialMinor,
    required this.currencyCode,
  });

  final int initialMinor;
  final String currencyCode;

  @override
  State<_DefaultOpeningBalanceDialog> createState() =>
      _DefaultOpeningBalanceDialogState();
}

class _DefaultOpeningBalanceDialogState
    extends State<_DefaultOpeningBalanceDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: Money.formatEditable(widget.initialMinor),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(l10n.settingsDefaultOpeningBalance),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.settingsDefaultOpeningBalanceBody,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _controller,
                autofocus: true,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFeatures: AppTheme.tabularFigures,
                ),
                decoration: InputDecoration(
                  labelText: l10n.periodOpeningBalance,
                  suffixText: widget.currencyCode,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: const <TextInputFormatter>[
                  AmountInputFormatter(),
                ],
                validator: (String? value) {
                  final parsed = Money.tryParseMajorToMinor(value ?? '');
                  if (parsed == null || parsed < 0) {
                    return l10n.errorPeriodOpeningBalanceNegative;
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            final parsed = Money.tryParseMajorToMinor(_controller.text)!;
            Navigator.of(context).pop(parsed);
          },
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
