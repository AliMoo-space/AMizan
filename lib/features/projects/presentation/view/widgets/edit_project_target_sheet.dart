import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:amizan/l10n/app_localizations.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/digits.dart';
import '../../../../../core/utils/money.dart';
import '../../../../common/widgets/app_snack_bar.dart';
import '../../../../periods/presentation/widgets/period_error_text.dart';
import '../../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../domain/entities/project_summary.dart';
import '../../manager/projects_cubit.dart';

/// Outcome returned by [showEditProjectTargetSheet].
enum ProjectTargetEditResult { updated, cleared }

enum _TargetEditMode { direct, increase, decrease }

/// Opens a responsive modal to set, adjust (+ / -), or clear an active
/// project's agreed total value (`targetAmountMinor`) with live
/// remaining-from-client preview.
///
/// Renders as a keyboard-aware scrollable Modal Bottom Sheet on phones
/// (`width < 600`) and as a centered Dialog on wider screens (`width >= 600`).
Future<ProjectTargetEditResult?> showEditProjectTargetSheet(
  BuildContext context, {
  required ProjectSummary summary,
}) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= 600) {
    return showDialog<ProjectTargetEditResult>(
      context: context,
      builder: (BuildContext dialogContext) {
        final media = MediaQuery.of(dialogContext);
        final availableHeight =
            (media.size.height - media.viewInsets.bottom - 48)
                .clamp(280.0, media.size.height);
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 20,
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 480,
              maxHeight: availableHeight * 0.92,
            ),
            child: _EditProjectTargetSheet(
              summary: summary,
              isBottomSheet: false,
            ),
          ),
        );
      },
    );
  }

  return showModalBottomSheet<ProjectTargetEditResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    constraints: const BoxConstraints(maxWidth: 540),
    builder: (BuildContext sheetContext) {
      final theme = Theme.of(sheetContext);
      final media = MediaQuery.of(sheetContext);
      final bottomInset = media.viewInsets.bottom;
      final availableHeight =
          (media.size.height - media.padding.top - bottomInset)
              .clamp(240.0, media.size.height);
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: availableHeight * 0.92),
          child: Material(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            clipBehavior: Clip.antiAlias,
            child: _EditProjectTargetSheet(
              summary: summary,
              isBottomSheet: true,
            ),
          ),
        ),
      );
    },
  );
}

class _EditProjectTargetSheet extends StatefulWidget {
  const _EditProjectTargetSheet({
    required this.summary,
    required this.isBottomSheet,
  });

  final ProjectSummary summary;
  final bool isBottomSheet;

  @override
  State<_EditProjectTargetSheet> createState() =>
      _EditProjectTargetSheetState();
}

class _EditProjectTargetSheetState extends State<_EditProjectTargetSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  _TargetEditMode _mode = _TargetEditMode.direct;
  bool _submitting = false;

  int? get _currentTargetMinor => widget.summary.project.targetAmountMinor;
  int get _collectedMinor => widget.summary.totalIncomeMinor;
  bool get _hasExistingTarget => _currentTargetMinor != null;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: _currentTargetMinor == null
          ? ''
          : Money.formatEditable(_currentTargetMinor!),
    );
    _amountController.addListener(_onAmountChanged);
  }

  @override
  void dispose() {
    _amountController.removeListener(_onAmountChanged);
    _amountController.dispose();
    super.dispose();
  }

  void _onAmountChanged() {
    if (mounted) setState(() {});
  }

  void _selectMode(_TargetEditMode next) {
    if (next == _mode) return;
    setState(() {
      _mode = next;
      if (next == _TargetEditMode.direct && _currentTargetMinor != null) {
        final formatted = Money.formatEditable(_currentTargetMinor!);
        _amountController.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      } else {
        _amountController.clear();
      }
    });
  }

  /// Computes the resulting target in minor units for the current input and
  /// mode, or null if the input is empty or invalid.
  int? _resolvePreviewTargetMinor() {
    final parsed = Money.tryParseMajorToMinor(_amountController.text);
    if (parsed == null || parsed <= 0) return null;

    switch (_mode) {
      case _TargetEditMode.direct:
        return parsed;
      case _TargetEditMode.increase:
        final current = _currentTargetMinor;
        if (current == null) return null;
        if (parsed > Money.maxAmountMinor - current) return null;
        return current + parsed;
      case _TargetEditMode.decrease:
        final current = _currentTargetMinor;
        if (current == null || parsed >= current) return null;
        return current - parsed;
    }
  }

  String? _validateAmount(String? value, AppLocalizations l10n) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) {
      return l10n.errorProjectTargetInvalid;
    }
    final parsed = Money.tryParseMajorToMinor(raw);
    if (parsed == null) {
      final normalized = Digits.normalize(
        raw,
      ).replaceAll(',', '.').replaceAll('\u066B', '.');
      final asDouble = double.tryParse(normalized);
      if (asDouble != null &&
          asDouble.isFinite &&
          asDouble > Money.maxMajorAmount) {
        return l10n.errorAmountTooLarge;
      }
      return l10n.errorProjectTargetInvalid;
    }
    if (parsed <= 0) {
      return l10n.errorProjectTargetInvalid;
    }
    final current = _currentTargetMinor;
    if (_mode == _TargetEditMode.increase && current != null) {
      if (parsed > Money.maxAmountMinor - current) {
        return l10n.errorAmountTooLarge;
      }
    } else if (_mode == _TargetEditMode.decrease && current != null) {
      if (parsed >= current) {
        return l10n.projectTargetDecreaseExceedsCurrent;
      }
    }
    return null;
  }

  Future<void> _saveTarget(
    int? targetMinor,
    ProjectTargetEditResult result,
  ) async {
    if (_submitting) return;
    setState(() => _submitting = true);

    final project = widget.summary.project;
    final cubit = context.read<ProjectsCubit>();
    final l10n = AppLocalizations.of(context)!;

    final ok = await cubit.updateProject(
      id: project.id,
      name: project.name,
      clientName: project.clientName,
      targetAmountMinor: targetMinor,
      startDate: project.startDate,
      notes: project.notes,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _submitting = false);
      showErrorSnackBar(
        context,
        periodErrorMessage(l10n, cubit.state.errorCode ?? 'error_generic'),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    final resolved = _resolvePreviewTargetMinor();
    if (resolved == null) return;
    await _saveTarget(resolved, ProjectTargetEditResult.updated);
  }

  Future<void> _clearTarget() async {
    await _saveTarget(null, ProjectTargetEditResult.cleared);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final currencyCode = context.watch<SettingsCubit>().state.currencyCode;
    final previewTargetMinor = _resolvePreviewTargetMinor();
    final parsedDeltaMinor = Money.tryParseMajorToMinor(_amountController.text);
    final textScale = media.textScaler.scale(1.0);
    final availableHeight =
        media.size.height - media.padding.top - media.viewInsets.bottom;
    final isCompactHeight = availableHeight < 440;
    final hasKeyboard = media.viewInsets.bottom > 0;

    final amountLabel = switch (_mode) {
      _TargetEditMode.direct => l10n.projectTargetNewAmountLabel,
      _TargetEditMode.increase => l10n.projectTargetIncreaseAmountLabel,
      _TargetEditMode.decrease => l10n.projectTargetDecreaseAmountLabel,
    };
    final amountPrefixIcon = switch (_mode) {
      _TargetEditMode.direct => Icons.flag_outlined,
      _TargetEditMode.increase => Icons.add_rounded,
      _TargetEditMode.decrease => Icons.remove_rounded,
    };

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final maxWidth = constraints.maxWidth;
        final isNarrow = maxWidth < 340;
        final horizontalPadding = isNarrow ? 16.0 : 20.0;
        final sectionGap = isCompactHeight ? 10.0 : 14.0;
        final safeBottom =
            widget.isBottomSheet && !hasKeyboard ? media.padding.bottom : 0.0;

        return Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Pinned header so title and handle remain visible while scrolling.
              Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  widget.isBottomSheet ? 10 : 18,
                  horizontalPadding,
                  isCompactHeight ? 8 : 12,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (widget.isBottomSheet) ...<Widget>[
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.outlineVariant,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      SizedBox(height: isCompactHeight ? 10 : 14),
                    ],
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            _hasExistingTarget
                                ? l10n.projectTargetEditTitle
                                : l10n.projectTargetSetTitle,
                            style: (isNarrow
                                    ? theme.textTheme.titleMedium
                                    : theme.textTheme.titleLarge)
                                ?.copyWith(fontWeight: FontWeight.w700),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!widget.isBottomSheet ||
                            isCompactHeight) ...<Widget>[
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: _submitting
                                ? null
                                : () => Navigator.of(context).pop(),
                            tooltip: l10n.commonClose,
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.close_rounded, size: 20),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // Scrollable body adapts seamlessly to keyboard height & text scaling.
              Flexible(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    2,
                    horizontalPadding,
                    sectionGap,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _TargetSummaryStrip(
                        currentTargetMinor: _currentTargetMinor,
                        collectedMinor: _collectedMinor,
                        currencyCode: currencyCode,
                        stackVertically: maxWidth < 290 || textScale >= 1.45,
                      ),
                      if (_hasExistingTarget) ...<Widget>[
                        SizedBox(height: sectionGap),
                        _TargetModeSelector(
                          selected: _mode,
                          isCompact: isNarrow || textScale >= 1.25,
                          hideIcons: maxWidth < 280 || textScale >= 1.45,
                          onChanged: _selectMode,
                        ),
                      ],
                      SizedBox(height: sectionGap),
                      TextFormField(
                        controller: _amountController,
                        autofocus: true,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: const <TextInputFormatter>[
                          AmountInputFormatter(),
                        ],
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: amountLabel,
                          prefixIcon: Icon(amountPrefixIcon),
                          suffixText: currencyCode,
                          isDense: isCompactHeight,
                        ),
                        validator: (String? value) =>
                            _validateAmount(value, l10n),
                      ),
                      if (previewTargetMinor != null) ...<Widget>[
                        SizedBox(height: sectionGap),
                        _TargetPreviewCard(
                          previewTargetMinor: previewTargetMinor,
                          collectedMinor: _collectedMinor,
                          currencyCode: currencyCode,
                          isCompact: isNarrow || isCompactHeight,
                          deltaMinor: _mode == _TargetEditMode.increase &&
                                  parsedDeltaMinor != null
                              ? parsedDeltaMinor
                              : (_mode == _TargetEditMode.decrease &&
                                      parsedDeltaMinor != null
                                  ? -parsedDeltaMinor
                                  : null),
                        ),
                      ],
                      if (_hasExistingTarget) ...<Widget>[
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.center,
                          child: TextButton.icon(
                            onPressed: _submitting ? null : _clearTarget,
                            style: TextButton.styleFrom(
                              foregroundColor: theme.colorScheme.error,
                              visualDensity: isCompactHeight
                                  ? VisualDensity.compact
                                  : VisualDensity.standard,
                            ),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                            ),
                            label: Text(l10n.projectTargetClearAction),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Pinned action bar so Save/Cancel stay reachable even with keyboard open.
              Container(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: theme.dividerColor.withValues(alpha: 0.65),
                    ),
                  ),
                ),
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  isCompactHeight ? 10 : 12,
                  horizontalPadding,
                  (isCompactHeight ? 12 : 16) + safeBottom,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _submitting
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(l10n.commonCancel, maxLines: 1),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(l10n.commonSave, maxLines: 1),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TargetSummaryStrip extends StatelessWidget {
  const _TargetSummaryStrip({
    required this.currentTargetMinor,
    required this.collectedMinor,
    required this.currencyCode,
    required this.stackVertically,
  });

  final int? currentTargetMinor;
  final int collectedMinor;
  final String currencyCode;
  final bool stackVertically;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final hasTarget = currentTargetMinor != null;

    final currentItem = hasTarget
        ? _InfoItem(
            label: l10n.projectTargetCurrent,
            value: Money.format(
              currentTargetMinor!,
              currencyCode: currencyCode,
            ),
            valueColor: theme.colorScheme.onSurface,
          )
        : null;

    final collectedItem = _InfoItem(
      label: l10n.projectTargetCollectedSoFar,
      value: Money.format(collectedMinor, currencyCode: currencyCode),
      valueColor: AppTheme.incomeOf(context),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: hasTarget && stackVertically
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                currentItem!,
                Divider(height: 16, color: theme.dividerColor),
                collectedItem,
              ],
            )
          : IntrinsicHeight(
              child: Row(
                children: <Widget>[
                  if (currentItem != null) ...<Widget>[
                    Expanded(child: currentItem),
                    Container(
                      width: 1,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 2,
                      ),
                      color: theme.dividerColor,
                    ),
                  ],
                  Expanded(child: collectedItem),
                ],
              ),
            ),
    );
  }
}

class _TargetModeSelector extends StatelessWidget {
  const _TargetModeSelector({
    required this.selected,
    required this.isCompact,
    required this.hideIcons,
    required this.onChanged,
  });

  final _TargetEditMode selected;
  final bool isCompact;
  final bool hideIcons;
  final ValueChanged<_TargetEditMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final gap = isCompact ? 6.0 : 8.0;

    return Row(
      children: <Widget>[
        Expanded(
          child: _ModePill(
            label: l10n.projectTargetModeDirect,
            icon: hideIcons ? null : Icons.edit_outlined,
            selected: selected == _TargetEditMode.direct,
            activeColor: theme.colorScheme.primary,
            activeBackground: theme.colorScheme.primaryContainer,
            isCompact: isCompact,
            onTap: () => onChanged(_TargetEditMode.direct),
          ),
        ),
        SizedBox(width: gap),
        Expanded(
          child: _ModePill(
            label: l10n.projectTargetModeIncrease,
            icon: hideIcons ? null : Icons.add_rounded,
            selected: selected == _TargetEditMode.increase,
            activeColor: AppTheme.incomeOf(context),
            activeBackground: AppTheme.incomeSoftOf(context),
            isCompact: isCompact,
            onTap: () => onChanged(_TargetEditMode.increase),
          ),
        ),
        SizedBox(width: gap),
        Expanded(
          child: _ModePill(
            label: l10n.projectTargetModeDecrease,
            icon: hideIcons ? null : Icons.remove_rounded,
            selected: selected == _TargetEditMode.decrease,
            activeColor: theme.colorScheme.secondary,
            activeBackground: AppTheme.warningSoftOf(context),
            isCompact: isCompact,
            onTap: () => onChanged(_TargetEditMode.decrease),
          ),
        ),
      ],
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.activeBackground,
    required this.isCompact,
    required this.onTap,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final Color activeColor;
  final Color activeBackground;
  final bool isCompact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final foreground =
        selected ? activeColor : theme.colorScheme.onSurfaceVariant;

    return Material(
      color: selected
          ? activeBackground
          : theme.colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected
              ? activeColor.withValues(alpha: isDark ? 0.72 : 0.60)
              : theme.colorScheme.outlineVariant,
          width: selected ? 1.4 : 1.15,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: isCompact ? 42 : 46),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 6 : 8,
              vertical: 6,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(
                      icon,
                      size: isCompact ? 15 : 17,
                      color: foreground,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    label,
                    maxLines: 1,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: foreground,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            textDirection: TextDirection.ltr,
            style: theme.textTheme.titleSmall?.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

class _TargetPreviewCard extends StatelessWidget {
  const _TargetPreviewCard({
    required this.previewTargetMinor,
    required this.collectedMinor,
    required this.currencyCode,
    required this.isCompact,
    this.deltaMinor,
  });

  final int previewTargetMinor;
  final int collectedMinor;
  final String currencyCode;
  final bool isCompact;
  final int? deltaMinor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final remainingMinor = previewTargetMinor - collectedMinor;
    final isBelowCollected = remainingMinor < 0;
    final isPaidFull = remainingMinor == 0;
    final incomeColor = AppTheme.incomeOf(context);
    final accentColor = isBelowCollected
        ? theme.colorScheme.secondary
        : (isPaidFull ? incomeColor : theme.colorScheme.primary);
    final cardBg = isBelowCollected
        ? AppTheme.warningSoftOf(context)
        : theme.colorScheme.primaryContainer.withValues(alpha: 0.45);
    final borderColor = accentColor.withValues(alpha: 0.35);

    final remainingLabel = remainingMinor > 0
        ? Money.format(remainingMinor, currencyCode: currencyCode)
        : (isPaidFull
            ? l10n.projectClientPaidFull
            : l10n.projectClientOverCollected(
                Money.format(-remainingMinor, currencyCode: currencyCode),
              ));

    return Container(
      padding: EdgeInsets.all(isCompact ? 12 : 14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: <Widget>[
              Text(
                l10n.projectTargetPreviewNewTotal,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (deltaMinor != null && deltaMinor != 0) ...<Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: deltaMinor! > 0
                            ? AppTheme.incomeSoftOf(context)
                            : AppTheme.warningSoftOf(context),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        deltaMinor! > 0
                            ? '+${Money.format(deltaMinor!, currencyCode: currencyCode)}'
                            : '−${Money.format(-deltaMinor!, currencyCode: currencyCode)}',
                        textDirection: TextDirection.ltr,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: deltaMinor! > 0
                              ? incomeColor
                              : theme.colorScheme.secondary,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        Money.format(
                          previewTargetMinor,
                          currencyCode: currencyCode,
                        ),
                        textDirection: TextDirection.ltr,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: <Widget>[
              Text(
                l10n.projectTargetPreviewNewRemaining,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                remainingLabel,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ],
          ),
          if (isBelowCollected) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.projectTargetBelowCollectedWarning(
                      Money.format(
                        collectedMinor,
                        currencyCode: currencyCode,
                      ),
                      Money.format(
                        -remainingMinor,
                        currencyCode: currencyCode,
                      ),
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
