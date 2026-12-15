import 'package:intl/intl.dart';

import 'digits.dart';

/// Money helpers.
///
/// All amounts are stored as integers in the currency's minor units
/// (e.g. piasters/cents) to avoid floating-point errors. This class is the
/// single place that converts between major and minor units.
abstract final class Money {
  static const int minorUnitsPerMajor = 100;

  /// Maximum accepted major-unit value (999,999,999,999.99) so minor-unit
  /// arithmetic stays safely within signed 64-bit integers.
  static const double maxMajorAmount = 999999999999.99;
  static const int maxAmountMinor = 99999999999999;

  /// Converts a major-unit amount (e.g. 10.50) to minor units (1050).
  static int toMinor(num major) => (major * minorUnitsPerMajor).round();

  /// Converts minor units back to major units.
  static double toMajor(int minor) => minor / minorUnitsPerMajor;

  /// A stored amount is only valid when it is strictly positive and within
  /// safe integer bounds.
  static bool isValidAmountMinor(int minor) =>
      minor > 0 && minor <= maxAmountMinor;

  /// A non-negative balance (e.g. opening balance) is valid when in
  /// [0, maxAmountMinor].
  static bool isValidNonNegativeMinor(int minor) =>
      minor >= 0 && minor <= maxAmountMinor;

  /// Parses a user-typed major-unit amount (e.g. `10000` or `10000.50`)
  /// into minor units. Returns null when the text is not a valid finite
  /// non-negative number within [maxMajorAmount]. Never throws on user input.
  /// Eastern Arabic and Persian digits are accepted (`١٢٣٤` parses as 1234).
  static int? tryParseMajorToMinor(String input) {
    final normalized = Digits.normalize(
      input,
    ).trim().replaceAll(',', '.').replaceAll('\u066B', '.');
    if (normalized.isEmpty) return null;
    final value = double.tryParse(normalized);
    if (value == null || !value.isFinite || value < 0) return null;
    if (value > maxMajorAmount) return null;
    final minor = toMinor(value);
    if (minor < 0 || minor > maxAmountMinor) return null;
    return minor;
  }

  /// Formats minor units for display. Changing the display currency never
  /// converts old values; it only changes how they are shown. Digits
  /// are always Western (0-9), even with an Arabic locale — see
  /// [Digits.normalize]. Whole amounts omit trailing `.00` decimals while
  /// fractional amounts keep two decimal digits.
  static String format(
    int minor, {
    required String currencyCode,
    String? locale,
  }) {
    final hasFraction = minor % minorUnitsPerMajor != 0;
    final format = NumberFormat.currency(
      name: currencyCode,
      decimalDigits: hasFraction ? 2 : 0,
      locale: locale,
    );
    return Digits.normalize(format.format(toMajor(minor)));
  }

  /// Formats minor units for an editable amount field without a currency
  /// symbol or grouping separators, omitting `.00` for whole amounts.
  static String formatEditable(int minor) {
    if (minor % minorUnitsPerMajor == 0) {
      return '${minor ~/ minorUnitsPerMajor}';
    }
    return toMajor(minor).toStringAsFixed(2);
  }
}
