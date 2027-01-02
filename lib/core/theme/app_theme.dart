import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// App theme — Modern Fintech Obsidian & Sapphire palette.
///
/// Deep Royal Sapphire is the brand color in light mode, paired with a
/// crisp alabaster canvas (`#F5F7FA`) and pure white elevated surfaces.
/// Dark mode uses a sleek obsidian canvas (`#0B0F17`), elevated charcoal
/// slate surfaces (`#131A26`), and luminous sapphire (`#60A5FA`).
///
/// Semantic colors stay strict across both themes:
/// - Emerald green: **only** for income / positive / on-track values.
/// - Ruby-coral red: **only** for expenses / negative / over-budget values.
/// - Warm amber: **only** for near-limit warning states.
///
/// Typography: IBM Plex Sans Arabic (Arabic-first, full Latin coverage).
/// Money figures always use [tabularFigures] so amounts align cleanly.
abstract final class AppTheme {
  // ── Light tokens ──────────────────────────────────────────────────────────
  /// Brand sapphire on light.
  static const Color primary = Color(0xFF1652B8);

  /// Deep sapphire anchor (used for hero gradient on light).
  static const Color primaryDeep = Color(0xFF0C3475);

  /// Crisp soft sapphire tint on light (containers, selected states).
  static const Color primarySoft = Color(0xFFDBEAFE);

  /// Cool alabaster-slate canvas on light so pure white cards stand out cleanly.
  static const Color background = Color(0xFFE8EEF6);

  /// Pure white card & sheet surfaces on light.
  static const Color surface = Color(0xFFFFFFFF);

  /// Subtle cool mist fill for recessed inputs on pure white sheets/dialogs.
  static const Color surfaceSubtle = Color(0xFFF3F6FB);

  /// Cool slate fill for inputs, tracks, and quiet badges on light.
  static const Color secondarySurface = Color(0xFFDFE7F2);

  /// Ink slate primary text on light.
  static const Color primaryText = Color(0xFF0B1220);

  /// Crisp slate secondary text on light (high legibility on white & canvas).
  static const Color secondaryText = Color(0xFF42526B);

  /// Crisp structural border on light (cards, containers, dividers).
  static const Color border = Color(0xFFA9B9D0);

  /// Stronger interactive border on light (inputs, outlined buttons, chips).
  static const Color borderStrong = Color(0xFF667A99);

  /// Income / positive / on-track on light (WCAG AA on white & incomeSoft).
  static const Color income = Color(0xFF047857);

  /// Soft income pill tint on light.
  static const Color incomeSoft = Color(0xFFD1FAE5);

  /// Expense / negative / over-budget on light (WCAG AA on white & expenseSoft).
  static const Color expense = Color(0xFFC41C30);

  /// Soft expense pill tint on light.
  static const Color expenseSoft = Color(0xFFFDE2E6);

  /// Near-limit warning on light (WCAG AA on white & warningSoft).
  static const Color warning = Color(0xFFA94A05);

  /// Soft warning pill tint on light.
  static const Color warningSoft = Color(0xFFFEF0C7);

  // ── Dark tokens ───────────────────────────────────────────────────────────
  /// Luminous sapphire on dark.
  static const Color primaryDark = Color(0xFF60A5FA);

  /// Rich deep navy anchor (used for hero gradient on dark).
  static const Color primaryDeepDark = Color(0xFF0D2447);

  /// Subtle sapphire tint on dark.
  static const Color primarySoftDark = Color(0xFF152E54);

  /// Sleek deep obsidian canvas on dark.
  static const Color backgroundDark = Color(0xFF090D16);

  /// Intermediate dark canvas step (surfaceContainerLow).
  static const Color surfaceLowDark = Color(0xFF0F1624);

  /// Elevated charcoal-slate card & sheet surface on dark.
  static const Color surfaceDark = Color(0xFF141C2B);

  /// Elevated container step between surfaceDark and secondarySurfaceDark.
  static const Color surfaceHighDark = Color(0xFF1B2639);

  /// Nested slate fill for inputs, tracks, and quiet pills on dark.
  static const Color secondarySurfaceDark = Color(0xFF212E45);

  /// Soft crisp off-white primary text on dark.
  static const Color primaryTextDark = Color(0xFFF8FAFC);

  /// Silver-slate secondary text on dark.
  static const Color secondaryTextDark = Color(0xFFA3B3C9);

  /// Crisp luminous slate border on dark (cards, containers, dividers).
  static const Color borderDark = Color(0xFF3D5273);

  /// Stronger interactive border on dark (inputs, buttons, chips, dialogs).
  static const Color borderStrongDark = Color(0xFF5D769E);

  /// Income / positive / on-track on dark.
  static const Color incomeDark = Color(0xFF34D399);

  /// Soft income pill tint on dark.
  static const Color incomeSoftDark = Color(0xFF0E3326);

  /// Expense / negative / over-budget on dark.
  static const Color expenseDark = Color(0xFFFB7185);

  /// Soft expense pill tint on dark.
  static const Color expenseSoftDark = Color(0xFF3D1823);

  /// Near-limit warning on dark.
  static const Color warningDark = Color(0xFFFBBF24);

  /// Soft warning pill tint on dark.
  static const Color warningSoftDark = Color(0xFF3B2A10);

  // ── Brightness-aware semantic helpers ─────────────────────────────────────
  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// Status bar overlay style matching the current theme brightness.
  static SystemUiOverlayStyle systemOverlayStyleOf(BuildContext context) =>
      _isDark(context) ? _darkSystemUiStyle : _lightSystemUiStyle;

  static const SystemUiOverlayStyle _lightSystemUiStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  );

  static const SystemUiOverlayStyle _darkSystemUiStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  );

  /// The income token for the current brightness.
  static Color incomeOf(BuildContext context) =>
      _isDark(context) ? incomeDark : income;

  /// Soft background tint paired with [incomeOf].
  static Color incomeSoftOf(BuildContext context) =>
      _isDark(context) ? incomeSoftDark : incomeSoft;

  /// Soft background tint paired with `colorScheme.error` (expenses).
  static Color expenseSoftOf(BuildContext context) =>
      _isDark(context) ? expenseSoftDark : expenseSoft;

  /// Warning token for the current brightness.
  static Color warningOf(BuildContext context) =>
      _isDark(context) ? warningDark : warning;

  /// Soft background tint paired with `colorScheme.secondary` (warning).
  static Color warningSoftOf(BuildContext context) =>
      _isDark(context) ? warningSoftDark : warningSoft;

  static double _contrastRatio(Color a, Color b) {
    final l1 = a.computeLuminance();
    final l2 = b.computeLuminance();
    final lighter = l1 > l2 ? l1 : l2;
    final darker = l1 > l2 ? l2 : l1;
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Adapts a stored category ARGB color so icons, progress bars, and labels
  /// stay crisp, vibrant, and clearly distinguishable on both light and dark
  /// surfaces without mutating the stored database color.
  static Color categoryColorOf(BuildContext context, int argb) {
    final base = Color(argb);
    final hsl = HSLColor.fromColor(base);
    if (_isDark(context)) {
      final saturation = hsl.saturation > 0.14
          ? hsl.saturation.clamp(0.55, 0.90)
          : hsl.saturation;
      var candidate = hsl
          .withSaturation(saturation)
          .withLightness(hsl.lightness.clamp(0.60, 0.74));
      while (_contrastRatio(candidate.toColor(), surfaceDark) < 4.4 &&
          candidate.lightness < 0.84) {
        candidate = candidate.withLightness(
          (candidate.lightness + 0.03).clamp(0.0, 0.84),
        );
      }
      return candidate.toColor();
    }
    final saturation = hsl.saturation > 0.14
        ? hsl.saturation.clamp(0.55, 0.92)
        : hsl.saturation;
    var candidate = hsl
        .withSaturation(saturation)
        .withLightness(hsl.lightness.clamp(0.26, 0.44));
    while (_contrastRatio(candidate.toColor(), surface) < 4.3 &&
        candidate.lightness > 0.22) {
      candidate = candidate.withLightness(
        (candidate.lightness - 0.025).clamp(0.22, 1.0),
      );
    }
    return candidate.toColor();
  }

  /// Soft tinted badge background paired with [categoryColorOf].
  static Color categorySoftOf(BuildContext context, int argb) {
    final color = categoryColorOf(context, argb);
    return color.withValues(alpha: _isDark(context) ? 0.22 : 0.14);
  }

  /// Rich hero gradient for primary balance & overview cards.
  static LinearGradient heroGradientOf(BuildContext context) => _isDark(context)
      ? const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: <Color>[Color(0xFF1E3F73), primaryDeepDark],
        )
      : const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: <Color>[Color(0xFF1D62CE), primaryDeep],
        );

  /// Unified Sapphire hero card decoration across Home and Projects: gradient
  /// fill, subtle sapphire hairline in dark mode, and soft ambient shadow in
  /// light mode.
  static BoxDecoration heroCardDecoration(
    BuildContext context, {
    double radius = 24,
  }) {
    final isDark = _isDark(context);
    return BoxDecoration(
      gradient: heroGradientOf(context),
      borderRadius: BorderRadius.circular(radius),
      border: isDark
          ? Border.all(
              color: primaryDark.withValues(alpha: 0.42),
              width: 1.25,
            )
          : Border.all(
              color: primaryDeep.withValues(alpha: 0.25),
              width: 1,
            ),
      boxShadow: isDark
          ? null
          : <BoxShadow>[
              BoxShadow(
                color: primary.withValues(alpha: 0.24),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
    );
  }

  /// Unified elevated card decoration: crisp pure surface + clear hairline
  /// border in both themes, plus a soft ambient shadow in light mode.
  static BoxDecoration cardDecoration(
    BuildContext context, {
    double radius = 20,
    Color? color,
    Color? borderColor,
    double borderWidth = 1.2,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return BoxDecoration(
      color: color ?? theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? theme.colorScheme.outlineVariant,
        width: borderWidth,
      ),
      boxShadow: isDark
          ? null
          : <BoxShadow>[
              BoxShadow(
                color: primaryText.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: primaryText.withValues(alpha: 0.03),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
    );
  }

  static const String fontFamily = 'IBMPlexSansArabic';

  /// Tabular figures for money amounts, so columns of numbers align.
  static const List<FontFeature> tabularFigures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static const double _inputRadius = 14;
  static const double _dialogRadius = 22;

  static InputDecorationTheme _inputDecorationTheme({
    required Color fillColor,
    required Color borderColor,
    required Color focusedColor,
    required Color errorColor,
    required Color hintColor,
  }) {
    OutlineInputBorder borderFor(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(_inputRadius),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecorationTheme(
      filled: true,
      fillColor: fillColor,
      hintStyle: TextStyle(color: hintColor),
      labelStyle: TextStyle(color: hintColor),
      prefixIconColor: hintColor,
      suffixIconColor: hintColor,
      border: borderFor(borderColor, width: 1.2),
      enabledBorder: borderFor(borderColor, width: 1.2),
      focusedBorder: borderFor(focusedColor, width: 1.8),
      errorBorder: borderFor(errorColor, width: 1.3),
      focusedErrorBorder: borderFor(errorColor, width: 1.8),
      disabledBorder: borderFor(borderColor.withValues(alpha: 0.5), width: 1.1),
    );
  }

  static SwitchThemeData _switchTheme({
    required Color activeTrack,
    required Color activeThumb,
    required Color inactiveTrack,
    required Color inactiveThumb,
    required Color inactiveOutline,
  }) =>
      SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? activeThumb
              : inactiveThumb,
        ),
        trackColor: WidgetStateProperty.resolveWith<Color>(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? activeTrack
              : inactiveTrack,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color>(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : inactiveOutline,
        ),
      );

  static final ThemeData light = ThemeData(
    useMaterial3: true,
    fontFamily: fontFamily,
    colorScheme: const ColorScheme.light(
      primary: primary,
      onPrimary: surface,
      primaryContainer: primarySoft,
      onPrimaryContainer: primaryDeep,
      secondary: warning,
      onSecondary: surface,
      secondaryContainer: primarySoft,
      onSecondaryContainer: primaryDeep,
      tertiary: income,
      onTertiary: surface,
      tertiaryContainer: incomeSoft,
      onTertiaryContainer: income,
      error: expense,
      onError: surface,
      errorContainer: expenseSoft,
      onErrorContainer: expense,
      surface: surface,
      onSurface: primaryText,
      onSurfaceVariant: secondaryText,
      surfaceContainerLowest: surface,
      surfaceContainerLow: surfaceSubtle,
      surfaceContainer: background,
      surfaceContainerHigh: secondarySurface,
      surfaceContainerHighest: secondarySurface,
      outline: borderStrong,
      outlineVariant: border,
      inverseSurface: primaryText,
      onInverseSurface: surface,
    ),
    scaffoldBackgroundColor: background,
    dividerColor: border,
    dividerTheme: const DividerThemeData(
      color: border,
      thickness: 1,
      space: 1,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: secondaryText,
    ),
    appBarTheme: const AppBarTheme(
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: background,
      foregroundColor: primaryText,
      systemOverlayStyle: _lightSystemUiStyle,
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: primaryText,
      ),
    ),
    cardTheme: const CardThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
        side: BorderSide(color: border, width: 1.2),
      ),
    ),
    inputDecorationTheme: _inputDecorationTheme(
      fillColor: surfaceSubtle,
      borderColor: borderStrong,
      focusedColor: primary,
      errorColor: expense,
      hintColor: secondaryText,
    ),
    dialogTheme: const DialogThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(_dialogRadius)),
        side: BorderSide(color: border, width: 1.2),
      ),
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        side: BorderSide(color: border, width: 1.2),
      ),
    ),
    datePickerTheme: const DatePickerThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      rangeSelectionBackgroundColor: primarySoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(_dialogRadius)),
        side: BorderSide(color: border, width: 1.2),
      ),
    ),
    timePickerTheme: const TimePickerThemeData(
      backgroundColor: surface,
      dialBackgroundColor: secondarySurface,
      hourMinuteColor: secondarySurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(_dialogRadius)),
        side: BorderSide(color: border, width: 1.2),
      ),
    ),
    switchTheme: _switchTheme(
      activeTrack: primary,
      activeThumb: surface,
      inactiveTrack: secondarySurface,
      inactiveThumb: secondaryText,
      inactiveOutline: borderStrong,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: primary,
      foregroundColor: surface,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: primarySoft,
      indicatorShape: const StadiumBorder(),
      iconTheme: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => IconThemeData(
          size: 22,
          color:
              states.contains(WidgetState.selected) ? primary : secondaryText,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => TextStyle(
          fontFamily: fontFamily,
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color:
              states.contains(WidgetState.selected) ? primary : secondaryText,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? primary : surface,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? surface : primaryText,
        ),
        side: const WidgetStatePropertyAll(
          BorderSide(color: borderStrong, width: 1.2),
        ),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_inputRadius),
          ),
        ),
      ),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: surface,
      selectedColor: primarySoft,
      checkmarkColor: primary,
      labelStyle: TextStyle(
        fontFamily: fontFamily,
        color: primaryText,
        fontWeight: FontWeight.w500,
      ),
      secondaryLabelStyle: TextStyle(
        fontFamily: fontFamily,
        color: primary,
        fontWeight: FontWeight.w700,
      ),
      iconTheme: IconThemeData(color: secondaryText, size: 18),
      side: BorderSide(color: borderStrong, width: 1.15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        elevation: const WidgetStatePropertyAll(0),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_inputRadius),
          ),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        side: const WidgetStatePropertyAll(
          BorderSide(color: borderStrong, width: 1.25),
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_inputRadius),
          ),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 6,
      backgroundColor: surface,
      contentTextStyle: const TextStyle(
        fontFamily: fontFamily,
        color: primaryText,
        fontWeight: FontWeight.w600,
      ),
      actionTextColor: primary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: border, width: 1.2),
      ),
    ),
  );

  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    fontFamily: fontFamily,
    colorScheme: const ColorScheme.dark(
      primary: primaryDark,
      onPrimary: backgroundDark,
      primaryContainer: primarySoftDark,
      onPrimaryContainer: primaryTextDark,
      secondary: warningDark,
      onSecondary: backgroundDark,
      secondaryContainer: primarySoftDark,
      onSecondaryContainer: primaryDark,
      tertiary: incomeDark,
      onTertiary: backgroundDark,
      tertiaryContainer: incomeSoftDark,
      onTertiaryContainer: incomeDark,
      error: expenseDark,
      onError: backgroundDark,
      errorContainer: expenseSoftDark,
      onErrorContainer: expenseDark,
      surface: surfaceDark,
      onSurface: primaryTextDark,
      onSurfaceVariant: secondaryTextDark,
      surfaceContainerLowest: backgroundDark,
      surfaceContainerLow: surfaceLowDark,
      surfaceContainer: surfaceDark,
      surfaceContainerHigh: surfaceHighDark,
      surfaceContainerHighest: secondarySurfaceDark,
      outline: borderStrongDark,
      outlineVariant: borderDark,
      inverseSurface: primaryTextDark,
      onInverseSurface: backgroundDark,
    ),
    scaffoldBackgroundColor: backgroundDark,
    dividerColor: borderDark,
    dividerTheme: const DividerThemeData(
      color: borderDark,
      thickness: 1,
      space: 1,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: secondaryTextDark,
    ),
    appBarTheme: const AppBarTheme(
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: backgroundDark,
      foregroundColor: primaryTextDark,
      systemOverlayStyle: _darkSystemUiStyle,
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: primaryTextDark,
      ),
    ),
    cardTheme: const CardThemeData(
      color: surfaceDark,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
        side: BorderSide(color: borderDark, width: 1.2),
      ),
    ),
    inputDecorationTheme: _inputDecorationTheme(
      fillColor: secondarySurfaceDark,
      borderColor: borderStrongDark,
      focusedColor: primaryDark,
      errorColor: expenseDark,
      hintColor: secondaryTextDark,
    ),
    dialogTheme: const DialogThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(_dialogRadius)),
        side: BorderSide(color: borderStrongDark, width: 1.25),
      ),
      backgroundColor: surfaceDark,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: surfaceDark,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: surfaceDark,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        side: BorderSide(color: borderStrongDark, width: 1.2),
      ),
    ),
    datePickerTheme: const DatePickerThemeData(
      backgroundColor: surfaceDark,
      surfaceTintColor: Colors.transparent,
      rangeSelectionBackgroundColor: primarySoftDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(_dialogRadius)),
        side: BorderSide(color: borderStrongDark, width: 1.25),
      ),
    ),
    timePickerTheme: const TimePickerThemeData(
      backgroundColor: surfaceDark,
      dialBackgroundColor: secondarySurfaceDark,
      hourMinuteColor: secondarySurfaceDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(_dialogRadius)),
        side: BorderSide(color: borderStrongDark, width: 1.25),
      ),
    ),
    switchTheme: _switchTheme(
      activeTrack: primaryDark,
      activeThumb: backgroundDark,
      inactiveTrack: secondarySurfaceDark,
      inactiveThumb: secondaryTextDark,
      inactiveOutline: borderStrongDark,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: primaryDark,
      foregroundColor: backgroundDark,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: surfaceDark,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: primarySoftDark,
      indicatorShape: const StadiumBorder(),
      iconTheme: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => IconThemeData(
          size: 22,
          color: states.contains(WidgetState.selected)
              ? primaryDark
              : secondaryTextDark,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => TextStyle(
          fontFamily: fontFamily,
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? primaryDark
              : secondaryTextDark,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? primaryDark : surfaceDark,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? backgroundDark
              : secondaryTextDark,
        ),
        side: const WidgetStatePropertyAll(
          BorderSide(color: borderStrongDark, width: 1.2),
        ),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_inputRadius),
          ),
        ),
      ),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: surfaceDark,
      selectedColor: primarySoftDark,
      checkmarkColor: primaryDark,
      labelStyle: TextStyle(
        fontFamily: fontFamily,
        color: primaryTextDark,
        fontWeight: FontWeight.w500,
      ),
      secondaryLabelStyle: TextStyle(
        fontFamily: fontFamily,
        color: primaryDark,
        fontWeight: FontWeight.w700,
      ),
      iconTheme: IconThemeData(color: secondaryTextDark, size: 18),
      side: BorderSide(color: borderStrongDark, width: 1.15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        elevation: const WidgetStatePropertyAll(0),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_inputRadius),
          ),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        side: const WidgetStatePropertyAll(
          BorderSide(color: borderStrongDark, width: 1.25),
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_inputRadius),
          ),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 6,
      backgroundColor: surfaceHighDark,
      contentTextStyle: const TextStyle(
        fontFamily: fontFamily,
        color: primaryTextDark,
        fontWeight: FontWeight.w600,
      ),
      actionTextColor: primaryDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: borderStrongDark, width: 1.2),
      ),
    ),
  );
}
