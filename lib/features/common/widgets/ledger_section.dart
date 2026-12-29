import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

/// A structured dashboard/report section: crisp sentence-case header
/// with optional trailing action or badge, paired with an elevated
/// surface card container.
class LedgerSection extends StatelessWidget {
  const LedgerSection({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.padding = const EdgeInsets.all(16),
    this.wrapInCard = true,
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final bool wrapInCard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardDecoration = wrapInCard ? AppTheme.cardDecoration(context) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (cardDecoration != null)
          // Fix: Paint the card border in foregroundDecoration so edge-to-edge
          // opaque children (such as Dismissible Material rows on Home) cannot
          // paint over and clip the rounded border corners.
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: cardDecoration.color,
              borderRadius: cardDecoration.borderRadius,
              boxShadow: cardDecoration.boxShadow,
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: cardDecoration.borderRadius,
              border: cardDecoration.border,
            ),
            clipBehavior: Clip.antiAlias,
            child: Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: padding,
                child: child,
              ),
            ),
          )
        else
          child,
      ],
    );
  }
}
