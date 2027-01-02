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
import '../../../../domain/entities/recurring_transaction.dart';
import '../../../../domain/entities/transaction.dart';
import '../../../../domain/repositories/recurring_repository.dart';
import '../../../categories/presentation/cubit/categories_cubit.dart';
import '../../../categories/presentation/cubit/categories_state.dart';
import '../../../categories/presentation/widgets/category_form_dialog.dart';
import '../../../common/widgets/app_snack_bar.dart';
import '../../../common/widgets/type_toggle.dart';
import '../../../payment_methods/presentation/cubit/payment_methods_cubit.dart';
import '../../../payment_methods/presentation/cubit/payment_methods_state.dart';
import '../../../payment_methods/presentation/widgets/payment_method_form_dialog.dart';
import '../../../periods/presentation/widgets/period_error_text.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../transactions/presentation/widgets/pinned_category_presets.dart';
import '../cubit/recurring_cubit.dart';
import '../cubit/recurring_state.dart';

/// Streamlined form to add or edit a recurring transaction.
///
/// Mirrors the fast Soft-Minimal flow of Add Transaction:
/// 1. Expense / Income toggle
/// 2. Prominent amount field with currency badge
/// 3. 1-tap frequency pills (Daily / Weekly / Monthly / Yearly)
/// 4. Optional title (defaults to category name) with quick suggestions
/// 5. 1-tap category grid (saved categories + quick presets + New category)
/// 6. Collapsible schedule & payment details (start date, end date, method)
///
/// Pops with [GenerationResult] on save, or null when cancelled or deleted.
class AddEditRecurringPage extends StatefulWidget {
  const AddEditRecurringPage({
    super.key,
    this.existing,
    this.initialType,
    this.initialTitle,
    this.initialFrequency,
    this.initialPresetKey,
  });

  final RecurringTransaction? existing;
  final TransactionType? initialType;
  final String? initialTitle;
  final RecurrenceFrequency? initialFrequency;
  final String? initialPresetKey;

  @override
  State<AddEditRecurringPage> createState() => _AddEditRecurringPageState();
}

class _AddEditRecurringPageState extends State<AddEditRecurringPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();

  late TransactionType _type;
  int? _categoryId;
  String? _selectedPresetKey;
  int? _paymentMethodId;
  bool _paymentMethodManuallyChanged = false;
  late RecurrenceFrequency _frequency;
  DateTime _startDate = AppDates.startOfDay(DateTime.now());
  DateTime? _endDate;
  bool _showScheduleDetails = false;
  bool _showCategoryError = false;
  bool _submitting = false;

  bool get _isEdit => widget.existing != null;

  CategoryType get _categoryType => _type == TransactionType.income
      ? CategoryType.income
      : CategoryType.expense;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _type = existing.type;
      _titleController.text = existing.title;
      _amountController.text = Money.formatEditable(existing.amountMinor);
      _categoryId = existing.categoryId;
      _paymentMethodId = existing.paymentMethodId;
      _paymentMethodManuallyChanged = true;
      _frequency = existing.frequency;
      _startDate = existing.startDate;
      _endDate = existing.endDate;
      _showScheduleDetails = true;
    } else {
      _type = widget.initialType ?? TransactionType.expense;
      _titleController.text = widget.initialTitle ?? '';
      _frequency = widget.initialFrequency ?? RecurrenceFrequency.monthly;
      _selectedPresetKey = widget.initialPresetKey;
      _showScheduleDetails = false;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final dateFormat = DateFormat.yMMMd(locale);
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    final isIncome = _type == TransactionType.income;
    final typeAccent = isIncome
        ? AppTheme.incomeOf(context)
        : theme.colorScheme.error;
    final typeSoft = isIncome
        ? AppTheme.incomeSoftOf(context)
        : AppTheme.expenseSoftOf(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEdit ? l10n.recurringEditTitle : l10n.recurringAddTitle,
        ),
        actions: <Widget>[
          if (_isEdit)
            IconButton(
              icon: Icon(
                Icons.delete_outline,
                color: theme.colorScheme.error,
              ),
              tooltip: l10n.commonDelete,
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: BlocListener<RecurringCubit, RecurringState>(
        listener: (BuildContext context, RecurringState state) {
          if (state.errorCode != null) {
            showErrorSnackBar(
              context,
              periodErrorMessage(l10n, state.errorCode!),
            );
            context.read<RecurringCubit>().clearError();
          }
        },
        child: BlocBuilder<CategoriesCubit, CategoriesState>(
          builder: (BuildContext context, CategoriesState catState) {
            final savedCategories = catState.categories
                .where((Category c) => c.type == _categoryType)
                .toList();
            final presets = visiblePresetsFor(
              l10n,
              _categoryType,
              savedCategories,
              catState.hiddenPresetKeys,
            );

            // Resolve initial preset key to a saved category if it already
            // exists in the database (e.g. after previous usage).
            var effectiveCategoryId =
                _categoryId != null &&
                    savedCategories.any((Category c) => c.id == _categoryId)
                ? _categoryId
                : null;
            String? effectivePresetKey;
            if (effectiveCategoryId == null && _selectedPresetKey != null) {
              final matchingPreset = presets
                  .where(
                    (PinnedCategoryPreset p) => p.key == _selectedPresetKey,
                  )
                  .firstOrNull;
              if (matchingPreset != null) {
                effectivePresetKey = matchingPreset.key;
              } else {
                final templatePreset = pinnedCategoriesFor(
                  l10n,
                  _categoryType,
                ).where((p) => p.key == _selectedPresetKey).firstOrNull;
                if (templatePreset != null) {
                  final normalized = templatePreset.name.trim().toLowerCase();
                  effectiveCategoryId = savedCategories
                      .where(
                        (Category c) =>
                            c.name.trim().toLowerCase() == normalized,
                      )
                      .firstOrNull
                      ?.id;
                }
              }
            }

            final options = <_RecurringCategoryOption>[
              for (final c in savedCategories) _RecurringCategoryOption.saved(c),
              for (final p in presets) _RecurringCategoryOption.preset(p),
            ];

            return BlocBuilder<PaymentMethodsCubit, PaymentMethodsState>(
              builder: (BuildContext context, PaymentMethodsState pmState) {
                final methods = pmState.activeMethods;
                final defaultCashId = !_isEdit && !_paymentMethodManuallyChanged
                    ? methods
                          .where((PaymentMethod m) =>
                              m.type == PaymentMethodType.cash)
                          .firstOrNull
                          ?.id
                    : null;
                final effectivePaymentMethodId =
                    _paymentMethodManuallyChanged || _isEdit
                        ? _paymentMethodId
                        : (_paymentMethodId ?? defaultCashId);
                final validMethodId =
                    effectivePaymentMethodId != null &&
                        methods.any((m) => m.id == effectivePaymentMethodId)
                    ? effectivePaymentMethodId
                    : null;
                final selectedMethodName = validMethodId == null
                    ? null
                    : methods
                          .where((PaymentMethod m) => m.id == validMethodId)
                          .firstOrNull
                          ?.name;

                final today = AppDates.startOfDay(DateTime.now());
                final isStartToday = AppDates.startOfDay(_startDate) == today;
                final startSummary = isStartToday
                    ? l10n.recurringStartsToday
                    : AppDates.format(dateFormat, _startDate);
                final collapsedSummary = <String>[
                  startSummary,
                  if (_endDate != null) AppDates.format(dateFormat, _endDate!),
                  if (selectedMethodName != null) selectedMethodName,
                ].join(' • ');

                return Column(
                  children: <Widget>[
                    Expanded(
                      child: Form(
                        key: _formKey,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          children: <Widget>[
                            TypeToggle(
                              selected: _type,
                              onChanged: (TransactionType type) {
                                if (type == _type) return;
                                setState(() {
                                  _type = type;
                                  _categoryId = null;
                                  _selectedPresetKey = null;
                                  _showCategoryError = false;
                                });
                              },
                              expenseLabel: l10n.transactionsFilterExpense,
                              incomeLabel: l10n.transactionsFilterIncome,
                            ),
                            const SizedBox(height: 16),
                            _RecurringAmountField(
                              controller: _amountController,
                              currencyCode: currencyCode,
                              accentColor: typeAccent,
                              label: l10n.recurringAmount,
                              invalidMessage: l10n.errorRecurringAmountInvalid,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              l10n.recurringFrequency,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _FrequencySelector(
                              selected: _frequency,
                              accentColor: typeAccent,
                              selectedBg: typeSoft,
                              onChanged: (RecurrenceFrequency freq) =>
                                  setState(() => _frequency = freq),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _titleController,
                              decoration: InputDecoration(
                                labelText: l10n.recurringTitleField,
                                hintText: l10n.transactionTitleOptionalHint,
                                isDense: true,
                              ),
                              inputFormatters: const <TextInputFormatter>[
                                DigitNormalizingFormatter(),
                              ],
                              textInputAction: TextInputAction.done,
                            ),
                            if (!_isEdit) ...<Widget>[
                              const SizedBox(height: 8),
                              _QuickTitleChips(
                                type: _type,
                                onSelect:
                                    (String title, String? suggestedPresetKey) {
                                      setState(() {
                                        _titleController.text = title;
                                        if (effectiveCategoryId == null &&
                                            effectivePresetKey == null &&
                                            suggestedPresetKey != null) {
                                          _selectedPresetKey =
                                              suggestedPresetKey;
                                          _showCategoryError = false;
                                        }
                                      });
                                    },
                              ),
                            ],
                            const SizedBox(height: 18),
                            _RecurringCategoryGrid(
                              options: options,
                              selectedCategoryId: effectiveCategoryId,
                              selectedPresetKey: effectivePresetKey,
                              accentColor: typeAccent,
                              selectedBg: typeSoft,
                              showError: _showCategoryError,
                              onSelect: (_RecurringCategoryOption option) {
                                setState(() {
                                  if (option.savedCategory != null) {
                                    _categoryId = option.savedCategory!.id;
                                    _selectedPresetKey = null;
                                  } else if (option.preset != null) {
                                    _categoryId = null;
                                    _selectedPresetKey = option.preset!.key;
                                  }
                                  _showCategoryError = false;
                                });
                              },
                              onCreateCategory: () =>
                                  _openCreateCategory(context),
                            ),
                            const SizedBox(height: 16),
                            _SchedulePaymentSection(
                              expanded: _showScheduleDetails,
                              collapsedSummary: collapsedSummary,
                              startDate: _startDate,
                              endDate: _endDate,
                              dateFormat: dateFormat,
                              paymentMethods: methods,
                              selectedPaymentMethodId: validMethodId,
                              onToggle: () => setState(
                                () => _showScheduleDetails =
                                    !_showScheduleDetails,
                              ),
                              onPickStartDate: () => _pickStartDate(context),
                              onSetStartDate: (DateTime date) =>
                                  setState(() => _startDate = date),
                              onPickEndDate: () => _pickEndDate(context),
                              onClearEndDate: () =>
                                  setState(() => _endDate = null),
                              onPaymentMethodChanged: (int? value) =>
                                  setState(() {
                                    _paymentMethodId = value;
                                    _paymentMethodManuallyChanged = true;
                                  }),
                              onCreatePaymentMethod: () =>
                                  _openCreatePaymentMethod(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                        child: BlocBuilder<RecurringCubit, RecurringState>(
                          builder:
                              (BuildContext context, RecurringState recState) {
                                final busy = recState.isSaving || _submitting;
                                return SizedBox(
                                  width: double.infinity,
                                  height: 50,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: typeAccent,
                                      foregroundColor:
                                          theme.colorScheme.onPrimary,
                                    ),
                                    onPressed: busy
                                        ? null
                                        : () => _save(
                                            savedCategories: savedCategories,
                                            presets: presets,
                                            selectedCategoryId:
                                                effectiveCategoryId,
                                            selectedPresetKey:
                                                effectivePresetKey,
                                            resolvedPaymentMethodId:
                                                validMethodId,
                                          ),
                                    child: busy
                                        ? SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color:
                                                  theme.colorScheme.onPrimary,
                                            ),
                                          )
                                        : Text(l10n.commonSave),
                                  ),
                                );
                              },
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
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
        final newest = fresh.reduce(
          (Category a, Category b) => a.id > b.id ? a : b,
        );
        setState(() {
          _categoryId = newest.id;
          _selectedPresetKey = null;
          _showCategoryError = false;
        });
      }
    }
  }

  Future<void> _openCreatePaymentMethod(BuildContext context) async {
    final created = await showPaymentMethodFormDialog(context);
    if (created == true && context.mounted) {
      final fresh = context.read<PaymentMethodsCubit>().state.methods;
      if (fresh.isNotEmpty) {
        final newest = fresh.reduce((a, b) => a.id > b.id ? a : b);
        setState(() => _paymentMethodId = newest.id);
      }
    }
  }

  Future<void> _pickStartDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365 * 5)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null && mounted) {
      setState(() => _startDate = AppDates.startOfDay(picked));
    }
  }

  Future<void> _pickEndDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate,
      firstDate: _startDate,
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null && mounted) {
      setState(() => _endDate = AppDates.startOfDay(picked));
    }
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.recurringDeleteTitle),
        content: Text(l10n.recurringDeleteBody),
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
    final ok = await context.read<RecurringCubit>().deleteRule(existing.id);
    if (!mounted) return;
    if (ok) {
      showInfoSnackBar(context, l10n.recurringDeleted);
      Navigator.of(context).pop();
    }
  }

  Future<void> _save({
    required List<Category> savedCategories,
    required List<PinnedCategoryPreset> presets,
    required int? selectedCategoryId,
    required String? selectedPresetKey,
    required int? resolvedPaymentMethodId,
  }) async {
    if (_submitting) return;
    final l10n = AppLocalizations.of(context)!;
    final formValid = _formKey.currentState?.validate() ?? false;
    final hasCategory =
        selectedCategoryId != null || selectedPresetKey != null;
    if (!hasCategory) {
      setState(() => _showCategoryError = true);
    }
    if (!formValid || !hasCategory) return;

    final amountMinor = Money.tryParseMajorToMinor(_amountController.text);
    if (amountMinor == null || amountMinor <= 0) return;

    if (_endDate != null && _endDate!.isBefore(_startDate)) {
      showErrorSnackBar(
        context,
        periodErrorMessage(l10n, 'recurring_end_before_start'),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      Category? resolvedCategory;
      if (selectedCategoryId != null) {
        resolvedCategory = savedCategories
            .where((Category c) => c.id == selectedCategoryId)
            .firstOrNull;
      } else if (selectedPresetKey != null) {
        final preset = presets
            .where((PinnedCategoryPreset p) => p.key == selectedPresetKey)
            .firstOrNull;
        if (preset != null) {
          final categoriesCubit = context.read<CategoriesCubit>();
          resolvedCategory = await categoriesCubit.ensurePresetCategory(
            name: preset.name,
            type: _categoryType,
            icon: preset.icon,
            color: preset.color,
          );
          if (!mounted) return;
          if (resolvedCategory == null) {
            showErrorSnackBar(
              context,
              periodErrorMessage(
                l10n,
                categoriesCubit.state.errorCode ?? 'error_generic',
              ),
            );
            categoriesCubit.clearError();
            return;
          }
        }
      }

      if (resolvedCategory == null) {
        setState(() => _showCategoryError = true);
        return;
      }

      final typedTitle = _titleController.text.trim();
      final resolvedTitle = typedTitle.isNotEmpty
          ? typedTitle
          : resolvedCategory.name;

      final cubit = context.read<RecurringCubit>();
      final result = await cubit.saveRule(
        id: widget.existing?.id,
        type: _type,
        title: resolvedTitle,
        amountMinor: amountMinor,
        categoryId: resolvedCategory.id,
        paymentMethodId: resolvedPaymentMethodId,
        frequency: _frequency,
        startDate: _startDate,
        endDate: _endDate,
      );
      if (!mounted) return;
      if (result != null) {
        Navigator.of(context).pop<GenerationResult>(result);
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }
}

class _RecurringAmountField extends StatelessWidget {
  const _RecurringAmountField({
    required this.controller,
    required this.currencyCode,
    required this.accentColor,
    required this.label,
    required this.invalidMessage,
  });

  final TextEditingController controller;
  final String currencyCode;
  final Color accentColor;
  final String label;
  final String invalidMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TextFormField(
      controller: controller,
      textAlign: TextAlign.center,
      style: theme.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.bold,
        color: accentColor,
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
      textInputAction: TextInputAction.next,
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

class _FrequencySelector extends StatelessWidget {
  const _FrequencySelector({
    required this.selected,
    required this.accentColor,
    required this.selectedBg,
    required this.onChanged,
  });

  final RecurrenceFrequency selected;
  final Color accentColor;
  final Color selectedBg;
  final ValueChanged<RecurrenceFrequency> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final options = <(RecurrenceFrequency, String)>[
      (RecurrenceFrequency.daily, l10n.recurringFrequencyDaily),
      (RecurrenceFrequency.weekly, l10n.recurringFrequencyWeekly),
      (RecurrenceFrequency.monthly, l10n.recurringFrequencyMonthly),
      (RecurrenceFrequency.yearly, l10n.recurringFrequencyYearly),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          for (var i = 0; i < options.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Material(
                color: selected == options[i].$1
                    ? selectedBg
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onChanged(options[i].$1),
                  child: Container(
                    height: 38,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      options[i].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: selected == options[i].$1
                            ? accentColor
                            : theme.colorScheme.onSurfaceVariant,
                        fontWeight: selected == options[i].$1
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickTitleChips extends StatelessWidget {
  const _QuickTitleChips({required this.type, required this.onSelect});

  final TransactionType type;
  final void Function(String title, String? suggestedPresetKey) onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final suggestions = type == TransactionType.income
        ? <(String, String)>[
            (l10n.recurringTemplateSalary, 'income:salary'),
            (l10n.suggestedCatFreelance, 'income:freelance'),
            (l10n.suggestedCatExtraIncome, 'income:extra_income'),
          ]
        : <(String, String)>[
            (l10n.recurringTemplateRent, 'expense:bills'),
            (l10n.recurringTemplateInternet, 'expense:bills'),
            (l10n.recurringTemplateSubscription, 'expense:bills'),
            (l10n.recurringTemplateGym, 'expense:health'),
          ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (var i = 0; i < suggestions.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 6),
            ActionChip(
              visualDensity: VisualDensity.compact,
              label: Text(suggestions[i].$1),
              onPressed: () =>
                  onSelect(suggestions[i].$1, suggestions[i].$2),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecurringCategoryOption {
  const _RecurringCategoryOption._({
    required this.name,
    required this.icon,
    required this.color,
    this.savedCategory,
    this.preset,
  });

  factory _RecurringCategoryOption.saved(Category category) =>
      _RecurringCategoryOption._(
        name: category.name,
        icon: category.icon,
        color: category.color,
        savedCategory: category,
      );

  factory _RecurringCategoryOption.preset(PinnedCategoryPreset preset) =>
      _RecurringCategoryOption._(
        name: preset.name,
        icon: preset.icon,
        color: preset.color,
        preset: preset,
      );

  final String name;
  final String icon;
  final int color;
  final Category? savedCategory;
  final PinnedCategoryPreset? preset;
}

class _RecurringCategoryGrid extends StatelessWidget {
  const _RecurringCategoryGrid({
    required this.options,
    required this.selectedCategoryId,
    required this.selectedPresetKey,
    required this.accentColor,
    required this.selectedBg,
    required this.showError,
    required this.onSelect,
    required this.onCreateCategory,
  });

  final List<_RecurringCategoryOption> options;
  final int? selectedCategoryId;
  final String? selectedPresetKey;
  final Color accentColor;
  final Color selectedBg;
  final bool showError;
  final ValueChanged<_RecurringCategoryOption> onSelect;
  final VoidCallback onCreateCategory;

  bool _isSelected(_RecurringCategoryOption option) {
    if (option.savedCategory != null) {
      return option.savedCategory!.id == selectedCategoryId;
    }
    if (option.preset != null) {
      return selectedCategoryId == null &&
          option.preset!.key == selectedPresetKey;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.recurringCategory,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: onCreateCategory,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(l10n.transactionAddCategory),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (options.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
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
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: <Widget>[
                  for (final option in options) ...<Widget>[
                    (() {
                      final selected = _isSelected(option);
                      final catColor = AppTheme.categoryColorOf(
                        context,
                        option.color,
                      );
                      final catSoft = AppTheme.categorySoftOf(
                        context,
                        option.color,
                      );
                      return SizedBox(
                        width: itemWidth,
                        child: Material(
                          color: selected
                              ? selectedBg
                              : theme.colorScheme.surfaceContainerHighest,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: selected
                                  ? accentColor
                                  : theme.colorScheme.outlineVariant,
                              width: selected ? 1.5 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => onSelect(option),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 10,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? accentColor.withValues(alpha: 0.16)
                                          : catSoft,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      CategoryIcons.fromName(option.icon),
                                      size: 18,
                                      color: selected ? accentColor : catColor,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    option.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: selected
                                              ? accentColor
                                              : theme.colorScheme.onSurface,
                                          fontWeight: selected
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    })(),
                  ],
                ],
              );
            },
          ),
        if (showError)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.errorRecurringCategoryRequired,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}

class _SchedulePaymentSection extends StatelessWidget {
  const _SchedulePaymentSection({
    required this.expanded,
    required this.collapsedSummary,
    required this.startDate,
    required this.endDate,
    required this.dateFormat,
    required this.paymentMethods,
    required this.selectedPaymentMethodId,
    required this.onToggle,
    required this.onPickStartDate,
    required this.onSetStartDate,
    required this.onPickEndDate,
    required this.onClearEndDate,
    required this.onPaymentMethodChanged,
    required this.onCreatePaymentMethod,
  });

  final bool expanded;
  final String collapsedSummary;
  final DateTime startDate;
  final DateTime? endDate;
  final DateFormat dateFormat;
  final List<PaymentMethod> paymentMethods;
  final int? selectedPaymentMethodId;
  final VoidCallback onToggle;
  final VoidCallback onPickStartDate;
  final ValueChanged<DateTime> onSetStartDate;
  final VoidCallback onPickEndDate;
  final VoidCallback onClearEndDate;
  final ValueChanged<int?> onPaymentMethodChanged;
  final VoidCallback onCreatePaymentMethod;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final today = AppDates.startOfDay(DateTime.now());
    final nextMonthFirst = DateTime(today.year, today.month + 1, 1);
    final startDay = AppDates.startOfDay(startDate);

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
                    Icons.event_repeat_outlined,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.recurringScheduleDetails,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (!expanded)
                    Flexible(
                      flex: 0,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 150),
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
                  ListTile(
                    dense: true,
                    tileColor: theme.inputDecorationTheme.fillColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: theme.colorScheme.outline),
                    ),
                    title: Text(l10n.recurringStartDate),
                    subtitle: Text(AppDates.format(dateFormat, startDate)),
                    trailing: Icon(
                      Icons.calendar_month_outlined,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    onTap: onPickStartDate,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: <Widget>[
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(l10n.recurringStartToday),
                        selected: startDay == today,
                        onSelected: (_) => onSetStartDate(today),
                      ),
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(l10n.recurringStartNextMonth),
                        selected: startDay == nextMonthFirst,
                        onSelected: (_) => onSetStartDate(nextMonthFirst),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    dense: true,
                    tileColor: theme.inputDecorationTheme.fillColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: theme.colorScheme.outline),
                    ),
                    title: Text(l10n.recurringEndDate),
                    subtitle: Text(
                      endDate == null
                          ? l10n.recurringEndDateNone
                          : AppDates.format(dateFormat, endDate!),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (endDate != null)
                          IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            tooltip: l10n.recurringEndDateNone,
                            onPressed: onClearEndDate,
                          ),
                        Icon(
                          Icons.calendar_month_outlined,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                      ],
                    ),
                    onTap: onPickEndDate,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int?>(
                    key: ValueKey<int?>(selectedPaymentMethodId),
                    initialValue: selectedPaymentMethodId,
                    decoration: InputDecoration(
                      labelText: l10n.recurringPaymentMethod,
                      isDense: true,
                    ),
                    items: <DropdownMenuItem<int?>>[
                      DropdownMenuItem<int?>(
                        child: Text(l10n.transactionPaymentMethodNone),
                      ),
                      for (final method in paymentMethods)
                        DropdownMenuItem<int?>(
                          value: method.id,
                          child: Text(method.name),
                        ),
                    ],
                    onChanged: onPaymentMethodChanged,
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: onCreatePaymentMethod,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.paymentMethodsAddTitle),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
