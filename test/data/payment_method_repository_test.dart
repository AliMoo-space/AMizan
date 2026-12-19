import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:amizan/core/errors/failures.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/data/repositories/payment_method_repository_impl.dart';
import 'package:amizan/domain/entities/payment_method.dart';

void main() {
  late AppDatabase db;
  late PaymentMethodRepositoryImpl methods;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    methods = PaymentMethodRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('starts empty — no payment methods are seeded', () async {
    expect(await methods.getAllPaymentMethods(), isEmpty);
    expect(await methods.getActivePaymentMethods(), isEmpty);
  });

  test('duplicate names are rejected, case-insensitive', () async {
    await methods.addPaymentMethod(
      name: 'Cash',
      type: PaymentMethodType.cash,
    );
    await expectLater(
      () => methods.addPaymentMethod(
        name: 'cash',
        type: PaymentMethodType.cash,
      ),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'payment_method_already_exists',
        ),
      ),
    );
  });

  test('empty names are rejected', () async {
    await expectLater(
      () => methods.addPaymentMethod(
        name: '  ',
        type: PaymentMethodType.other,
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('add, update and disable round-trip', () async {
    final added = await methods.addPaymentMethod(
      name: 'InstaPay',
      type: PaymentMethodType.wallet,
    );
    expect(added.type, PaymentMethodType.wallet);
    final updated = await methods.updatePaymentMethod(
      id: added.id,
      name: 'InstaPay Wallet',
      type: PaymentMethodType.wallet,
    );
    expect(updated.name, 'InstaPay Wallet');
    await methods.setPaymentMethodActive(added.id, false);
    final after = await methods.getPaymentMethodById(added.id);
    expect(after!.isActive, isFalse);
    // Disabled methods are hidden from the active list but still exist.
    final active = await methods.getActivePaymentMethods();
    expect(active.map((m) => m.id), isNot(contains(added.id)));
    expect(await methods.getPaymentMethodById(added.id), isNotNull);
  });

  test('updating a missing method fails', () async {
    await expectLater(
      () => methods.updatePaymentMethod(
        id: 999,
        name: 'Ghost',
        type: PaymentMethodType.cash,
      ),
      throwsA(isA<NotFoundFailure>()),
    );
  });
}
