import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/transaction.dart';

/// Two- or three-option transaction type toggle (Expense / Income / optional Savings).
///
/// A [SegmentedButton] cannot tint its sides differently — its
/// one style applies to whichever segment is selected — so the
/// switch uses tinted options instead: the selected side uses its own
/// semantic color (coral for expense, emerald for income, sapphire for
/// savings), while unselected sides stay quiet on the secondary surface.
class TypeToggle extends StatelessWidget {
  const TypeToggle({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.expenseLabel,
    required this.incomeLabel,
    this.savingsLabel,
  });

  final TransactionType selected;
  final ValueChanged<TransactionType> onChanged;
  final String expenseLabel;
  final String incomeLabel;
  final String? savingsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Expanded(
          child: _TypeOption(
            label: expenseLabel,
            icon: Icons.remove_circle_outline,
            selected: selected == TransactionType.expense,
            activeColor: theme.colorScheme.error,
            activeBackground: AppTheme.expenseSoftOf(context),
            onTap: () => onChanged(TransactionType.expense),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _TypeOption(
            label: incomeLabel,
            icon: Icons.add_circle_outline,
            selected: selected == TransactionType.income,
            activeColor: AppTheme.incomeOf(context),
            activeBackground: AppTheme.incomeSoftOf(context),
            onTap: () => onChanged(TransactionType.income),
          ),
        ),
        if (savingsLabel != null) ...<Widget>[
          const SizedBox(width: 8),
          Expanded(
            child: _TypeOption(
              label: savingsLabel!,
              icon: Icons.savings_outlined,
              selected: selected == TransactionType.savings,
              activeColor: theme.colorScheme.primary,
              activeBackground: theme.colorScheme.primaryContainer,
              onTap: () => onChanged(TransactionType.savings),
            ),
          ),
        ],
      ],
    );
  }
}

class _TypeOption extends StatelessWidget {
  const _TypeOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.activeBackground,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final Color activeBackground;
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
          width: selected ? 1.4 : 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(icon, size: 18, color: foreground),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: foreground,
                      fontWeight:
                          selected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
