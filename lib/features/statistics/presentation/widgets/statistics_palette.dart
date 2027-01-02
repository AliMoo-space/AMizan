import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

/// Calm, soft, brightness-aware color tokens dedicated to the Statistics
/// feature. Uses gentle pastel tints and balanced mid-saturation accents so
/// the screen feels colorful yet serene, simple, and harmonious with [AppTheme]
/// in both light and dark modes.
abstract final class StatisticsPalette {
  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  // ── Calm Hero (matches AppTheme sapphire identity) ────────────────────────
  static LinearGradient heroGradient(BuildContext context) =>
      AppTheme.heroGradientOf(context);

  // ── Crisp Emerald (Income) ────────────────────────────────────────────────
  static Color incomeAccent(BuildContext context) =>
      _isDark(context) ? const Color(0xFF34D399) : const Color(0xFF059669);

  static Color incomeText(BuildContext context) =>
      _isDark(context) ? const Color(0xFF4ADE80) : const Color(0xFF047857);

  static Color incomeSurface(BuildContext context) =>
      _isDark(context) ? const Color(0xFF0D2820) : const Color(0xFFECFDF5);

  static Color incomeSoft(BuildContext context) => _isDark(context)
      ? const Color(0xFF34D399).withValues(alpha: 0.22)
      : const Color(0xFF059669).withValues(alpha: 0.15);

  static Color incomeBorder(BuildContext context) => _isDark(context)
      ? const Color(0xFF34D399).withValues(alpha: 0.34)
      : const Color(0xFF059669).withValues(alpha: 0.32);

  // ── Crisp Crimson-Rose (Expense) ──────────────────────────────────────────
  static Color expenseAccent(BuildContext context) =>
      _isDark(context) ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

  static Color expenseText(BuildContext context) =>
      _isDark(context) ? const Color(0xFFFDA4AF) : const Color(0xFFB91C1C);

  static Color expenseSurface(BuildContext context) =>
      _isDark(context) ? const Color(0xFF2D141C) : const Color(0xFFFEF2F2);

  static Color expenseSoft(BuildContext context) => _isDark(context)
      ? const Color(0xFFFB7185).withValues(alpha: 0.22)
      : const Color(0xFFDC2626).withValues(alpha: 0.14);

  static Color expenseBorder(BuildContext context) => _isDark(context)
      ? const Color(0xFFFB7185).withValues(alpha: 0.34)
      : const Color(0xFFDC2626).withValues(alpha: 0.32);

  // ── Crisp Sapphire / Violet / Indigo accents for section icons ────────────
  static Color sapphireAccent(BuildContext context) =>
      _isDark(context) ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8);

  static Color lavenderAccent(BuildContext context) =>
      _isDark(context) ? const Color(0xFFA78BFA) : const Color(0xFF6D28D9);

  static Color indigoAccent(BuildContext context) =>
      _isDark(context) ? const Color(0xFF818CF8) : const Color(0xFF4338CA);

  // ── Crisp Amber-Gold (Average Daily Spending) ─────────────────────────────
  static Color amberAccent(BuildContext context) =>
      _isDark(context) ? const Color(0xFFFBBF24) : const Color(0xFFD97706);

  static Color amberText(BuildContext context) =>
      _isDark(context) ? const Color(0xFFFCD34D) : const Color(0xFFB45309);

  static Color amberSurface(BuildContext context) =>
      _isDark(context) ? const Color(0xFF2B2010) : const Color(0xFFFFFBEB);

  static Color amberSoft(BuildContext context) => _isDark(context)
      ? const Color(0xFFFBBF24).withValues(alpha: 0.22)
      : const Color(0xFFD97706).withValues(alpha: 0.16);

  static Color amberBorder(BuildContext context) => _isDark(context)
      ? const Color(0xFFFBBF24).withValues(alpha: 0.34)
      : const Color(0xFFD97706).withValues(alpha: 0.34);

  // ── Crisp Teal (Total Savings) ────────────────────────────────────────────
  static Color tealAccent(BuildContext context) =>
      _isDark(context) ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488);

  static Color tealText(BuildContext context) =>
      _isDark(context) ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E);

  static Color tealSurface(BuildContext context) =>
      _isDark(context) ? const Color(0xFF0D2726) : const Color(0xFFF0FDFA);

  static Color tealSoft(BuildContext context) => _isDark(context)
      ? const Color(0xFF2DD4BF).withValues(alpha: 0.22)
      : const Color(0xFF0D9488).withValues(alpha: 0.15);

  static Color tealBorder(BuildContext context) => _isDark(context)
      ? const Color(0xFF2DD4BF).withValues(alpha: 0.34)
      : const Color(0xFF0D9488).withValues(alpha: 0.32);

  // ── High-Clarity Category Spectrum (vivid, harmonious, unmistakable) ──────
  static const List<Color> _lightCalmSpectrum = <Color>[
    Color(0xFF2563EB), // Royal Blue
    Color(0xFFDC2626), // Crisp Crimson
    Color(0xFF059669), // Vivid Emerald
    Color(0xFFD97706), // Rich Amber
    Color(0xFF7C3AED), // Vivid Violet
    Color(0xFF0891B2), // Crisp Cyan
    Color(0xFFEA580C), // Vibrant Orange
    Color(0xFFDB2777), // Crisp Rose
    Color(0xFF4F46E5), // Deep Indigo
    Color(0xFF0D9488), // Rich Teal
  ];

  static const List<Color> _darkCalmSpectrum = <Color>[
    Color(0xFF60A5FA), // Luminous Blue
    Color(0xFFFB7185), // Luminous Coral
    Color(0xFF34D399), // Luminous Emerald
    Color(0xFFFBBF24), // Luminous Amber
    Color(0xFFA78BFA), // Luminous Violet
    Color(0xFF22D3EE), // Luminous Cyan
    Color(0xFFFB923C), // Luminous Orange
    Color(0xFFF472B6), // Luminous Rose
    Color(0xFF818CF8), // Luminous Indigo
    Color(0xFF2DD4BF), // Luminous Teal
  ];

  /// Computes a calm, harmonious, yet clearly distinct list of chart colors
  /// matching [storedArgbs].
  ///
  /// Keeps saturation soft and balanced so the chart stays pleasant and easy
  /// on the eyes, while automatically selecting a distinct hue from the calm
  /// spectrum whenever two categories collide or share a near-grey color.
  static List<Color> vividCategoryColors(
    BuildContext context,
    List<int> storedArgbs,
  ) {
    final isDark = _isDark(context);
    final spectrum = isDark ? _darkCalmSpectrum : _lightCalmSpectrum;
    final usedHues = <double>[];
    final result = <Color>[];

    for (var i = 0; i < storedArgbs.length; i++) {
      final raw = Color(storedArgbs[i]);
      final hsl = HSLColor.fromColor(raw);
      final isNearGrey = hsl.saturation < 0.14;
      final collides = !isNearGrey && _collidesWithAny(hsl.hue, usedHues);

      late final Color chosen;
      if (!isNearGrey && !collides) {
        chosen = _softenColor(hsl, isDark: isDark);
      } else {
        chosen = _pickMostDistinct(spectrum, usedHues, fallbackIndex: i);
      }

      usedHues.add(HSLColor.fromColor(chosen).hue);
      result.add(chosen);
    }
    return result;
  }

  /// Picks whichever of white or deep ink yields the highest WCAG contrast
  /// ratio on [background] (always >= 4.2:1 across the entire color space).
  static Color foregroundOn(Color background) {
    final bgLum = background.computeLuminance();
    final whiteContrast = (1.0 + 0.05) / (bgLum + 0.05);
    final darkLum = AppTheme.primaryText.computeLuminance();
    final darkContrast = (bgLum + 0.05) / (darkLum + 0.05);
    return darkContrast > whiteContrast ? AppTheme.primaryText : Colors.white;
  }

  static Color _softenColor(HSLColor hsl, {required bool isDark}) {
    if (isDark) {
      var candidate = hsl
          .withSaturation(hsl.saturation.clamp(0.60, 0.85))
          .withLightness(hsl.lightness.clamp(0.62, 0.72));
      while (candidate.toColor().computeLuminance() < 0.30 &&
          candidate.lightness < 0.80) {
        candidate = candidate.withLightness(
          (candidate.lightness + 0.04).clamp(0.0, 0.80),
        );
      }
      return candidate.toColor();
    }
    return hsl
        .withSaturation(hsl.saturation.clamp(0.62, 0.85))
        .withLightness(hsl.lightness.clamp(0.40, 0.50))
        .toColor();
  }

  static bool _collidesWithAny(double hue, List<double> usedHues) {
    for (final used in usedHues) {
      if (_hueDistance(hue, used) < 24) return true;
    }
    return false;
  }

  static Color _pickMostDistinct(
    List<Color> spectrum,
    List<double> usedHues, {
    required int fallbackIndex,
  }) {
    if (usedHues.isEmpty) {
      return spectrum[fallbackIndex % spectrum.length];
    }
    Color best = spectrum[fallbackIndex % spectrum.length];
    double bestMinDistance = -1;
    for (final candidate in spectrum) {
      final candidateHue = HSLColor.fromColor(candidate).hue;
      var minDist = 360.0;
      for (final used in usedHues) {
        minDist = math.min(minDist, _hueDistance(candidateHue, used));
      }
      if (minDist > bestMinDistance) {
        bestMinDistance = minDist;
        best = candidate;
      }
    }
    return best;
  }

  static double _hueDistance(double a, double b) {
    final diff = (a - b).abs();
    return diff > 180 ? 360 - diff : diff;
  }
}

/// Simple, calm statistics section container: clean title paired with a softly
/// tinted icon badge above a crisp standard elevated card.
class ColorfulStatsSection extends StatelessWidget {
  const ColorfulStatsSection({
    super.key,
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.child,
    this.trailing,
    this.padding = const EdgeInsets.all(16),
  });

  final String title;
  final IconData icon;
  final Color accentColor;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.16 : 0.11),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 16, color: accentColor),
              ),
              const SizedBox(width: 9),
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
        Container(
          width: double.infinity,
          decoration: AppTheme.cardDecoration(context, radius: 20),
          clipBehavior: Clip.antiAlias,
          child: Padding(padding: padding, child: child),
        ),
      ],
    );
  }
}
