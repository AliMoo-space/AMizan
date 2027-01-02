import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:amizan/core/utils/app_dates.dart';
import 'package:amizan/core/utils/digits.dart';
import 'package:amizan/core/utils/money.dart';

/// Eastern Arabic (٠-٩) and Persian (۰-۹) digits must never reach the
/// user: every displayed number shows Western digits (0-9), in both
/// languages (decision D8).
void main() {
  // Arabic date symbols are loaded by flutter_localizations in the
  // app; a pure unit test has to load them explicitly.
  setUpAll(() async {
    await initializeDateFormatting('ar');
  });

  const easternArabicDigits = '٠١٢٣٤٥٦٧٨٩';
  const persianDigits = '۰۱۲۳۴۵۶۷۸۹';

  bool hasNonWesternDigits(String text) => RegExp('[٠-٩۰-۹]').hasMatch(text);

  group('Digits.normalize', () {
    test('converts Eastern Arabic digits 1:1', () {
      expect(Digits.normalize(easternArabicDigits), '0123456789');
      expect(Digits.normalize('المبلغ ١٢٣٤ جنيه'), 'المبلغ 1234 جنيه');
    });

    test('converts Persian digits 1:1', () {
      expect(Digits.normalize(persianDigits), '0123456789');
      expect(Digits.normalize('۱۲۳۴'), '1234');
    });

    test('leaves Western digits and other text untouched', () {
      expect(Digits.normalize('1234.56 EGP'), '1234.56 EGP');
      expect(Digits.normalize('يناير 2026'), 'يناير 2026');
      expect(Digits.normalize(''), '');
    });
  });

  group('DigitNormalizingFormatter', () {
    const formatter = DigitNormalizingFormatter();

    TextEditingValue value(String text, int offset) => TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: offset),
        );

    test('converts Eastern Arabic digits while typing', () {
      final result = formatter.formatEditUpdate(
        value('', 0),
        value('١٢٣', 3),
      );
      expect(result.text, '123');
      expect(result.selection.baseOffset, 3);
    });

    test('converts a pasted Persian number and keeps the cursor', () {
      final result = formatter.formatEditUpdate(
        value('', 0),
        value('۱۲۳۴', 4),
      );
      expect(result.text, '1234');
      expect(result.selection.baseOffset, 4);
      expect(result.selection.extentOffset, 4);
    });

    test('keeps a mid-text cursor offset (1:1 replacement)', () {
      final result = formatter.formatEditUpdate(
        value('١2', 2),
        value('١2٣', 2),
      );
      expect(result.text, '123');
      expect(result.selection.baseOffset, 2);
    });

    test('passes Western digits through unchanged', () {
      final next = value('123.50', 7);
      final result = formatter.formatEditUpdate(value('123.5', 5), next);
      expect(result.text, '123.50');
      expect(result.selection.baseOffset, 7);
    });
  });

  group('AmountInputFormatter', () {
    const formatter = AmountInputFormatter();

    TextEditingValue value(String text, int offset) => TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );

    test('converts Eastern Arabic and Persian digits with cursor preserved', () {
      final ar = formatter.formatEditUpdate(value('', 0), value('١٢٣.٤٥', 6));
      expect(ar.text, '123.45');
      expect(ar.selection.baseOffset, 6);

      final fa = formatter.formatEditUpdate(value('', 0), value('۱۲٫۵', 4));
      expect(fa.text, '12.5');
      expect(fa.selection.baseOffset, 4);
    });

    test('strips invalid characters and keeps cursor at valid offset', () {
      final res = formatter.formatEditUpdate(value('12', 2), value('12ab3', 5));
      expect(res.text, '123');
      expect(res.selection.baseOffset, 3);
    });

    test('rejects multiple decimal separators and limits to 2 decimals', () {
      final multiDot = formatter.formatEditUpdate(
        value('12.3', 4),
        value('12.3.4', 6),
      );
      expect(multiDot.text, '12.34');

      final extraDecimal = formatter.formatEditUpdate(
        value('12.34', 5),
        value('12.345', 6),
      );
      expect(extraDecimal.text, '12.34');
      expect(extraDecimal.selection.baseOffset, 5);
    });

    test('normalizes comma decimal separator to dot', () {
      final res = formatter.formatEditUpdate(value('10', 2), value('10,5', 4));
      expect(res.text, '10.5');
      expect(res.selection.baseOffset, 4);
    });
  });

  group('Money with Western digits', () {
    test('format shows Western digits with an Arabic locale', () {
      final formatted = Money.format(
        123456,
        currencyCode: 'EGP',
        locale: 'ar',
      );
      expect(hasNonWesternDigits(formatted), isFalse);
      // All digits survive, in Western form, in order.
      expect(formatted.replaceAll(RegExp('[^0-9]'), ''), '123456');
    });

    test('tryParseMajorToMinor accepts Eastern Arabic digits', () {
      expect(Money.tryParseMajorToMinor('١٢٣٤'), 123400);
      expect(Money.tryParseMajorToMinor('١٢.٥'), 1250);
    });

    test('tryParseMajorToMinor accepts Persian digits', () {
      expect(Money.tryParseMajorToMinor('۱۲۳۴'), 123400);
      expect(Money.tryParseMajorToMinor('۱۲.۵'), 1250);
    });
  });

  group('Arabic dates with Western digits', () {
    test('formatDate keeps Arabic month names, digits become Western', () {
      final formatted = Digits.formatDate(
        DateFormat.yMMMd('ar'),
        DateTime(2026, 1, 5),
      );
      expect(hasNonWesternDigits(formatted), isFalse);
      expect(formatted, contains('2026'));
      expect(formatted, contains('يناير'));
    });

    test('AppDates.format routes through the same normalization', () {
      final formatted = AppDates.format(
        DateFormat.yMMMd('ar'),
        DateTime(2026, 1, 5),
      );
      expect(hasNonWesternDigits(formatted), isFalse);
      expect(formatted, contains('2026'));
      expect(formatted, contains('يناير'));
    });

    test('month labels with a year keep Western digits', () {
      final formatted = Digits.formatDate(
        DateFormat('MMM yy', 'ar'),
        DateTime(2026, 1, 5),
      );
      expect(hasNonWesternDigits(formatted), isFalse);
      expect(formatted, contains('26'));
    });

    test('AppDates.formatStoredTime formats 24h strings as localized 12h with Western digits', () {
      expect(AppDates.formatStoredTime('14:15', locale: 'ar'), '2:15 م');
      expect(AppDates.formatStoredTime('00:05', locale: 'ar'), '12:05 ص');
      expect(AppDates.formatStoredTime('12:00', locale: 'ar'), '12:00 م');
      expect(AppDates.formatStoredTime('09:30', locale: 'en'), '9:30 AM');
      expect(AppDates.formatStoredTime('23:45', locale: 'en'), '11:45 PM');
    });
  });
}
