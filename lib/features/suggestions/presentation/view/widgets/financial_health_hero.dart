import 'package:amizan/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/money.dart';
import '../../../domain/entities/financial_suggestion.dart';

/// Sapphire hero card summarizing the active cycle's financial health score,
/// projected end-of-cycle balance, and actionable monthly savings potential.
class FinancialHealthHero extends StatelessWidget {
  const FinancialHealthHero({
    super.key,
    required this.report,
    required this.currencyCode,
    required this.hidden,
  });

  final SuggestionsReport report;
  final String currencyCode;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isGettingStarted =
        report.healthTier == FinancialHealthTier.gettingStarted;

    final (tierTitle, tierSubtitle, ringColor) = switch (report.healthTier) {
      FinancialHealthTier.excellent => (
        l10n.suggestionsHealthExcellentTitle,
        l10n.suggestionsHealthExcellentBody,
        const Color(0xFF6EE7B7),
      ),
      FinancialHealthTier.good => (
        l10n.suggestionsHealthGoodTitle,
        l10n.suggestionsHealthGoodBody,
        const Color(0xFF93C5FD),
      ),
      FinancialHealthTier.caution => (
        l10n.suggestionsHealthCautionTitle,
        l10n.suggestionsHealthCautionBody,
        const Color(0xFFFCD34D),
      ),
      FinancialHealthTier.needsAttention => (
        l10n.suggestionsHealthAttentionTitle,
        l10n.suggestionsHealthAttentionBody,
        const Color(0xFFFDA4AF),
      ),
      FinancialHealthTier.gettingStarted => (
        l10n.suggestionsHealthGettingStartedTitle,
        l10n.suggestionsHealthGettingStartedBody,
        const Color(0xFF93C5FD),
      ),
    };

    final hasProjected = report.projectedEndBalanceMinor != null;
    final hasPotential = report.potentialMonthlySavingsMinor > 0;
    final hasSafeLimit = report.safeDailyAllowanceMinor != null;

    return Container(
      width: double.infinity,
      decoration: AppTheme.heroCardDecoration(context, radius: 24),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          PositionedDirectional(
            top: -32,
            end: -24,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: isDark ? 0.05 : 0.10),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    // Health score ring badge
                    SizedBox(
                      width: 64,
                      height: 64,
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          SizedBox(
                            width: 64,
                            height: 64,
                            child: CircularProgressIndicator(
                              value: isGettingStarted
                                  ? 0.25
                                  : (report.healthScore / 100).clamp(0.0, 1.0),
                              strokeWidth: 6,
                              strokeCap: StrokeCap.round,
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.18,
                              ),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                ringColor,
                              ),
                            ),
                          ),
                          if (isGettingStarted)
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 24,
                              color: ringColor,
                            )
                          else
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  '${report.healthScore}',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    height: 1.0,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                                Text(
                                  '/100',
                                  textDirection: TextDirection.ltr,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: 9.5,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (report.activePeriodName != null) ...<Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                report.activePeriodName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                          Text(
                            tierTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tierSubtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.84),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (!isGettingStarted &&
                    (hasProjected || hasSafeLimit || hasPotential)) ...<Widget>[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(
                        alpha: isDark ? 0.08 : 0.14,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(
                          alpha: isDark ? 0.12 : 0.20,
                        ),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: _HeroMetric(
                            label: hasProjected
                                ? l10n.suggestionsProjectedEndLabel
                                : l10n.dailySpendingSafeLimitShort('').trim(),
                            value: hidden
                                ? '••••'
                                : Money.format(
                                    hasProjected
                                        ? report.projectedEndBalanceMinor!
                                        : (report.safeDailyAllowanceMinor ?? 0),
                                    currencyCode: currencyCode,
                                  ),
                            accent: hasProjected &&
                                    report.projectedEndBalanceMinor! < 0
                                ? const Color(0xFFFDA4AF)
                                : Colors.white,
                          ),
                        ),
                        if (hasPotential) ...<Widget>[
                          Container(
                            width: 1,
                            height: 28,
                            margin: const EdgeInsets.symmetric(horizontal: 10),
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                          Expanded(
                            child: _HeroMetric(
                              label: l10n.suggestionsPotentialSavingLabel,
                              value: hidden
                                  ? '••••'
                                  : Money.format(
                                      report.potentialMonthlySavingsMinor,
                                      currencyCode: currencyCode,
                                    ),
                              accent: const Color(0xFF6EE7B7),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.80),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            textDirection: TextDirection.ltr,
            style: theme.textTheme.titleSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}
