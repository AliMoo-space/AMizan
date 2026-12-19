import 'package:flutter_test/flutter_test.dart';
import 'package:amizan/domain/services/savings_math.dart';

void main() {
  group('SavingsMath.progressRatio', () {
    test('0 when nothing saved', () {
      expect(
        SavingsMath.progressRatio(savedMinor: 0, targetMinor: 100000),
        0,
      );
    });

    test('half when half the target is saved', () {
      expect(
        SavingsMath.progressRatio(savedMinor: 50000, targetMinor: 100000),
        0.5,
      );
    });

    test('clamped to 1 when over the target', () {
      expect(
        SavingsMath.progressRatio(savedMinor: 150000, targetMinor: 100000),
        1.0,
      );
    });

    test('0 when the target is not positive', () {
      expect(
        SavingsMath.progressRatio(savedMinor: 100, targetMinor: 0),
        0,
      );
    });
  });

  group('SavingsMath.remainingMinor', () {
    test('target minus saved', () {
      expect(
        SavingsMath.remainingMinor(savedMinor: 30000, targetMinor: 100000),
        70000,
      );
    });

    test('0 once the goal is reached or exceeded', () {
      expect(
        SavingsMath.remainingMinor(savedMinor: 100000, targetMinor: 100000),
        0,
      );
      expect(
        SavingsMath.remainingMinor(savedMinor: 120000, targetMinor: 100000),
        0,
      );
    });
  });

  group('SavingsMath.canWithdraw', () {
    test('allows withdrawing up to the saved balance', () {
      expect(
        SavingsMath.canWithdraw(savedMinor: 50000, amountMinor: 50000),
        isTrue,
      );
      expect(
        SavingsMath.canWithdraw(savedMinor: 50000, amountMinor: 10000),
        isTrue,
      );
    });

    test('rejects more than the saved balance or non-positive amounts', () {
      expect(
        SavingsMath.canWithdraw(savedMinor: 50000, amountMinor: 50001),
        isFalse,
      );
      expect(
        SavingsMath.canWithdraw(savedMinor: 50000, amountMinor: 0),
        isFalse,
      );
      expect(
        SavingsMath.canWithdraw(savedMinor: 0, amountMinor: 100),
        isFalse,
      );
    });
  });
}
