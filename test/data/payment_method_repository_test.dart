import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:amizan/core/errors/failures.dart';
import 'package:amizan/data/database/app_database.dart';
import 'package:amizan/data/repositories/category_repository_impl.dart';
import 'package:amizan/data/repositories/payment_method_repository_impl.dart';
import 'package:amizan/data/repositories/period_repository_impl.dart';
import 'package:amizan/data/repositories/settings_repository_impl.dart';
import 'package:amizan/data/repositories/transaction_repository_impl.dart';
import 'package:amizan/domain/entities/category.dart';
import 'package:amizan/domain/entities/payment_method.dart';
import 'package:amizan/domain/entities/transaction.dart';
import 'package:amizan/domain/usecases/payment_methods/ensure_default_payment_method.dart';
import 'package:amizan/features/payment_methods/presentation/widgets/payment_method_presets.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  test('deletePaymentMethod removes method and safely clears or reassigns linked transactions', () async {
    await PeriodRepositoryImpl(db).createFirstPeriod(
      name: 'P1',
      startDate: DateTime(2026, 1, 1),
      openingBalanceMinor: 0,
    );
    final cat = await CategoryRepositoryImpl(db).addCategory(
      name: 'Food',
      type: CategoryType.expense,
      icon: 'restaurant',
      color: 0xFFEA580C,
    );
    final cash = await methods.addPaymentMethod(
      name: 'نقدي',
      type: PaymentMethodType.cash,
    );
    final wallet = await methods.addPaymentMethod(
      name: 'انستا باي',
      type: PaymentMethodType.wallet,
    );
    final txRepo = TransactionRepositoryImpl(db);
    await txRepo.addTransaction(
      type: TransactionType.expense,
      amountMinor: 5000,
      categoryId: cat.id,
      title: 'Coffee',
      date: DateTime(2026, 1, 5),
      paymentMethodId: wallet.id,
    );

    // Reassign linked transaction from wallet -> cash before deleting wallet.
    await methods.deletePaymentMethod(wallet.id, reassignToId: cash.id);
    expect(await methods.getPaymentMethodById(wallet.id), isNull);
    var txs = await txRepo.getAllTransactions();
    expect(txs, hasLength(1));
    expect(txs.first.paymentMethodId, cash.id);

    // Deleting cash without reassignment keeps the transaction with null paymentMethodId.
    await methods.deletePaymentMethod(cash.id);
    expect(await methods.getAllPaymentMethods(), isEmpty);
    txs = await txRepo.getAllTransactions();
    expect(txs, hasLength(1));
    expect(txs.first.paymentMethodId, isNull);
  });

  test('EnsureDefaultPaymentMethod seeds Cash once and respects later deletion', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsRepositoryImpl(prefs);
    final ensureDefault = EnsureDefaultPaymentMethod(methods, settings);

    final created = await ensureDefault();
    expect(created, isNotNull);
    expect(created!.name, 'نقدي');
    expect(created.type, PaymentMethodType.cash);

    // Calling again is a no-op.
    expect(await ensureDefault(), isNull);
    expect(await methods.getAllPaymentMethods(), hasLength(1));

    // If user deletes Cash, it must NOT be re-created on next launch.
    await methods.deletePaymentMethod(created.id);
    expect(await methods.getAllPaymentMethods(), isEmpty);
    expect(await ensureDefault(), isNull);
    expect(await methods.getAllPaymentMethods(), isEmpty);
  });

  test('inferPaymentMethodTypeFromName detects Arabic and English types smartly', () {
    expect(
      inferPaymentMethodTypeFromName('فودافون كاش'),
      PaymentMethodType.wallet,
    );
    expect(
      inferPaymentMethodTypeFromName('انستا باي'),
      PaymentMethodType.wallet,
    );
    expect(
      inferPaymentMethodTypeFromName('Apple Pay'),
      PaymentMethodType.wallet,
    );
    expect(
      inferPaymentMethodTypeFromName('فيزا البنك'),
      PaymentMethodType.credit,
    );
    expect(
      inferPaymentMethodTypeFromName('مدى الراجحي'),
      PaymentMethodType.debit,
    );
    expect(
      inferPaymentMethodTypeFromName('تحويل بنكي'),
      PaymentMethodType.bank,
    );
    expect(
      inferPaymentMethodTypeFromName('نقدي'),
      PaymentMethodType.cash,
    );
    expect(inferPaymentMethodTypeFromName('حساب خاص'), PaymentMethodType.bank);
    expect(inferPaymentMethodTypeFromName('xyz'), isNull);
  });
}
