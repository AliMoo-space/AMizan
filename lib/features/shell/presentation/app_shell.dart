import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:amizan/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/di/injection.dart';
import '../../../domain/entities/transaction.dart';
import '../../../domain/repositories/recurring_repository.dart';
import '../../../domain/services/period_rules.dart';
import '../../common/widgets/app_brand_splash.dart';
import '../../common/widgets/app_snack_bar.dart';
import '../../categories/presentation/cubit/categories_cubit.dart';
import '../../categories/presentation/cubit/categories_state.dart';
import '../../data_management/presentation/cubit/data_management_cubit.dart';
import '../../data_management/presentation/cubit/data_management_state.dart';
import '../../home/presentation/pages/home_page.dart';
import '../../payment_methods/presentation/cubit/payment_methods_cubit.dart';
import '../../payment_methods/presentation/cubit/payment_methods_state.dart';
import '../../periods/presentation/cubit/periods_cubit.dart';
import '../../periods/presentation/cubit/periods_state.dart';
import '../../periods/presentation/widgets/period_end_decision_sheet.dart';
import '../../projects/presentation/manager/projects_cubit.dart';
import '../../projects/presentation/view/projects_view.dart';
import '../../recurring/presentation/cubit/recurring_cubit.dart';
import '../../recurring/presentation/cubit/recurring_state.dart';
import '../../savings_goals/presentation/cubit/savings_goals_cubit.dart';
import '../../savings_goals/presentation/cubit/savings_goals_state.dart';
import '../../settings/presentation/cubit/settings_cubit.dart';
import '../../settings/presentation/pages/settings_page.dart';
import '../../statistics/presentation/cubit/statistics_cubit.dart';
import '../../statistics/presentation/pages/statistics_page.dart';
import '../../suggestions/presentation/manager/suggestions_cubit.dart';
import '../../suggestions/presentation/view/suggestions_view.dart';
import '../../transactions/presentation/cubit/transactions_cubit.dart';
import '../../transactions/presentation/cubit/transactions_state.dart';
import '../../transactions/presentation/pages/transactions_page.dart';
import '../../transactions/presentation/widgets/add_edit_transaction_sheet.dart';

/// Bottom-navigation shell: Home / Statistics / Suggestions / Projects /
/// Settings, with a central quick-add button shown only on the Home tab.
/// The selected tab index is local UI state only (not feature state),
/// so a plain [StatefulWidget] is used here; all feature state lives
/// in Cubits.
///
/// Period totals refresh silently whenever the transaction list
/// changes, so the dashboard never shows stale numbers after an
/// add/edit/delete made from any screen. Budget progress and
/// statistics refresh the same way.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _currentIndex = 0;
  late final bool _showBrandSplash;

  /// The last wipe the shell already reacted to, so a later restore
  /// (which also reloads the cubits) does not send the user home
  /// again.
  DateTime? _lastClearedAt;
  bool _isPeriodEndSheetOpen = false;
  bool _transactionsFilteredBySuggestion = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Skip the splash when biometric lock already gated cold launch so
    // returning from fingerprint/Face ID lands directly on the dashboard.
    bool biometricEnabled = false;
    try {
      biometricEnabled =
          context.read<SettingsCubit>().state.settings.biometricLockEnabled;
    } catch (_) {
      biometricEnabled = false;
    }
    _showBrandSplash = !biometricEnabled;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _handleAppResumed();
    }
  }

  Future<void> _handleAppResumed() async {
    // Generate any due recurring entries on resume without silently closing
    // overdue periods.
    if (getIt.isRegistered<RecurringRepository>()) {
      try {
        final result =
            await getIt<RecurringRepository>().generateDueOccurrences();
        if (result.generated > 0 && mounted) {
          context.read<TransactionsCubit>().refresh();
          context.read<PeriodsCubit>().refresh();
          context.read<StatisticsCubit>().refresh();
          context.read<RecurringCubit>().refresh();
          _tryRefreshSuggestions();
        }
      } catch (_) {
        // Ignore recurring generation errors during resume sync.
      }
    }
    if (!mounted) return;
    await _maybePromptPeriodEndDecision();
  }

  Future<void> _maybePromptPeriodEndDecision() async {
    if (_isPeriodEndSheetOpen || !mounted) return;
    final periodsCubit = context.read<PeriodsCubit>();
    await periodsCubit.refresh();
    if (!mounted) return;
    final overview = periodsCubit.state.overview;
    final active = overview.activePeriod;
    final summary = overview.activeSummary;
    if (active == null || summary == null) return;
    if (!PeriodRules.isAtOrPastScheduledEnd(
      activePeriod: active,
      today: DateTime.now(),
    )) {
      return;
    }
    if (getIt.isRegistered<SharedPreferences>() &&
        PeriodEndPromptSnooze.isSnoozedToday(
          getIt<SharedPreferences>(),
          periodId: active.id,
        )) {
      return;
    }
    _isPeriodEndSheetOpen = true;
    try {
      await showPeriodEndDecisionSheet(
        context,
        summary: summary,
        isEndAlert: true,
      );
    } finally {
      _isPeriodEndSheetOpen = false;
    }
  }

  void _tryRefreshSuggestions({bool fullLoad = false}) {
    try {
      final cubit = context.read<SuggestionsCubit>();
      if (fullLoad) {
        cubit.load();
      } else {
        cubit.refresh();
      }
    } catch (_) {
      // SuggestionsCubit may not be mounted in minimal smoke tests.
    }
  }

  void _openTransactionsPage({int? categoryId}) {
    final txCubit = context.read<TransactionsCubit>();
    if (categoryId != null) {
      final activePeriodId =
          context.read<PeriodsCubit>().state.overview.activePeriod?.id;
      _transactionsFilteredBySuggestion = true;
      txCubit.updateFilter(
        txCubit.state.filter.copyWith(
          periodId: activePeriodId,
          clearPeriod: activePeriodId == null,
          type: TransactionType.expense,
          categoryId: categoryId,
          clearPaymentMethod: true,
          clearFrom: true,
          clearTo: true,
          query: '',
        ),
      );
    } else if (_transactionsFilteredBySuggestion) {
      _transactionsFilteredBySuggestion = false;
      txCubit.clearFilters();
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const TransactionsPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return MultiBlocListener(
      listeners: <BlocListener<dynamic, dynamic>>[
        BlocListener<DataManagementCubit, DataManagementState>(
          listenWhen: (
            DataManagementState previous,
            DataManagementState current,
          ) =>
              (previous.restoredAt != current.restoredAt &&
                  current.restoredAt != null) ||
              (previous.clearedAt != current.clearedAt &&
                  current.clearedAt != null),
          listener: (BuildContext context, DataManagementState state) {
            if (state.clearedAt != null && state.clearedAt != _lastClearedAt) {
              _lastClearedAt = state.clearedAt;
              context.read<CategoriesCubit>().restoreHiddenPresets();
              setState(() => _currentIndex = 0);
            }
            context.read<SettingsCubit>().load();
            context.read<PeriodsCubit>().load();
            context.read<TransactionsCubit>().load();
            context.read<CategoriesCubit>().load();
            context.read<PaymentMethodsCubit>().load();
            context.read<ProjectsCubit>().load();
            context.read<StatisticsCubit>().load();
            _tryRefreshSuggestions(fullLoad: true);
            context.read<SavingsGoalsCubit>().load();
            context.read<RecurringCubit>().load();
          },
        ),
        BlocListener<CategoriesCubit, CategoriesState>(
          listenWhen: (CategoriesState previous, CategoriesState current) =>
              !previous.isLoading &&
              !current.isLoading &&
              previous.categories != current.categories,
          listener: (BuildContext context, CategoriesState state) {
            context.read<StatisticsCubit>().refresh();
            _tryRefreshSuggestions();
            context.read<TransactionsCubit>().pruneDeletedCategoryFilter(
                  state.categories.map((c) => c.id).toSet(),
                );
            try {
              context.read<RecurringCubit>().refresh();
            } catch (_) {
              // RecurringCubit may not be mounted in minimal smoke tests.
            }
          },
        ),
        BlocListener<PaymentMethodsCubit, PaymentMethodsState>(
          listenWhen: (
            PaymentMethodsState previous,
            PaymentMethodsState current,
          ) =>
              !previous.isLoading &&
              !current.isLoading &&
              previous.methods != current.methods,
          listener: (BuildContext context, PaymentMethodsState state) {
            context.read<TransactionsCubit>().pruneDeletedPaymentMethodFilter(
                  state.methods.map((m) => m.id).toSet(),
                );
          },
        ),
        BlocListener<TransactionsCubit, TransactionsState>(
          listenWhen: (
            TransactionsState previous,
            TransactionsState current,
          ) =>
              previous.transactions != current.transactions,
          listener: (BuildContext context, TransactionsState state) {
            context.read<PeriodsCubit>().refresh();
            context.read<StatisticsCubit>().refresh();
            _tryRefreshSuggestions();
          },
        ),
        BlocListener<PeriodsCubit, PeriodsState>(
          listenWhen: (PeriodsState previous, PeriodsState current) =>
              !previous.isLoading &&
              !current.isLoading &&
              previous.overview != current.overview,
          listener: (BuildContext context, PeriodsState state) {
            _tryRefreshSuggestions();
          },
        ),
        BlocListener<SavingsGoalsCubit, SavingsGoalsState>(
          listenWhen: (SavingsGoalsState previous, SavingsGoalsState current) =>
              !previous.isLoading &&
              !current.isLoading &&
              previous.goals != current.goals,
          listener: (BuildContext context, SavingsGoalsState state) {
            context.read<StatisticsCubit>().refresh();
            _tryRefreshSuggestions();
          },
        ),
        BlocListener<RecurringCubit, RecurringState>(
          listenWhen: (RecurringState previous, RecurringState current) =>
              !previous.isLoading &&
              !current.isLoading &&
              previous.rules != current.rules,
          listener: (BuildContext context, RecurringState state) {
            _tryRefreshSuggestions();
          },
        ),
      ],
      child: AppBrandSplash(
        enabled: _showBrandSplash,
        child: Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: <Widget>[
              HomePage(
                onViewAllTransactions: () => _openTransactionsPage(),
              ),
              const StatisticsPage(),
              SuggestionsView(
                onOpenStatistics: () => setState(() => _currentIndex = 1),
                onOpenTransactionsForCategory: (int categoryId) =>
                    _openTransactionsPage(categoryId: categoryId),
              ),
              const ProjectsView(),
              const SettingsPage(),
            ],
          ),
          floatingActionButton: _currentIndex == 0
              ? FloatingActionButton.extended(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  elevation:
                      Theme.of(context).brightness == Brightness.dark ? 0 : 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  onPressed: () async {
                    final saved = await showAddEditTransactionSheet(context);
                    if (saved == true && context.mounted) {
                      showSuccessSnackBar(context, l10n.transactionsSaved);
                    }
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: Text(
                    l10n.transactionAddTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                )
              : null,
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).dividerColor,
                  width: 1.2,
                ),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (int index) {
                setState(() => _currentIndex = index);
              },
              destinations: <NavigationDestination>[
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home_rounded),
                  label: l10n.navHome,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.bar_chart_outlined),
                  selectedIcon: const Icon(Icons.bar_chart_rounded),
                  label: l10n.navStatistics,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.lightbulb_outline_rounded),
                  selectedIcon: const Icon(Icons.lightbulb_rounded),
                  label: l10n.navSuggestions,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.work_outline_rounded),
                  selectedIcon: const Icon(Icons.work_rounded),
                  label: l10n.navProjects,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.settings_outlined),
                  selectedIcon: const Icon(Icons.settings_rounded),
                  label: l10n.navSettings,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
