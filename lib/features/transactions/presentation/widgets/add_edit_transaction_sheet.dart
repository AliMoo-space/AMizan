import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/l10n/app_localizations.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_dates.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../core/utils/digits.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/entities/category.dart';
import '../../../../domain/entities/payment_method.dart';
import '../../../../domain/entities/transaction.dart';
import '../../../../domain/services/period_rules.dart';
import '../../../categories/presentation/cubit/categories_cubit.dart';
import '../../../categories/presentation/cubit/categories_state.dart';
import '../../../categories/presentation/widgets/category_form_dialog.dart';
import '../../../common/widgets/app_time_picker_sheet.dart';
import '../../../common/widgets/type_toggle.dart';
import '../../../payment_methods/presentation/cubit/payment_methods_cubit.dart';
import '../../../payment_methods/presentation/cubit/payment_methods_state.dart';
import '../../../payment_methods/presentation/widgets/payment_method_form_dialog.dart';
import '../../../payment_methods/presentation/widgets/payment_method_presets.dart';
import '../../../periods/presentation/cubit/periods_cubit.dart';
import '../../../common/widgets/app_snack_bar.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../../../recurring/presentation/cubit/recurring_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../cubit/transactions_cubit.dart';
import '../cubit/transactions_state.dart';
import 'pinned_category_presets.dart';

/// Opens the Add / Edit transaction modal above the current screen without
/// losing the underlying screen's state.
///
/// Uses an expandable Modal Bottom Sheet on phones (`width < 600`) and a
/// centered Dialog on wider screens (`width >= 600`). Returns `true` when
/// the transaction was saved successfully.
Future<bool?> showAddEditTransactionSheet(
  BuildContext context, {
  Transaction? existing,
  TransactionType initialType = TransactionType.expense,
}) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= 600) {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 520,
            maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.9,
          ),
          child: AddEditTransactionSheet(
            existing: existing,
            initialType: initialType,
            isBottomSheet: false,
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) {
      final theme = Theme.of(sheetContext);
      final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
      final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.92;
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Material(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            clipBehavior: Clip.antiAlias,
            child: AddEditTransactionSheet(
              existing: existing,
              initialType: initialType,
              isBottomSheet: true,
            ),
          ),
        ),
      );
    },
  );
}

/// Unified, fast Soft-Minimal form for adding or editing a transaction
/// (Expense or Income). Savings is calculated automatically when a period
/// closes; existing legacy savings transactions can still be edited.
///
/// Ideal add flow takes 4 quick steps:
/// 1. Choose Expense (default) / Income
/// 2. Enter amount
/// 3. Pick category from the most-used grid
/// 4. Tap "Save transaction"
///
/// Optional details (title, description, date, time, payment method, notes)
/// live inside a collapsible "Additional details" section. When the title is
/// left empty, the selected category's name is used as the transaction title.
class AddEditTransactionSheet extends StatefulWidget {
  const AddEditTransactionSheet({
    super.key,
    this.existing,
    this.initialType = TransactionType.expense,
    this.isBottomSheet = true,
  });

  /// Null for "add", set for "edit".
  final Transaction? existing;
  final TransactionType initialType;
  final bool isBottomSheet;

  @override
  State<AddEditTransactionSheet> createState() =>
      _AddEditTransactionSheetState();
}

class _AddEditTransactionSheetState extends State<AddEditTransactionSheet> {
  static const int _compactCategoryLimit = 8;

  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();

  late TransactionType _type;
  int? _categoryId;
  String? _selectedPresetKey;
  bool _isOtherSelected = false;
  bool _focusOtherField = false;
  int? _paymentMethodId;
  bool _paymentMethodManuallyChanged = false;
  late DateTime _date;
  TimeOfDay? _time;
  bool _timeManuallySet = false;

  bool _showAdditionalDetails = false;
  bool _showAllCategories = false;
  bool _showCategoryError = false;
  bool _submitting = false;
  String? _inlineError;

  bool get _isEdit => widget.existing != null;
  bool get _supportsPinnedAndOther => _type != TransactionType.savings;

  CategoryType get _categoryType => switch (_type) {
    TransactionType.income => CategoryType.income,
    TransactionType.expense => CategoryType.expense,
    TransactionType.savings => CategoryType.savings,
  };

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing == null) {
      _type = widget.initialType;
      final now = DateTime.now();
      final today = AppDates.startOfDay(now);
      final overview = context.read<PeriodsCubit>().state.overview;
      final activePeriod = overview.activePeriod;
      final hasClosedEndingToday = overview.allSummaries.any(
        (s) =>
            !s.period.isActive &&
            s.period.endDate != null &&
            AppDates.startOfDay(s.period.endDate!) == today,
      );
      _date =
          activePeriod != null &&
              hasClosedEndingToday &&
              today.isBefore(AppDates.startOfDay(activePeriod.startDate))
          ? AppDates.startOfDay(activePeriod.startDate)
          : now;
      _time = TimeOfDay.fromDateTime(now);
      _timeManuallySet = false;
      _showAdditionalDetails = false;
    } else {
      _type = existing.type;
      _amountController.text = Money.formatEditable(existing.amountMinor);
      _titleController.text = existing.title;
      _descriptionController.text = existing.description ?? '';
      _notesController.text = existing.notes ?? '';
      _categoryId = existing.categoryId;
      _paymentMethodId = existing.paymentMethodId;
      _paymentMethodManuallyChanged = true;
      _date = existing.date;
      _time = _parseStoredTime(existing.time);
      _timeManuallySet = true;
      _showAdditionalDetails = true;
    }
  }

  TimeOfDay? _parseStoredTime(String? raw) {
    if (raw == null) return null;
    final parts = raw.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final dateFormat = DateFormat.yMMMd(locale);
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    final allTransactions = context
        .watch<TransactionsCubit>()
        .state
        .transactions;

    return BlocListener<TransactionsCubit, TransactionsState>(
      listenWhen: (TransactionsState previous, TransactionsState current) =>
          current.errorCode != null && current.errorCode != previous.errorCode,
      listener: (BuildContext context, TransactionsState state) {
        if (state.errorCode != null) {
          setState(() {
            _inlineError = periodErrorMessage(l10n, state.errorCode!);
          });
          context.read<TransactionsCubit>().clearError();
        }
      },
      child: BlocBuilder<CategoriesCubit, CategoriesState>(
        builder: (BuildContext context, CategoriesState catState) {
          final allTypeCategories = _sortedCategories(
            catState.categories
                .where((Category c) => c.type == _categoryType)
                .toList(),
            allTransactions,
          );
          final otherPreset = _supportsPinnedAndOther
              ? otherCategoryPresetFor(l10n, _categoryType)
              : null;
          final otherNormalizedName = otherPreset?.name.trim().toLowerCase();
          final existingOtherCategory = otherNormalizedName == null
              ? null
              : allTypeCategories
                    .where(
                      (Category c) =>
                          c.name.trim().toLowerCase() == otherNormalizedName,
                    )
                    .firstOrNull;
          final regularDbCategories = existingOtherCategory == null
              ? allTypeCategories
              : allTypeCategories
                    .where((Category c) => c.id != existingOtherCategory.id)
                    .toList();
          final remainingPresets = _supportsPinnedAndOther
              ? visiblePresetsFor(
                  l10n,
                  _categoryType,
                  allTypeCategories,
                  catState.hiddenPresetKeys,
                )
              : const <PinnedCategoryPreset>[];

          final regularOptions = <_CategoryOption>[
            for (final c in regularDbCategories) _CategoryOption.saved(c),
            for (final p in remainingPresets) _CategoryOption.preset(p),
          ];
          final otherOption = otherPreset == null
              ? null
              : _CategoryOption.other(
                  preset: otherPreset,
                  savedCategory: existingOtherCategory,
                );

          final isOtherSelected =
              otherOption != null &&
              (_isOtherSelected ||
                  (existingOtherCategory != null &&
                      _categoryId == existingOtherCategory.id));
          final selectedCategoryId =
              !isOtherSelected &&
                  _categoryId != null &&
                  regularDbCategories.any((Category c) => c.id == _categoryId)
              ? _categoryId
              : null;
          final selectedPresetKey =
              !isOtherSelected &&
                  selectedCategoryId == null &&
                  _selectedPresetKey != null &&
                  remainingPresets.any(
                    (PinnedCategoryPreset p) => p.key == _selectedPresetKey,
                  )
              ? _selectedPresetKey
              : null;

          return BlocBuilder<PaymentMethodsCubit, PaymentMethodsState>(
            builder: (BuildContext context, PaymentMethodsState pmState) {
              final methods = _sortedPaymentMethods(
                pmState.activeMethods,
                allTransactions,
              );
              final defaultMethodId = !_isEdit && !_paymentMethodManuallyChanged
                  ? (methods
                            .where(
                              (PaymentMethod m) =>
                                  m.type == PaymentMethodType.cash,
                            )
                            .firstOrNull ??
                        methods.firstOrNull)
                        ?.id
                  : null;
              final effectivePaymentMethodId =
                  _paymentMethodManuallyChanged || _isEdit
                      ? _paymentMethodId
                      : (_paymentMethodId ?? defaultMethodId);
              final validMethodId =
                  effectivePaymentMethodId != null &&
                      methods.any((m) => m.id == effectivePaymentMethodId)
                  ? effectivePaymentMethodId
                  : null;
              final inlineQuickPresets = availablePaymentMethodPresets(
                l10n,
                pmState.methods,
              ).take(methods.length < 3 ? 3 : (methods.length < 5 ? 2 : 0)).toList();

              final typeAccent = switch (_type) {
                TransactionType.income => AppTheme.incomeOf(context),
                TransactionType.expense => theme.colorScheme.error,
                TransactionType.savings => theme.colorScheme.primary,
              };
              final typeSoft = switch (_type) {
                TransactionType.income => AppTheme.incomeSoftOf(context),
                TransactionType.expense => AppTheme.expenseSoftOf(context),
                TransactionType.savings => theme.colorScheme.primaryContainer,
              };
              final typeIcon = switch (_type) {
                TransactionType.income => Icons.south_west_rounded,
                TransactionType.expense => Icons.north_east_rounded,
                TransactionType.savings => Icons.savings_outlined,
              };
              final selectedMethodName = validMethodId == null
                  ? null
                  : methods
                        .where((PaymentMethod m) => m.id == validMethodId)
                        .firstOrNull
                        ?.name;

              return SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (widget.isBottomSheet)
                      Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 2),
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.outlineVariant,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        20,
                        8,
                        8,
                        8,
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: typeSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              typeIcon,
                              size: 18,
                              color: typeAccent,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _isEdit
                                  ? l10n.transactionEditTitle
                                  : l10n.transactionAddTitle,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            tooltip: l10n.commonClose,
                            onPressed: () => Navigator.of(context).pop(false),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Flexible(
                      child: Form(
                        key: _formKey,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              if (_inlineError != null) ...<Widget>[
                                _InlineErrorBanner(message: _inlineError!),
                                const SizedBox(height: 12),
                              ],
                              TypeToggle(
                                selected: _type,
                                onChanged: (TransactionType type) {
                                  if (type == _type) return;
                                  setState(() {
                                    _type = type;
                                    _categoryId = null;
                                    _selectedPresetKey = null;
                                    _isOtherSelected = false;
                                    _focusOtherField = false;
                                    _showCategoryError = false;
                                    _showAllCategories = false;
                                    _inlineError = null;
                                  });
                                },
                                expenseLabel: l10n.transactionsFilterExpense,
                                incomeLabel: l10n.transactionsFilterIncome,
                                savingsLabel:
                                    _isEdit &&
                                        widget.existing!.type ==
                                            TransactionType.savings
                                    ? l10n.transactionsFilterSavings
                                    : null,
                              ),
                              if (_type == TransactionType.savings) ...<Widget>[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primaryContainer
                                        .withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: theme.colorScheme.primary
                                          .withValues(alpha: 0.28),
                                    ),
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Icon(
                                        Icons.savings_outlined,
                                        size: 18,
                                        color: theme.colorScheme.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          l10n.transactionSavingsHint,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onPrimaryContainer,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              _AmountField(
                                controller: _amountController,
                                currencyCode: currencyCode,
                                type: _type,
                                label: l10n.transactionAmount,
                                invalidMessage:
                                    l10n.errorTransactionAmountInvalid,
                                onChanged: () {
                                  if (_inlineError != null) {
                                    setState(() => _inlineError = null);
                                  }
                                },
                              ),
                              const SizedBox(height: 18),
                              _CategorySection(
                                regularOptions: regularOptions,
                                otherOption: otherOption,
                                selectedCategoryId: selectedCategoryId,
                                selectedPresetKey: selectedPresetKey,
                                isOtherSelected: isOtherSelected,
                                focusOtherField: _focusOtherField,
                                titleController: _titleController,
                                showAll: _showAllCategories,
                                compactLimit: _compactCategoryLimit,
                                showError: _showCategoryError,
                                type: _type,
                                onSelectOption: (_CategoryOption option) {
                                  setState(() {
                                    final wasOther = _isOtherSelected;
                                    if (option.isOther) {
                                      _isOtherSelected = true;
                                      _focusOtherField = true;
                                      _categoryId = option.savedCategory?.id;
                                      _selectedPresetKey = null;
                                    } else {
                                      if (wasOther &&
                                          !_isEdit &&
                                          !_showAdditionalDetails) {
                                        _titleController.clear();
                                      }
                                      _isOtherSelected = false;
                                      _focusOtherField = false;
                                      if (option.savedCategory != null) {
                                        _categoryId = option.savedCategory!.id;
                                        _selectedPresetKey = null;
                                      } else if (option.preset != null) {
                                        _categoryId = null;
                                        _selectedPresetKey = option.preset!.key;
                                      }
                                    }
                                    _showCategoryError = false;
                                    _inlineError = null;
                                  });
                                },
                                onLongPressOption: (_CategoryOption option) =>
                                    _confirmDeleteCategoryOption(
                                      context,
                                      option,
                                      allTransactions,
                                    ),
                                onToggleShowAll: () {
                                  setState(() {
                                    _showAllCategories = !_showAllCategories;
                                  });
                                },
                                onCreateCategory: () =>
                                    _openCreateCategory(context),
                              ),
                              const SizedBox(height: 14),
                              _QuickPaymentMethodSelector(
                                methods: methods,
                                quickPresets: inlineQuickPresets,
                                selectedId: validMethodId,
                                isDefaultSelected:
                                    !_isEdit &&
                                    !_paymentMethodManuallyChanged &&
                                    validMethodId != null,
                                onSelected: (int id) => setState(() {
                                  _paymentMethodId = id;
                                  _paymentMethodManuallyChanged = true;
                                }),
                                onQuickAddPreset:
                                    (PaymentMethodPreset preset) =>
                                        _quickAddPaymentMethodPreset(
                                          context,
                                          preset,
                                        ),
                                onCreatePaymentMethod: () =>
                                    _openCreatePaymentMethod(context),
                              ),
                              const SizedBox(height: 14),
                              _AdditionalDetailsSection(
                                expanded: _showAdditionalDetails,
                                showTitleField: !isOtherSelected,
                                onToggle: () => setState(
                                  () => _showAdditionalDetails =
                                      !_showAdditionalDetails,
                                ),
                                dateLabel: AppDates.format(dateFormat, _date),
                                collapsedSummary: <String>[
                                  AppDates.format(dateFormat, _date),
                                  if (_time != null)
                                    AppDates.formatHourMinute(
                                      _time!.hour,
                                      _time!.minute,
                                      locale: locale,
                                    ),
                                  if (selectedMethodName != null)
                                    selectedMethodName,
                                ].join(' • '),
                                timeLabel: _time == null
                                    ? l10n.transactionTimeNone
                                    : AppDates.formatHourMinute(
                                        _time!.hour,
                                        _time!.minute,
                                        locale: locale,
                                      ),
                                hasTime: _time != null,
                                titleController: _titleController,
                                descriptionController: _descriptionController,
                                notesController: _notesController,
                                onPickDate: () => _pickDate(context),
                                onPickTime: () => _pickTime(context),
                                onClearTime: () => setState(() {
                                  _time = null;
                                  _timeManuallySet = true;
                                }),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      child: BlocBuilder<TransactionsCubit, TransactionsState>(
                        builder:
                            (BuildContext context, TransactionsState txState) {
                              final busy = txState.isSaving || _submitting;
                              return SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: typeAccent,
                                    foregroundColor:
                                        theme.colorScheme.onPrimary,
                                    disabledBackgroundColor: typeAccent
                                        .withValues(alpha: 0.6),
                                    disabledForegroundColor:
                                        theme.colorScheme.onPrimary,
                                  ),
                                  onPressed: busy
                                      ? null
                                      : () => _save(
                                          context,
                                          allTypeCategories: allTypeCategories,
                                          remainingPresets: remainingPresets,
                                          otherPreset: otherPreset,
                                          existingOtherCategory:
                                              existingOtherCategory,
                                          selectedCategoryId:
                                              selectedCategoryId,
                                          selectedPresetKey: selectedPresetKey,
                                          isOtherSelected: isOtherSelected,
                                          resolvedPaymentMethodId:
                                              validMethodId,
                                        ),
                                  child: busy
                                      ? SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: theme.colorScheme.onPrimary,
                                          ),
                                        )
                                      : Text(l10n.transactionSaveButton),
                                ),
                              );
                            },
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  /// Orders categories by usage frequency in real transactions first, then
  /// alphabetically, so the user's most-used categories appear first.
  List<Category> _sortedCategories(
    List<Category> categories,
    List<Transaction> transactions,
  ) {
    if (categories.length <= 1) return categories;
    final counts = <int, int>{};
    for (final tx in transactions) {
      counts[tx.categoryId] = (counts[tx.categoryId] ?? 0) + 1;
    }
    final sorted = List<Category>.of(categories)
      ..sort((Category a, Category b) {
        final byCount = (counts[b.id] ?? 0).compareTo(counts[a.id] ?? 0);
        if (byCount != 0) return byCount;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return sorted;
  }

  Future<void> _openCreateCategory(BuildContext context) async {
    final created = await showCategoryFormDialog(context, type: _categoryType);
    if (created == true && context.mounted) {
      final fresh = context
          .read<CategoriesCubit>()
          .state
          .categories
          .where((Category c) => c.type == _categoryType)
          .toList();
      if (fresh.isNotEmpty) {
        final newest = fresh.reduce((Category a, Category b) =>
            a.id > b.id ? a : b);
        setState(() {
          _categoryId = newest.id;
          _selectedPresetKey = null;
          _isOtherSelected = false;
          _focusOtherField = false;
          _showCategoryError = false;
          _inlineError = null;
        });
      }
    }
  }

  Future<void> _confirmDeleteCategoryOption(
    BuildContext context,
    _CategoryOption option,
    List<Transaction> allTransactions,
  ) async {
    if (option.isOther) return;
    HapticFeedback.mediumImpact();
    final l10n = AppLocalizations.of(context)!;
    final categoriesCubit = context.read<CategoriesCubit>();
    final transactionsCubit = context.read<TransactionsCubit>();

    final saved = option.savedCategory;
    if (saved == null) {
      final preset = option.preset;
      if (preset == null) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: Text(l10n.categoriesDeleteTitle),
          content: Text(l10n.transactionDeleteCategoryConfirm(preset.name)),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.commonDelete),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      await categoriesCubit.hidePreset(preset.key);
      if (!mounted) return;
      setState(() {
        if (_selectedPresetKey == preset.key) {
          _selectedPresetKey = null;
        }
      });
      return;
    }

    final usedByTx = allTransactions
        .where((Transaction t) => t.categoryId == saved.id)
        .length;
    RecurringCubit? recurringCubit;
    var usedByRecurring = 0;
    try {
      recurringCubit = context.read<RecurringCubit>();
      usedByRecurring = recurringCubit.state.rules
          .where((r) => r.categoryId == saved.id)
          .length;
    } catch (_) {
      // RecurringCubit may not be mounted in isolated widget tests.
    }
    final usedBy = usedByTx + usedByRecurring;
    final targets = categoriesCubit.state.moveTargetsFor(saved);
    if (usedBy > 0 && targets.isEmpty) {
      final message = usedByTx > 0
          ? l10n.categoriesDeleteNeedsReplacement(usedByTx)
          : l10n.categoriesDeleteNeedsReplacementRecurring(usedByRecurring);
      final createFirst = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: Text(l10n.categoriesDeleteTitle),
          content: Text(message),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.categoriesAddTitle),
            ),
          ],
        ),
      );
      if (createFirst == true && context.mounted) {
        await showCategoryFormDialog(context, type: saved.type);
      }
      return;
    }

    int? moveToId = usedBy > 0 ? targets.first.id : null;
    final deleteMessage = usedBy == 0
        ? l10n.transactionDeleteCategoryConfirm(saved.name)
        : usedByTx > 0 && usedByRecurring > 0
        ? l10n.categoriesDeleteWithMixedUsage(usedByTx, usedByRecurring)
        : usedByTx > 0
        ? l10n.categoriesDeleteWithTransactions(usedByTx)
        : l10n.categoriesDeleteWithRecurring(usedByRecurring);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setDialogState) =>
            AlertDialog(
              title: Text(l10n.categoriesDeleteTitle),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(deleteMessage),
                  if (usedBy > 0) ...<Widget>[
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      key: ValueKey<int?>(moveToId),
                      initialValue: moveToId,
                      decoration: InputDecoration(
                        labelText: l10n.categoriesMoveTo,
                      ),
                      items: <DropdownMenuItem<int>>[
                        for (final target in targets)
                          DropdownMenuItem<int>(
                            value: target.id,
                            child: Text(target.name),
                          ),
                      ],
                      onChanged: (int? value) =>
                          setDialogState(() => moveToId = value),
                    ),
                  ],
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(l10n.commonCancel),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.error,
                    foregroundColor: Theme.of(context).colorScheme.onError,
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(l10n.commonDelete),
                ),
              ],
            ),
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final matchingPresetKey = findMatchingPresetKey(
      l10n,
      saved.type,
      saved.name,
    );
    final ok = await categoriesCubit.deleteCategory(
      saved.id,
      moveTransactionsToId: moveToId,
    );
    if (!context.mounted) return;
    if (ok) {
      if (usedByTx > 0) {
        await transactionsCubit.refresh();
      }
      if (usedByRecurring > 0 && recurringCubit != null) {
        await recurringCubit.refresh();
      }
      if (matchingPresetKey != null) {
        await categoriesCubit.hidePreset(matchingPresetKey);
      }
      if (!mounted) return;
      setState(() {
        if (_categoryId == saved.id) {
          _categoryId = null;
        }
      });
    } else {
      final code = categoriesCubit.state.errorCode ?? 'error_generic';
      setState(() => _inlineError = periodErrorMessage(l10n, code));
      categoriesCubit.clearError();
    }
  }

  /// Orders payment methods with Cash pinned first (default), followed by
  /// usage frequency across real transactions, then alphabetically.
  List<PaymentMethod> _sortedPaymentMethods(
    List<PaymentMethod> methods,
    List<Transaction> transactions,
  ) {
    if (methods.length <= 1) return methods;
    final counts = <int, int>{};
    for (final tx in transactions) {
      final id = tx.paymentMethodId;
      if (id != null) {
        counts[id] = (counts[id] ?? 0) + 1;
      }
    }
    return List<PaymentMethod>.of(methods)
      ..sort((PaymentMethod a, PaymentMethod b) {
        final aCash = a.type == PaymentMethodType.cash ? 0 : 1;
        final bCash = b.type == PaymentMethodType.cash ? 0 : 1;
        if (aCash != bCash) return aCash.compareTo(bCash);
        final byCount = (counts[b.id] ?? 0).compareTo(counts[a.id] ?? 0);
        if (byCount != 0) return byCount;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
  }

  Future<void> _quickAddPaymentMethodPreset(
    BuildContext context,
    PaymentMethodPreset preset,
  ) async {
    HapticFeedback.selectionClick();
    final cubit = context.read<PaymentMethodsCubit>();
    final ok = await cubit.addPaymentMethod(
      name: preset.name,
      type: preset.type,
    );
    if (!context.mounted || !ok) return;
    final created = cubit.state.methods
        .where(
          (PaymentMethod m) =>
              m.name.trim().toLowerCase() == preset.name.trim().toLowerCase(),
        )
        .firstOrNull;
    if (created != null && mounted) {
      setState(() {
        _paymentMethodId = created.id;
        _paymentMethodManuallyChanged = true;
      });
    }
  }

  Future<void> _openCreatePaymentMethod(BuildContext context) async {
    final created = await showPaymentMethodFormDialog(context);
    if (created == true && context.mounted) {
      final fresh = context.read<PaymentMethodsCubit>().state.methods;
      if (fresh.isNotEmpty) {
        final newest = fresh.reduce((a, b) => a.id > b.id ? a : b);
        setState(() {
          _paymentMethodId = newest.id;
          _paymentMethodManuallyChanged = true;
        });
      }
    }
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        _date = AppDates.startOfDay(picked);
        _inlineError = null;
      });
    }
  }

  Future<void> _pickTime(BuildContext context) async {
    final result = await showAppTimePickerSheet(
      context,
      initialTime: _time ?? TimeOfDay.now(),
      showClear: true,
    );
    if (result != null && mounted) {
      setState(() {
        _time = result.cleared ? null : result.time;
        _timeManuallySet = true;
      });
    }
  }

  Future<void> _save(
    BuildContext context, {
    required List<Category> allTypeCategories,
    required List<PinnedCategoryPreset> remainingPresets,
    required PinnedCategoryPreset? otherPreset,
    required Category? existingOtherCategory,
    required int? selectedCategoryId,
    required String? selectedPresetKey,
    required bool isOtherSelected,
    required int? resolvedPaymentMethodId,
  }) async {
    if (_submitting) return;
    final formValid = _formKey.currentState?.validate() ?? false;
    final hasSelection =
        isOtherSelected ||
        selectedCategoryId != null ||
        selectedPresetKey != null;
    if (!hasSelection) {
      setState(() => _showCategoryError = true);
    }
    if (!formValid || !hasSelection) return;

    setState(() {
      _submitting = true;
      _inlineError = null;
    });

    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<TransactionsCubit>();
    final categoriesCubit = context.read<CategoriesCubit>();
    final periodsCubit = context.read<PeriodsCubit>();
    final defaultOpeningMinor =
        context.read<SettingsCubit>().state.defaultOpeningBalanceMinor;
    final amountMinor = Money.tryParseMajorToMinor(_amountController.text) ?? 0;
    final typedTitle = _titleController.text.trim();
    final effectiveTime = !_isEdit && !_timeManuallySet
        ? TimeOfDay.now()
        : _time;
    final time = effectiveTime == null
        ? null
        : '${effectiveTime.hour.toString().padLeft(2, '0')}:'
            '${effectiveTime.minute.toString().padLeft(2, '0')}';
    final description = _descriptionController.text.trim();
    final notes = _notesController.text.trim();

    try {
      Category? selectedCategory;
      if (selectedCategoryId != null) {
        selectedCategory = allTypeCategories
            .where((Category c) => c.id == selectedCategoryId)
            .firstOrNull;
      } else if (isOtherSelected) {
        selectedCategory = existingOtherCategory;
        if (selectedCategory == null && otherPreset != null) {
          selectedCategory = await _ensurePresetCategory(
            categoriesCubit,
            otherPreset,
          );
        }
      } else if (selectedPresetKey != null) {
        final preset = remainingPresets
            .where((PinnedCategoryPreset p) => p.key == selectedPresetKey)
            .firstOrNull;
        if (preset != null) {
          selectedCategory = await _ensurePresetCategory(
            categoriesCubit,
            preset,
          );
        }
      }

      if (!context.mounted) return;
      if (selectedCategory == null) {
        final code = categoriesCubit.state.errorCode;
        if (code != null) {
          setState(() => _inlineError = periodErrorMessage(l10n, code));
          categoriesCubit.clearError();
        } else {
          setState(() => _showCategoryError = true);
        }
        return;
      }

      final resolvedTitle =
          typedTitle.isNotEmpty ? typedTitle : selectedCategory.name;

      if (widget.existing == null &&
          periodsCubit.state.overview.activePeriod == null) {
        final today = AppDates.startOfDay(DateTime.now());
        final txDay = AppDates.startOfDay(_date);
        final start = txDay.isBefore(today) ? txDay : today;
        final started = await periodsCubit.startFirstPeriod(
          startDate: start,
          endDate: PeriodRules.defaultEndDateFor(start),
          openingBalanceMinor: defaultOpeningMinor,
        );
        if (!context.mounted) return;
        if (!started) {
          final code = periodsCubit.state.errorCode ?? 'error_generic';
          setState(() => _inlineError = periodErrorMessage(l10n, code));
          periodsCubit.clearError();
          return;
        }
      }
      final result = widget.existing == null
          ? await cubit.addTransaction(
              type: _type,
              amountMinor: amountMinor,
              categoryId: selectedCategory.id,
              title: resolvedTitle,
              date: _date,
              description: description.isEmpty ? null : description,
              time: time,
              paymentMethodId: resolvedPaymentMethodId,
              notes: notes.isEmpty ? null : notes,
            )
          : await cubit.updateTransaction(
              id: widget.existing!.id,
              type: _type,
              amountMinor: amountMinor,
              categoryId: selectedCategory.id,
              title: resolvedTitle,
              date: _date,
              description: description.isEmpty ? null : description,
              time: time,
              paymentMethodId: resolvedPaymentMethodId,
              notes: notes.isEmpty ? null : notes,
            );
      if (!context.mounted) return;
      if (result == null) {
        final code = cubit.state.errorCode;
        if (code != null) {
          setState(() => _inlineError = periodErrorMessage(l10n, code));
          cubit.clearError();
        }
        return;
      }
      if (result.wasClosedPeriod) {
        final rootContext = Navigator.of(context, rootNavigator: true).context;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (rootContext.mounted) {
            showWarningSnackBar(
              rootContext,
              l10n.transactionsClosedPeriodWarning,
            );
          }
        });
      }
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<Category?> _ensurePresetCategory(
    CategoriesCubit categoriesCubit,
    PinnedCategoryPreset preset,
  ) => categoriesCubit.ensurePresetCategory(
    name: preset.name,
    type: _categoryType,
    icon: preset.icon,
    color: preset.color,
  );
}

class _AmountField extends StatelessWidget {
  const _AmountField({
    required this.controller,
    required this.currencyCode,
    required this.type,
    required this.label,
    required this.invalidMessage,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String currencyCode;
  final TransactionType type;
  final String label;
  final String invalidMessage;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = switch (type) {
      TransactionType.income => AppTheme.incomeOf(context),
      TransactionType.expense => theme.colorScheme.error,
      TransactionType.savings => theme.colorScheme.primary,
    };
    return TextFormField(
      controller: controller,
      textAlign: TextAlign.center,
      style: theme.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.bold,
        color: accent,
        fontFeatures: AppTheme.tabularFigures,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: '0',
        hintStyle: theme.textTheme.headlineMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
          fontFeatures: AppTheme.tabularFigures,
        ),
        filled: true,
        fillColor: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.5,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        suffixIcon: Padding(
          padding: const EdgeInsetsDirectional.only(end: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  currencyCode,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: const <TextInputFormatter>[AmountInputFormatter()],
      textInputAction: TextInputAction.done,
      onChanged: (_) => onChanged(),
      validator: (String? value) {
        final minor = Money.tryParseMajorToMinor(value ?? '');
        if (minor == null || minor <= 0) {
          return invalidMessage;
        }
        return null;
      },
    );
  }
}

/// Unified representation of one chip in the Add Transaction category grid:
/// either a persisted [Category], a built-in [PinnedCategoryPreset], or the
/// permanent fallback "Other" option.
class _CategoryOption {
  const _CategoryOption._({
    required this.name,
    required this.icon,
    required this.color,
    this.savedCategory,
    this.preset,
    this.isOther = false,
  });

  factory _CategoryOption.saved(Category category) => _CategoryOption._(
    name: category.name,
    icon: category.icon,
    color: category.color,
    savedCategory: category,
  );

  factory _CategoryOption.preset(PinnedCategoryPreset preset) =>
      _CategoryOption._(
        name: preset.name,
        icon: preset.icon,
        color: preset.color,
        preset: preset,
      );

  factory _CategoryOption.other({
    required PinnedCategoryPreset preset,
    Category? savedCategory,
  }) => _CategoryOption._(
    name: savedCategory?.name ?? preset.name,
    icon: savedCategory?.icon ?? preset.icon,
    color: savedCategory?.color ?? preset.color,
    savedCategory: savedCategory,
    preset: preset,
    isOther: true,
  );

  final String name;
  final String icon;
  final int color;
  final Category? savedCategory;
  final PinnedCategoryPreset? preset;
  final bool isOther;
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.regularOptions,
    required this.otherOption,
    required this.selectedCategoryId,
    required this.selectedPresetKey,
    required this.isOtherSelected,
    required this.focusOtherField,
    required this.titleController,
    required this.showAll,
    required this.compactLimit,
    required this.showError,
    required this.type,
    required this.onSelectOption,
    required this.onLongPressOption,
    required this.onToggleShowAll,
    required this.onCreateCategory,
  });

  final List<_CategoryOption> regularOptions;
  final _CategoryOption? otherOption;
  final int? selectedCategoryId;
  final String? selectedPresetKey;
  final bool isOtherSelected;
  final bool focusOtherField;
  final TextEditingController titleController;
  final bool showAll;
  final int compactLimit;
  final bool showError;
  final TransactionType type;
  final ValueChanged<_CategoryOption> onSelectOption;
  final ValueChanged<_CategoryOption> onLongPressOption;
  final VoidCallback onToggleShowAll;
  final VoidCallback onCreateCategory;

  bool _isOptionSelected(_CategoryOption option) {
    if (option.isOther) return isOtherSelected;
    if (option.savedCategory != null) {
      return !isOtherSelected && option.savedCategory!.id == selectedCategoryId;
    }
    if (option.preset != null) {
      return !isOtherSelected &&
          selectedCategoryId == null &&
          option.preset!.key == selectedPresetKey;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final regularLimit = otherOption != null ? compactLimit - 1 : compactLimit;
    final hasOverflow = regularOptions.length > regularLimit;
    final visibleRegular = showAll || !hasOverflow
        ? regularOptions
        : regularOptions.take(regularLimit).toList();

    // Ensure a selected option outside the top N stays visible.
    if (!showAll &&
        hasOverflow &&
        !isOtherSelected &&
        !visibleRegular.any(_isOptionSelected)) {
      final selected = regularOptions.where(_isOptionSelected).firstOrNull;
      if (selected != null && visibleRegular.isNotEmpty) {
        visibleRegular[visibleRegular.length - 1] = selected;
      }
    }

    final visibleItems = <_CategoryOption>[
      ...visibleRegular,
      if (otherOption != null) otherOption!,
    ];
    final totalCount = regularOptions.length + (otherOption != null ? 1 : 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.transactionCategory,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (regularOptions.isNotEmpty)
                    Text(
                      l10n.transactionCategoryLongPressHint,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            if (hasOverflow)
              TextButton(
                onPressed: onToggleShowAll,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(
                  showAll
                      ? l10n.transactionFewerCategories
                      : '${l10n.transactionAllCategories} ($totalCount)',
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (visibleItems.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              l10n.transactionNoCategoriesForType,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              const spacing = 8.0;
              final columns = constraints.maxWidth >= 340 ? 4 : 3;
              final itemWidth =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              final accentColor = switch (type) {
                TransactionType.income => AppTheme.incomeOf(context),
                TransactionType.expense => theme.colorScheme.error,
                TransactionType.savings => theme.colorScheme.primary,
              };
              final selectedBackground = switch (type) {
                TransactionType.income => AppTheme.incomeSoftOf(context),
                TransactionType.expense => AppTheme.expenseSoftOf(context),
                TransactionType.savings => theme.colorScheme.primaryContainer,
              };
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: <Widget>[
                  for (final option in visibleItems)
                    SizedBox(
                      width: itemWidth,
                      child: _CategoryChipTile(
                        name: option.name,
                        iconName: option.icon,
                        colorValue: option.color,
                        selected: _isOptionSelected(option),
                        accentColor: accentColor,
                        selectedBackground: selectedBackground,
                        onTap: () => onSelectOption(option),
                        onLongPress: option.isOther
                            ? null
                            : () => onLongPressOption(option),
                      ),
                    ),
                ],
              );
            },
          ),
        if (isOtherSelected) ...<Widget>[
          const SizedBox(height: 12),
          TextFormField(
            controller: titleController,
            autofocus: focusOtherField,
            inputFormatters: const <TextInputFormatter>[
              DigitNormalizingFormatter(),
            ],
            decoration: InputDecoration(
              labelText: l10n.transactionOtherItemLabel,
              hintText: l10n.transactionOtherItemHint,
              prefixIcon: const Icon(Icons.edit_note_rounded, size: 20),
              isDense: true,
            ),
            textInputAction: TextInputAction.done,
          ),
        ],
        if (showError)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.errorTransactionCategoryRequired,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        const SizedBox(height: 10),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            onPressed: onCreateCategory,
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(l10n.transactionAddCategory),
          ),
        ),
      ],
    );
  }
}

class _CategoryChipTile extends StatelessWidget {
  const _CategoryChipTile({
    required this.name,
    required this.iconName,
    required this.colorValue,
    required this.selected,
    required this.accentColor,
    required this.selectedBackground,
    required this.onTap,
    this.onLongPress,
  });

  final String name;
  final String iconName;
  final int colorValue;
  final bool selected;
  final Color accentColor;
  final Color selectedBackground;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final categoryColor = AppTheme.categoryColorOf(context, colorValue);
    final categorySoft = AppTheme.categorySoftOf(context, colorValue);
    return Material(
      color: selected
          ? selectedBackground
          : theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? accentColor : theme.colorScheme.outlineVariant,
          width: selected ? 1.6 : 1.1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: selected
                      ? accentColor.withValues(alpha: isDark ? 0.24 : 0.16)
                      : categorySoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (selected ? accentColor : categoryColor).withValues(
                      alpha: isDark ? 0.42 : 0.28,
                    ),
                    width: 1,
                  ),
                ),
                child: Icon(
                  CategoryIcons.fromName(iconName),
                  size: 20,
                  color: selected ? accentColor : categoryColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected
                      ? accentColor
                      : theme.colorScheme.onSurface,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickPaymentMethodSelector extends StatelessWidget {
  const _QuickPaymentMethodSelector({
    required this.methods,
    required this.quickPresets,
    required this.selectedId,
    required this.isDefaultSelected,
    required this.onSelected,
    required this.onQuickAddPreset,
    required this.onCreatePaymentMethod,
  });

  final List<PaymentMethod> methods;
  final List<PaymentMethodPreset> quickPresets;
  final int? selectedId;
  final bool isDefaultSelected;
  final ValueChanged<int> onSelected;
  final ValueChanged<PaymentMethodPreset> onQuickAddPreset;
  final VoidCallback onCreatePaymentMethod;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              l10n.transactionPaymentMethod,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (isDefaultSelected) ...<Widget>[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.incomeSoftOf(context),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  l10n.paymentMethodDefaultTag,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppTheme.incomeOf(context),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            const Spacer(),
            TextButton.icon(
              onPressed: onCreatePaymentMethod,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              ),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: Text(l10n.commonAdd),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              for (final method in methods) ...<Widget>[
                (() {
                  final isSelected = selectedId == method.id;
                  final mColor = AppTheme.categoryColorOf(
                    context,
                    CategoryIcons.paymentMethodColor(method.type.name),
                  );
                  final mSoft = AppTheme.categorySoftOf(
                    context,
                    CategoryIcons.paymentMethodColor(method.type.name),
                  );
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      avatar: Icon(
                        CategoryIcons.paymentMethodIcon(method.type.name),
                        size: 16,
                        color: mColor,
                      ),
                      label: Text(method.name),
                      selected: isSelected,
                      showCheckmark: false,
                      selectedColor: mSoft,
                      backgroundColor: isDark
                          ? theme.colorScheme.surfaceContainerLow
                          : theme.colorScheme.surface,
                      side: BorderSide(
                        color: isSelected
                            ? mColor
                            : theme.colorScheme.outlineVariant,
                        width: isSelected ? 1.6 : 1,
                      ),
                      labelStyle: theme.textTheme.labelMedium?.copyWith(
                        color: isSelected
                            ? mColor
                            : theme.colorScheme.onSurface,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                      onSelected: (_) => onSelected(method.id),
                    ),
                  );
                })(),
              ],
              for (final preset in quickPresets)
                (() {
                  final pColor = AppTheme.categoryColorOf(
                    context,
                    CategoryIcons.paymentMethodColor(preset.type.name),
                  );
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ActionChip(
                      avatar: Icon(
                        Icons.add_circle_outline_rounded,
                        size: 16,
                        color: pColor,
                      ),
                      label: Text(preset.name),
                      backgroundColor: isDark
                          ? theme.colorScheme.surfaceContainerLow
                          : theme.colorScheme.surfaceContainerLowest,
                      side: BorderSide(
                        color: pColor.withValues(alpha: isDark ? 0.42 : 0.34),
                      ),
                      labelStyle: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                      onPressed: () => onQuickAddPreset(preset),
                    ),
                  );
                })(),
            ],
          ),
        ),
      ],
    );
  }
}

class _AdditionalDetailsSection extends StatelessWidget {
  const _AdditionalDetailsSection({
    required this.expanded,
    required this.showTitleField,
    required this.onToggle,
    required this.dateLabel,
    required this.collapsedSummary,
    required this.timeLabel,
    required this.hasTime,
    required this.titleController,
    required this.descriptionController,
    required this.notesController,
    required this.onPickDate,
    required this.onPickTime,
    required this.onClearTime,
  });

  final bool expanded;
  final bool showTitleField;
  final VoidCallback onToggle;
  final String dateLabel;
  final String collapsedSummary;
  final String timeLabel;
  final bool hasTime;
  final TextEditingController titleController;
  final TextEditingController descriptionController;
  final TextEditingController notesController;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;
  final VoidCallback onClearTime;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.tune_outlined,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.transactionAdditionalDetails,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (!expanded)
                    Flexible(
                      flex: 0,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 140),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(end: 4),
                          child: Text(
                            collapsedSummary,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                  Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (showTitleField) ...<Widget>[
                    TextFormField(
                      controller: titleController,
                      inputFormatters: const <TextInputFormatter>[
                        DigitNormalizingFormatter(),
                      ],
                      decoration: InputDecoration(
                        labelText: l10n.transactionTitleField,
                        hintText: l10n.transactionTitleOptionalHint,
                        isDense: true,
                      ),
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: descriptionController,
                    inputFormatters: const <TextInputFormatter>[
                      DigitNormalizingFormatter(),
                    ],
                    decoration: InputDecoration(
                      labelText: l10n.transactionDescription,
                      isDense: true,
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _DateTimeSelectorCard(
                          icon: Icons.calendar_today_rounded,
                          label: l10n.transactionDate,
                          value: dateLabel,
                          onTap: onPickDate,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DateTimeSelectorCard(
                          icon: Icons.schedule_rounded,
                          label: l10n.transactionTime,
                          value: timeLabel,
                          onTap: onPickTime,
                          onClear: hasTime ? onClearTime : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: notesController,
                    inputFormatters: const <TextInputFormatter>[
                      DigitNormalizingFormatter(),
                    ],
                    decoration: InputDecoration(
                      labelText: l10n.transactionNotes,
                      isDense: true,
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DateTimeSelectorCard extends StatelessWidget {
  const _DateTimeSelectorCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.inputDecorationTheme.fillColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.colorScheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          child: Row(
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 16, color: theme.colorScheme.primary),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              if (onClear != null)
                GestureDetector(
                  onTap: onClear,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.error.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.error_outline, size: 18, color: theme.colorScheme.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
