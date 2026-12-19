import 'package:amizan/l10n/app_localizations.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/category_icons.dart';
import '../../../../core/utils/money.dart';
import '../../../../domain/services/transaction_stats.dart';
import 'statistics_palette.dart';

/// Calm, interactive donut chart paired with clean softly tinted category rows.
/// Tapping a slice or a category row highlights that category and displays its
/// details inside the donut center.
class StatisticsCategoryBreakdownSection extends StatefulWidget {
  const StatisticsCategoryBreakdownSection({
    super.key,
    required this.entries,
    required this.currencyCode,
  });

  final List<CategoryExpense> entries;
  final String currencyCode;

  @override
  State<StatisticsCategoryBreakdownSection> createState() =>
      _StatisticsCategoryBreakdownSectionState();
}

class _StatisticsCategoryBreakdownSectionState
    extends State<StatisticsCategoryBreakdownSection> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(
    covariant StatisticsCategoryBreakdownSection oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);
    if (_selectedIndex != null && _selectedIndex! >= widget.entries.length) {
      _selectedIndex = null;
    }
  }

  void _toggleIndex(int index) {
    setState(() {
      _selectedIndex = _selectedIndex == index ? null : index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final entries = widget.entries;
    final colors = StatisticsPalette.vividCategoryColors(
      context,
      <int>[for (final entry in entries) entry.category.color],
    );
    final totalExpenseMinor = entries.fold<int>(
      0,
      (int sum, CategoryExpense e) => sum + e.totalMinor,
    );
    final activeIndex =
        _selectedIndex != null && _selectedIndex! < entries.length
            ? _selectedIndex
            : null;
    final activeEntry = activeIndex == null ? null : entries[activeIndex];
    final activeColor = activeIndex == null ? null : colors[activeIndex];

    return ColorfulStatsSection(
      title: l10n.statisticsTopCategories,
      icon: Icons.donut_large_rounded,
      accentColor: StatisticsPalette.lavenderAccent(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            height: 210,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                PieChart(
                  PieChartData(
                    centerSpaceRadius: 56,
                    sectionsSpace: 2.5,
                    pieTouchData: PieTouchData(
                      touchCallback:
                          (FlTouchEvent event, PieTouchResponse? response) {
                        if (event is! FlTapUpEvent) return;
                        final touched =
                            response?.touchedSection?.touchedSectionIndex;
                        if (touched == null ||
                            touched < 0 ||
                            touched >= entries.length) {
                          setState(() => _selectedIndex = null);
                          return;
                        }
                        _toggleIndex(touched);
                      },
                    ),
                    sections: <PieChartSectionData>[
                      for (var i = 0; i < entries.length; i++)
                        (() {
                          final entry = entries[i];
                          final sliceColor = colors[i];
                          final isSelected = activeIndex == i;
                          final dimmed = activeIndex != null && !isSelected;
                          final effectiveColor = dimmed
                              ? sliceColor.withValues(alpha: 0.40)
                              : sliceColor;
                          return PieChartSectionData(
                            value: Money.toMajor(entry.totalMinor),
                            color: effectiveColor,
                            radius: isSelected ? 44 : 38,
                            title: entry.share >= 0.08
                                ? '${(entry.share * 100).round()}%'
                                : '',
                            titleStyle: theme.textTheme.labelSmall?.copyWith(
                              color: StatisticsPalette.foregroundOn(
                                effectiveColor,
                              ),
                              fontWeight: FontWeight.w700,
                            ),
                          );
                        })(),
                    ],
                  ),
                ),
                IgnorePointer(
                  child: SizedBox(
                    width: 100,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (activeEntry != null &&
                            activeColor != null) ...<Widget>[
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: activeColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            activeEntry.category.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              Money.format(
                                activeEntry.totalMinor,
                                currencyCode: widget.currencyCode,
                              ),
                              textDirection: TextDirection.ltr,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: activeColor,
                                fontWeight: FontWeight.w800,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ),
                          Text(
                            '${(activeEntry.share * 100).round()}%',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: activeColor,
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ] else ...<Widget>[
                          Text(
                            l10n.periodExpense,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              Money.format(
                                totalExpenseMinor,
                                currencyCode: widget.currencyCode,
                              ),
                              textDirection: TextDirection.ltr,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w800,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < entries.length; i++) ...<Widget>[
            _CategoryBreakdownTile(
              entry: entries[i],
              color: colors[i],
              currencyCode: widget.currencyCode,
              isSelected: activeIndex == i,
              onTap: () => _toggleIndex(i),
            ),
            if (i < entries.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _CategoryBreakdownTile extends StatelessWidget {
  const _CategoryBreakdownTile({
    required this.entry,
    required this.color,
    required this.currencyCode,
    required this.isSelected,
    required this.onTap,
  });

  final CategoryExpense entry;
  final Color color;
  final String currencyCode;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final percent = (entry.share * 100).round();
    final bgColor = isSelected
        ? color.withValues(alpha: isDark ? 0.16 : 0.10)
        : color.withValues(alpha: isDark ? 0.07 : 0.045);
    final borderColor = isSelected
        ? color.withValues(alpha: isDark ? 0.45 : 0.38)
        : color.withValues(alpha: isDark ? 0.14 : 0.12);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.18 : 0.13),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  CategoryIcons.fromName(entry.category.icon),
                  color: color,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            entry.category.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          Money.format(
                            entry.totalMinor,
                            currencyCode: currencyCode,
                          ),
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(
                              alpha: isDark ? 0.18 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$percent%',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: color,
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: entry.share.clamp(0.0, 1.0),
                        minHeight: 5.5,
                        backgroundColor: color.withValues(
                          alpha: isDark ? 0.14 : 0.11,
                        ),
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
