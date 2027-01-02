import 'package:flutter_test/flutter_test.dart';
import 'package:amizan/core/utils/money.dart';

void main() {
  group('Money', () {
    test('toMinor converts major units to minor units', () {
      expect(Money.toMinor(10.5), 1050);
      expect(Money.toMinor(0), 0);
      expect(Money.toMinor(10000), 1000000);
    });

    test('toMajor converts minor units back', () {
      expect(Money.toMajor(1050), 10.5);
      expect(Money.toMajor(0), 0.0);
    });

    test('round-trips through minor units', () {
      expect(Money.toMajor(Money.toMinor(123.45)), 123.45);
    });

    test('isValidAmountMinor rejects zero and negative amounts', () {
      expect(Money.isValidAmountMinor(0), isFalse);
      expect(Money.isValidAmountMinor(-5), isFalse);
      expect(Money.isValidAmountMinor(1), isTrue);
      expect(Money.isValidAmountMinor(Money.maxAmountMinor), isTrue);
      expect(Money.isValidAmountMinor(Money.maxAmountMinor + 1), isFalse);
    });

    test('isValidNonNegativeMinor accepts zero up to maxAmountMinor', () {
      expect(Money.isValidNonNegativeMinor(0), isTrue);
      expect(Money.isValidNonNegativeMinor(500), isTrue);
      expect(Money.isValidNonNegativeMinor(Money.maxAmountMinor), isTrue);
      expect(Money.isValidNonNegativeMinor(-1), isFalse);
      expect(Money.isValidNonNegativeMinor(Money.maxAmountMinor + 1), isFalse);
    });

    test('tryParseMajorToMinor rejects negative, non-finite, and overflowing values', () {
      expect(Money.tryParseMajorToMinor('0'), 0);
      expect(Money.tryParseMajorToMinor('1250.75'), 125075);
      expect(Money.tryParseMajorToMinor('1250\u066B50'), 125050);
      expect(Money.tryParseMajorToMinor('-10'), isNull);
      expect(Money.tryParseMajorToMinor('NaN'), isNull);
      expect(Money.tryParseMajorToMinor('Infinity'), isNull);
      expect(Money.tryParseMajorToMinor('1e309'), isNull);
      expect(Money.tryParseMajorToMinor('9999999999999.00'), isNull);
      expect(Money.tryParseMajorToMinor('999999999999.99'), Money.maxAmountMinor);
    });

    test('format shows fractional amounts with two decimals and currency code', () {
      expect(
        Money.format(1050, currencyCode: 'EGP', locale: 'en'),
        contains('10.50'),
      );
      expect(
        Money.format(1050, currencyCode: 'EGP', locale: 'en'),
        contains('EGP'),
      );
      expect(
        Money.format(1025, currencyCode: 'EGP', locale: 'en'),
        contains('10.25'),
      );
    });

    test('format omits trailing .00 decimals for whole amounts', () {
      final formatted5500En = Money.format(
        550000,
        currencyCode: 'EGP',
        locale: 'en',
      );
      expect(formatted5500En, contains('5,500'));
      expect(formatted5500En, isNot(contains('.00')));

      final formatted5500Ar = Money.format(
        550000,
        currencyCode: 'EGP',
        locale: 'ar',
      );
      expect(formatted5500Ar, isNot(contains('.00')));
      expect(formatted5500Ar, isNot(contains('\u066B00')));
      expect(formatted5500Ar.replaceAll(RegExp('[^0-9]'), ''), '5500');

      final formattedZero = Money.format(0, currencyCode: 'EGP', locale: 'en');
      expect(formattedZero, isNot(contains('.00')));
      expect(formattedZero.replaceAll(RegExp('[^0-9]'), ''), '0');

      final formattedNegative = Money.format(
        -550000,
        currencyCode: 'EGP',
        locale: 'en',
      );
      expect(formattedNegative, contains('5,500'));
      expect(formattedNegative, isNot(contains('.00')));
    });

    test('format supports Saudi Riyal (SAR) for whole and fractional amounts', () {
      final wholeEn = Money.format(250000, currencyCode: 'SAR', locale: 'en');
      expect(wholeEn, contains('SAR'));
      expect(wholeEn, contains('2,500'));
      expect(wholeEn, isNot(contains('.00')));

      final fractionalEn = Money.format(
        19950,
        currencyCode: 'SAR',
        locale: 'en',
      );
      expect(fractionalEn, contains('SAR'));
      expect(fractionalEn, contains('199.50'));

      final wholeAr = Money.format(250000, currencyCode: 'SAR', locale: 'ar');
      expect(wholeAr.replaceAll(RegExp('[^0-9]'), ''), '2500');
      expect(wholeAr, isNot(contains('.00')));
    });

    test('formatEditable omits .00 for whole amounts and keeps two decimals for fractions', () {
      expect(Money.formatEditable(550000), '5500');
      expect(Money.formatEditable(0), '0');
      expect(Money.formatEditable(-550000), '-5500');
      expect(Money.formatEditable(1050), '10.50');
      expect(Money.formatEditable(1025), '10.25');
    });
  });
}
