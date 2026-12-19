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

  // ── Calm Sage-Emerald (Income) ────────────────────────────────────────────
  static Color incomeAccent(BuildContext context) =>
      _isDark(context) ? const Color(0xFF56C596) : const Color(0xFF1F8A65);

  static Color incomeText(BuildContext context) =>
      _isDark(context) ? const Color(0xFF6DD4AA) : const Color(0xFF156E4F);

  static Color incomeSurface(BuildContext context) =>
      _isDark(context) ? const Color(0xFF11241E) : const Color(0xFFF2FAF6);

  static Color incomeSoft(BuildContext context) => _isDark(context)
      ? const Color(0xFF56C596).withValues(alpha: 0.16)
      : const Color(0xFF1F8A65).withValues(alpha: 0.11);

  static Color incomeBorder(BuildContext context) => _isDark(context)
      ? const Color(0xFF56C596).withValues(alpha: 0.22)
      : const Color(0xFF1F8A65).withValues(alpha: 0.20);

  // ── Calm Dusty-Coral (Expense) ────────────────────────────────────────────
  static Color expenseAccent(BuildContext context) =>
      _isDark(context) ? const Color(0xFFEB8A96) : const Color(0xFFC94A5A);

  static Color expenseText(BuildContext context) =>
      _isDark(context) ? const Color(0xFFF29CA7) : const Color(0xFFA83847);

  static Color expenseSurface(BuildContext context) =>
      _isDark(context) ? const Color(0xFF26161B) : const Color(0xFFFDF4F5);

  static Color expenseSoft(BuildContext context) => _isDark(context)
      ? const Color(0xFFEB8A96).withValues(alpha: 0.16)
      : const Color(0xFFC94A5A).withValues(alpha: 0.11);

  static Color expenseBorder(BuildContext context) => _isDark(context)
      ? const Color(0xFFEB8A96).withValues(alpha: 0.22)
      : const Color(0xFFC94A5A).withValues(alpha: 0.20);

  // ── Calm Sapphire / Lavender / Slate accents for section icons ────────────
  static Color sapphireAccent(BuildContext context) =>
      _isDark(context) ? const Color(0xFF79AEF2) : const Color(0xFF2F66AD);

  static Color lavenderAccent(BuildContext context) =>
      _isDark(context) ? const Color(0xFFB39DDB) : const Color(0xFF6E5CA8);

  static Color indigoAccent(BuildContext context) =>
      _isDark(context) ? const Color(0xFF8FA5E8) : const Color(0xFF4A62A8);

  // ── Calm Warm Sand-Amber (Average Daily Spending) ─────────────────────────
  static Color amberAccent(BuildContext context) =>
      _isDark(context) ? const Color(0xFFE5B36A) : const Color(0xFFB67628);

  static Color amberText(BuildContext context) =>
      _isDark(context) ? const Color(0xFFECC17F) : const Color(0xFF945D1B);

  static Color amberSurface(BuildContext context) =>
      _isDark(context) ? const Color(0xFF241E15) : const Color(0xFFFDF8F0);

  static Color amberSoft(BuildContext context) => _isDark(context)
      ? const Color(0xFFE5B36A).withValues(alpha: 0.16)
      : const Color(0xFFB67628).withValues(alpha: 0.12);

  static Color amberBorder(BuildContext context) => _isDark(context)
      ? const Color(0xFFE5B36A).withValues(alpha: 0.22)
      : const Color(0xFFB67628).withValues(alpha: 0.22);

  // ── Calm Seafoam-Teal (Total Savings) ─────────────────────────────────────
  static Color tealAccent(BuildContext context) =>
      _isDark(context) ? const Color(0xFF64C7BA) : const Color(0xFF1F8579);

  static Color tealText(BuildContext context) =>
      _isDark(context) ? const Color(0xFF7AD3C7) : const Color(0xFF16695F);

  static Color tealSurface(BuildContext context) =>
      _isDark(context) ? const Color(0xFF122322) : const Color(0xFFF1FAF8);

  static Color tealSoft(BuildContext context) => _isDark(context)
      ? const Color(0xFF64C7BA).withValues(alpha: 0.16)
      : const Color(0xFF1F8579).withValues(alpha: 0.11);

  static Color tealBorder(BuildContext context) => _isDark(context)
      ? const Color(0xFF64C7BA).withValues(alpha: 0.22)
      : const Color(0xFF1F8579).withValues(alpha: 0.20);

  // ── Soft Calm Category Spectrum (muted, harmonious, distinct) ─────────────
  static const List<Color> _lightCalmSpectrum = <Color>[
    Color(0xFF4B7BEC), // Soft Cobalt
    Color(0xFFD96B78), // Dusty Coral
    Color(0xFF3E9B7B), // Sage Emerald
    Color(0xFFD19347), // Warm Sand Amber
    Color(0xFF8371BD), // Soft Lavender
    Color(0xFF4799B5), // Calm Sky Teal
    Color(0xFFD6825C), // Soft Terracotta
    Color(0xFFB66D9E), // Dusty Mauve
    Color(0xFF5D76B8), // Muted Indigo
    Color(0xFF5A9C8C), // Seafoam
  ];

  static const List<Color> _darkCalmSpectrum = <Color>[
    Color(0xFF7CA7F2), // Soft Sky Blue
    Color(0xFFEA939E), // Soft Coral
    Color(0xFF6BC4A6), // Soft Mint
    Color(0xFFE5B572), // Soft Warm Sand
    Color(0xFFB1A0DF), // Soft Lavender
    Color(0xFF70BDD4), // Soft Aqua
    Color(0xFFE7A280), // Soft Peach
    Color(0xFFD496BF), // Soft Mauve
    Color(0xFF8DA2DC), // Soft Periwinkle
    Color(0xFF7BC4B4), // Soft Seafoam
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
          .withSaturation(hsl.saturation.clamp(0.42, 0.58))
          .withLightness(hsl.lightness.clamp(0.64, 0.74));
      while (candidate.toColor().computeLuminance() < 0.30 &&
          candidate.lightness < 0.80) {
        candidate = candidate.withLightness(
          (candidate.lightness + 0.04).clamp(0.0, 0.80),
        );
      }
      return candidate.toColor();
    }
    return hsl
        .withSaturation(hsl.saturation.clamp(0.42, 0.58))
        .withLightness(hsl.lightness.clamp(0.44, 0.52))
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
