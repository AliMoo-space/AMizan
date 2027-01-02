import 'package:amizan/l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Result returned by [showAppTimePickerSheet].
class AppTimePickerResult {
  const AppTimePickerResult({required this.time, this.cleared = false});

  final TimeOfDay? time;
  final bool cleared;
}

/// Opens AMizan's sleek digital scroll-wheel time picker (Hours 1–12,
/// Minutes 00–59, AM/PM or ص/م) with a live digital header preview and
/// quick "Now" / "Clear" actions.
///
/// Returns `null` when dismissed/cancelled.
Future<AppTimePickerResult?> showAppTimePickerSheet(
  BuildContext context, {
  required TimeOfDay initialTime,
  bool showClear = true,
}) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= 600) {
    return showDialog<AppTimePickerResult>(
      context: context,
      builder: (BuildContext dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: _AppTimePickerContent(
            initialTime: initialTime,
            showClear: showClear,
            isBottomSheet: false,
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet<AppTimePickerResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) {
      final theme = Theme.of(sheetContext);
      return Material(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: _AppTimePickerContent(
          initialTime: initialTime,
          showClear: showClear,
          isBottomSheet: true,
        ),
      );
    },
  );
}

class _AppTimePickerContent extends StatefulWidget {
  const _AppTimePickerContent({
    required this.initialTime,
    required this.showClear,
    required this.isBottomSheet,
  });

  final TimeOfDay initialTime;
  final bool showClear;
  final bool isBottomSheet;

  @override
  State<_AppTimePickerContent> createState() => _AppTimePickerContentState();
}

class _AppTimePickerContentState extends State<_AppTimePickerContent> {
  late int _hourIndex; // 0..11 representing 1..12
  late int _minute; // 0..59
  late int _periodIndex; // 0 = AM (ص), 1 = PM (م)

  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;
  late FixedExtentScrollController _periodController;

  @override
  void initState() {
    super.initState();
    _syncFromTimeOfDay(widget.initialTime, animate: false);
  }

  void _syncFromTimeOfDay(TimeOfDay time, {required bool animate}) {
    final isPm = time.hour >= 12;
    final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final nextHourIndex = hour12 - 1;
    final nextMinute = time.minute;
    final nextPeriod = isPm ? 1 : 0;

    if (!animate) {
      _hourIndex = nextHourIndex;
      _minute = nextMinute;
      _periodIndex = nextPeriod;
      _hourController = FixedExtentScrollController(initialItem: _hourIndex);
      _minuteController = FixedExtentScrollController(initialItem: _minute);
      _periodController = FixedExtentScrollController(
        initialItem: _periodIndex,
      );
      return;
    }

    setState(() {
      _hourIndex = nextHourIndex;
      _minute = nextMinute;
      _periodIndex = nextPeriod;
    });
    _hourController.animateToItem(
      _hourIndex,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
    _minuteController.animateToItem(
      _minute,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
    _periodController.animateToItem(
      _periodIndex,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  TimeOfDay get _selectedTime {
    final hour12 = (_hourIndex % 12) + 1;
    final isPm = _periodIndex == 1;
    final hour24 = isPm ? (hour12 == 12 ? 12 : hour12 + 12) : (hour12 == 12 ? 0 : hour12);
    return TimeOfDay(hour: hour24, minute: _minute % 60);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hour12 = (_hourIndex % 12) + 1;
    final minuteText = (_minute % 60).toString().padLeft(2, '0');
    final periodText = _periodIndex == 0 ? l10n.timePickerAm : l10n.timePickerPm;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (widget.isBottomSheet) ...<Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            // Header row: title + quick "Now" pill
            Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.schedule_rounded,
                    size: 19,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.timePickerTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Material(
                  color: theme.colorScheme.primaryContainer,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: theme.colorScheme.primary.withValues(
                        alpha: isDark ? 0.40 : 0.28,
                      ),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _syncFromTimeOfDay(TimeOfDay.now(), animate: true);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.my_location_rounded,
                            size: 14,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            l10n.timePickerNow,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Live digital time preview card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(
                  alpha: isDark ? 0.55 : 0.60,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(
                    alpha: isDark ? 0.42 : 0.28,
                  ),
                  width: 1.2,
                ),
              ),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    _DigitalSegmentBox(
                      text: hour12.toString().padLeft(2, '0'),
                      theme: theme,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        ':',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _DigitalSegmentBox(text: minuteText, theme: theme),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        periodText,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Column headers (LTR aligned to match the digital clock wheels)
            Directionality(
              textDirection: TextDirection.ltr,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.timePickerHour,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.timePickerMinute,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${l10n.timePickerAm} / ${l10n.timePickerPm}',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),

            // Smooth 3-wheel picker (Hours : Minutes | AM/PM)
            Container(
              height: 176,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    IgnorePointer(
                      child: Container(
                        height: 44,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer.withValues(
                            alpha: isDark ? 0.55 : 0.70,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: theme.colorScheme.primary.withValues(
                              alpha: isDark ? 0.45 : 0.30,
                            ),
                            width: 1.1,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: CupertinoPicker(
                            scrollController: _hourController,
                            itemExtent: 44,
                            looping: true,
                            selectionOverlay: const SizedBox.shrink(),
                            onSelectedItemChanged: (int idx) {
                              HapticFeedback.selectionClick();
                              setState(() => _hourIndex = idx % 12);
                            },
                            children: <Widget>[
                              for (var h = 1; h <= 12; h++)
                                Center(
                                  child: Text(
                                    h.toString().padLeft(2, '0'),
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight:
                                          ((_hourIndex % 12) + 1) == h
                                              ? FontWeight.w800
                                              : FontWeight.w500,
                                      color: ((_hourIndex % 12) + 1) == h
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.onSurfaceVariant,
                                      fontFeatures: AppTheme.tabularFigures,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Text(
                          ':',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Expanded(
                          child: CupertinoPicker(
                            scrollController: _minuteController,
                            itemExtent: 44,
                            looping: true,
                            selectionOverlay: const SizedBox.shrink(),
                            onSelectedItemChanged: (int idx) {
                              HapticFeedback.selectionClick();
                              setState(() => _minute = idx % 60);
                            },
                            children: <Widget>[
                              for (var m = 0; m < 60; m++)
                                Center(
                                  child: Text(
                                    m.toString().padLeft(2, '0'),
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: (_minute % 60) == m
                                          ? FontWeight.w800
                                          : FontWeight.w500,
                                      color: (_minute % 60) == m
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.onSurfaceVariant,
                                      fontFeatures: AppTheme.tabularFigures,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: CupertinoPicker(
                            scrollController: _periodController,
                            itemExtent: 44,
                            looping: false,
                            selectionOverlay: const SizedBox.shrink(),
                            onSelectedItemChanged: (int idx) {
                              HapticFeedback.selectionClick();
                              setState(() => _periodIndex = idx);
                            },
                            children: <Widget>[
                              Center(
                                child: Text(
                                  l10n.timePickerAm,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: _periodIndex == 0
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: _periodIndex == 0
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              Center(
                                child: Text(
                                  l10n.timePickerPm,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: _periodIndex == 1
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: _periodIndex == 1
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Footer actions
            Row(
              children: <Widget>[
                if (widget.showClear)
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(
                      const AppTimePickerResult(time: null, cleared: true),
                    ),
                    child: Text(
                      l10n.timePickerClear,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.commonCancel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(
                    AppTimePickerResult(time: _selectedTime),
                  ),
                  child: Text(l10n.commonConfirm),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DigitalSegmentBox extends StatelessWidget {
  const _DigitalSegmentBox({required this.text, required this.theme});

  final String text;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
        ),
      ),
      child: Text(
        text,
        style: theme.textTheme.headlineMedium?.copyWith(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.w800,
          fontFeatures: AppTheme.tabularFigures,
        ),
      ),
    );
  }
}
